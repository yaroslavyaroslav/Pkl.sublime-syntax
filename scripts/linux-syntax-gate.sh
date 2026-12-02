#!/usr/bin/env bash
# Linux guest entry point. Its single argument is a staged Packages/Pkl directory.
set -euo pipefail
package_dir=$1
build=4214
archive_hash=b5f049b4600027c23646346c9b0b87a8427b19f38374c90b2a2a8ace250c06a8
archive_url="https://download.sublimetext.com/st_syntax_tests_build_${build}_x64.tar.xz"
cache_dir=${XDG_CACHE_HOME:-"$HOME/.cache"}/pkl-syntax
archive="$cache_dir/headless-$build.tar.xz"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
python3 - "$package_dir" <<'PY'
import hashlib
import re
from pathlib import Path
import sys
import yaml

package = Path(sys.argv[1])
grammar = package / "Pkl.sublime-syntax"
data = grammar.read_bytes()
document = yaml.compose(data, Loader=yaml.SafeLoader)
if not isinstance(document, yaml.MappingNode):
    sys.exit("Expected a top-level YAML mapping")

def metadata(name, kind):
    values = [value for key, value in document.value if key.value == name]
    if len(values) != 1 or values[0].tag != f"tag:yaml.org,2002:{kind}":
        sys.exit(f"Expected exactly one top-level {name} of YAML type {kind}")
    return values[0].value


if metadata("version", "int") != "2":
    sys.exit("Expected top-level integer version: 2")
if metadata("scope", "str") != "source.pkl":
    sys.exit("Expected top-level scope: source.pkl")
extensions = metadata("file_extensions", "seq")
if any(item.tag != "tag:yaml.org,2002:str" for item in extensions):
    sys.exit("Expected file_extensions to be a sequence of strings")
if not {"pkl", "pcf"}.issubset(item.value for item in extensions):
    sys.exit("Expected file_extensions to include pkl and pcf")
fixtures = sorted((package / "tests").glob("syntax_test_*.pkl"))
if not fixtures:
    sys.exit("No Pkl syntax test fixtures")
for fixture in fixtures:
    lines = fixture.read_text().splitlines()
    header = re.fullmatch(r'(\S+) +SYNTAX TEST +(?:partial-symbols +)?"Packages/Pkl/Pkl\.sublime-syntax"(?: .*|$)', lines[0]) if lines else None
    if not header:
        sys.exit(f"Unexpected or missing grammar target: {fixture.name}")
    marker = re.compile(r"^\s*" + re.escape(header[1]) + r"\s*(?:\^+|<-|@+)\s+")
    if not any(marker.match(line) for line in lines[1:]):
        sys.exit(f"Fixture contains no scope or symbol checks: {fixture.name}")
print(f"YAML version 2, scope=source.pkl, extensions include pkl and pcf, "
      f"grammar sha256={hashlib.sha256(data).hexdigest()}, fixtures={len(fixtures)}")
PY
mkdir -p "$cache_dir"
if [[ ! -f "$archive" ]]; then
    download=$(mktemp "$cache_dir/download.XXXXXXXX")
    trap 'rm -rf -- "$work"; rm -f -- "$download"' EXIT
    curl --fail --silent --show-error --location "$archive_url" -o "$download"
    printf '%s  %s\n' "$archive_hash" "$download" | sha256sum --check --status
    mv "$download" "$archive"
fi
printf '%s  %s\n' "$archive_hash" "$archive" | sha256sum --check --status
tar -xJf "$archive" -C "$work"
package="$work/st_syntax_tests/Data/Packages/Pkl"
cp -R "$package_dir" "$package"
echo "Linux syntax_tests build $build (kernel $(uname -m), vendor x86_64)"
runner_status=0
"$work/st_syntax_tests/syntax_tests" >"$work/output" 2>&1 || runner_status=$?
cat "$work/output"
python3 - "$package" "$work/output" <<'PY'
from pathlib import Path
import sys

package, log = map(Path, sys.argv[1:])
expected = sorted(str(path) for path in (package / "tests").glob("syntax_test_*.pkl"))
lines = log.read_text().splitlines()
actual = sorted(line.removeprefix("Running: ") for line in lines if line.startswith("Running: "))
if actual != expected:
    sys.exit(f"Fixture discovery mismatch: expected {len(expected)}, ran {len(actual)}. "
             f"Missing: {sorted(set(expected) - set(actual))}")
errors = sum(line.startswith("error:") for line in lines)
print(f"Linux fixtures executed={len(actual)}, diagnostics={errors}")
if errors:
    sys.exit(1)
PY
exit "$runner_status"
