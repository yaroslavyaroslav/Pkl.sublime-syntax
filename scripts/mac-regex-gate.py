"""Run the official regex compatibility API on a byte-identical grammar snapshot."""
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time

PACKAGE_DIR = Path.home() / "Library/Application Support/Sublime Text/Packages"
APP = Path("/Applications/Sublime Text.app")
BUILD = "4214"

# The plugin is trusted harness code. The only candidate input is a syntax resource.
PLUGIN = """
import hashlib
import json
import os
from pathlib import Path
import sublime
import sublime_api

def plugin_loaded():
    root = Path(__file__).parent
    resource = "Packages/" + root.name + "/Pkl.sublime-syntax"
    try:
        data = sublime.load_binary_resource(resource)
        fixture = "Packages/" + root.name + "/syntax_test_smoke.pkl"
        assertions, failures = sublime_api.run_syntax_test(fixture)
        if assertions != 1 or failures:
            raise ValueError("Native grammar smoke failed: " + repr((assertions, failures)))
        results = sublime_api.incompatible_syntax_patterns(resource)
        record = dict(build=sublime.version(), sha256=hashlib.sha256(data).hexdigest(),
                      resource=resource, errors=results)
    except Exception as exc:
        record = dict(failure=repr(exc))
    temporary = root / "regex-result.tmp"
    temporary.write_text(json.dumps(record))
    os.replace(temporary, root / "regex-result.json")
"""


def main():
    candidate = Path(sys.argv[1])
    digest = hashlib.sha256(candidate.read_bytes()).hexdigest()
    if not PACKAGE_DIR.is_dir():
        sys.exit(f"Sublime Packages directory missing: {PACKAGE_DIR}")
    version = subprocess.check_output(
        [APP / "Contents/SharedSupport/bin/subl", "--version"], text=True
    ).strip()
    if version.lower() != f"sublime text build {BUILD}":
        sys.exit(f"Expected build {BUILD}, got {version}")
    subprocess.run(["/usr/bin/open", "-g", "-a", str(APP)], check=True)
    with tempfile.TemporaryDirectory(prefix="PklRegexProbe", dir=PACKAGE_DIR) as directory:
        root = Path(directory)
        shutil.copyfile(candidate, root / "Pkl.sublime-syntax")
        resource = f"Packages/{root.name}/Pkl.sublime-syntax"
        (root / "syntax_test_smoke.pkl").write_text(
            f'// SYNTAX TEST "{resource}"\nx = 1\n// <- source.pkl\n'
        )
        (root / ".python-version").write_text("3.14\n")
        # Publish the plugin last; Sublime starts it automatically on package reload.
        staged = root / "regex_probe.tmp"
        staged.write_text(PLUGIN)
        staged.replace(root / "regex_probe.py")
        result = root / "regex-result.json"
        deadline = time.monotonic() + 45
        while not result.exists():
            if time.monotonic() >= deadline:
                sys.exit("Sublime timed out loading the native Regex Compatibility probe")
            time.sleep(0.1)
        report = json.loads(result.read_text())
    if report.get("failure"):
        sys.exit(report["failure"])
    if report["build"] != BUILD or report["sha256"] != digest:
        sys.exit(f"Native build/digest mismatch: {report}")
    print(f"Regex Compatibility build={BUILD} grammar sha256={digest}")
    errors = report["errors"]
    for (row, column), (offset_row, offset_column), reason in errors:
        print(f"YAML scalar at {row+1}:{column+1}, regex offset {offset_row}:{offset_column}: {reason}")
    print(f"Native incompatible patterns={len(errors)}")
    return int(bool(errors))


if __name__ == "__main__":
    sys.exit(main())
