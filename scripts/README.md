# Native Pkl grammar checks

Keep this directory and the sibling `syntaxes/tests/` in a trusted checkout. Pass the candidate grammar as the single file argument. Both commands must succeed for the same grammar SHA-256.

On **native Linux x86_64** run:

```sh
bash /path/to/trusted/scripts/test-syntax.sh linux /path/to/candidate/Pkl.sublime-syntax
```

The Linux gate needs Bash, Python 3.9 or later with PyYAML, curl, xz, tar and sha256sum. Debian provides PyYAML as `python3-yaml`. The first run fetches the official x86_64 build 4214 archive and verifies its pinned SHA-256. For an offline run, put the verified archive at `${XDG_CACHE_HOME:-$HOME/.cache}/pkl-syntax/headless-4214.tar.xz`. The gate requires the top-level YAML metadata to declare integer version 2, scope `source.pkl`, and file extensions including `pkl` and `pcf`. It runs the vendor executable with its default symbol preferences and verifies which fixtures ran. The binary prints its fixture paths and reports failures. The wrapper also prints diagnostic totals. [Official Linux runner](https://github.com/SublimeText/syntax-test-action)

On **macOS with Sublime Text 4214 installed** run:

```sh
bash /path/to/trusted/scripts/test-syntax.sh regex /path/to/candidate/Pkl.sublime-syntax
```

The separate regex gate opens Sublime Text in the background and stages a short-lived package in the user's standard Sublime Packages directory. It smoke-tests the exact grammar resource, checks its SHA-256 inside the editor, and invokes the same native API as **Syntax Tests → Regex Compatibility**. It prints diagnostics, succeeds only at zero incompatible patterns, and removes its temporary package. [Engine selection](https://forum.sublimetext.com/t/whats-sublimes-new-regex-engine/18944/3)

For an external implementation agent, provision the runner and fixtures read-only under a trusted account. Give the agent write access to its candidate grammar separately. Run the final checks from the trusted copy as the acceptance owner. The candidate grammar path is the only candidate input used by either command.
