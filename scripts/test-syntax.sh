#!/usr/bin/env bash
# Run a candidate grammar against the fixtures that accompany THIS trusted script.
set -euo pipefail
script_dir=$(cd "$(dirname "$0")" && pwd)
repo_dir=$(cd "$script_dir/.." && pwd)
usage="Usage: $0 {linux|regex} [candidate/Pkl.sublime-syntax]"
if [[ $# -lt 1 || $# -gt 2 ]]; then echo "$usage" >&2; exit 2; fi
mode=$1
candidate=${2:-"$repo_dir/syntaxes/Pkl.sublime-syntax"}
case "$mode" in
    linux)
        if [[ $(uname -s) != Linux || $(uname -m) != x86_64 ]]; then
            echo "The fixture gate requires native Linux x86_64." >&2
            exit 2
        fi
        stage=$(mktemp -d)
        trap 'rm -rf -- "$stage"' EXIT
        mkdir -p "$stage/Pkl/tests"
        cp "$candidate" "$stage/Pkl/Pkl.sublime-syntax"
        cp "$repo_dir"/syntaxes/tests/syntax_test_*.pkl "$stage/Pkl/tests/"
        bash "$script_dir/linux-syntax-gate.sh" "$stage/Pkl"
        ;;
    regex)
        if [[ $(uname -s) != Darwin ]]; then
            echo "The independent Regex Compatibility gate uses Sublime Text 4214 on macOS." >&2
            exit 2
        fi
        python3 "$script_dir/mac-regex-gate.py" "$candidate"
        ;;
    *) echo "$usage" >&2; exit 2 ;;
esac
