# developer_tools

Personal toolkit: reusable pre-commit hooks, versioned dotfiles, and portable configs.

---

## Structure

```
developer_tools/
├── .pre-commit-hooks.yaml   ← hook manifest (makes this a proper pre-commit repo source)
├── .gitignore
│
├── hooks/                   ← hook scripts
│   ├── bazel_affected_tests.sh    pre-commit: run only tests affected by staged files
│   └── bazel_full_unit_tests.sh   pre-push:   run the full unit suite
│
└── dotfiles/                ← versioned portable configs
    ├── git/
    │   └── gitconfig_shared       portable git aliases, colors, pull settings
    ├── shell/
    │   └── bash_aliases_shared    portable shell aliases & helper functions
    └── install.sh                 non-destructive wiring script
```

---

## Pre-commit hooks

### Quick start — use in any project

```yaml
# .pre-commit-config.yaml
repos:
  - repo: https://github.com/<you>/developer_tools
    rev: v1.0.0          # pin to a tag
    hooks:
      - id: bazel-affected-tests     # fires on pre-commit, Python files only
      - id: bazel-full-unit-tests    # fires on pre-push
        args: ["//tests/unit/..."]   # optional: override the test target pattern
```

Install pre-commit if needed, then activate:

```bash
pip install pre-commit
pre-commit install            # installs pre-commit hook
pre-commit install --hook-type pre-push   # installs pre-push hook
```

### Hook details

| Hook | Stage | What it does |
|------|-------|-------------|
| `bazel-affected-tests` | `pre-commit` | Uses `bazel query rdeps()` to find only `py_test` targets transitively affected by staged `.py` files. Unrelated targets served from cache — zero cost. |
| `bazel-full-unit-tests` | `pre-push` | Runs `bazel test <target>`. Defaults to `//tests/unit/...`; override with `args:` or `BAZEL_UNIT_TEST_TARGET` env var. Near-instant when cache is warm. |

Both hooks are **project-agnostic** (no hardcoded paths) and **graceful** — they skip cleanly if Bazel is not installed.

---

## Dotfiles

### Install on a new machine

```bash
git clone https://github.com/<you>/developer_tools ~/dotfiles/developer_tools
cd ~/dotfiles/developer_tools
./dotfiles/install.sh
```

Flags:
```
./dotfiles/install.sh --git       # git config only
./dotfiles/install.sh --shell     # shell aliases only
./dotfiles/install.sh --dry-run   # preview without making changes
```

The install script is **non-destructive**: it uses `git config --global include.path` (git's native include mechanism) and appends a `source` line to `~/.bash_aliases`. Your existing configs are never overwritten.

### What's in the shared git config (`dotfiles/git/gitconfig_shared`)

- Pull strategy: `rebase = true`
- Rich terminal colors for branch, diff, and status output
- ~20 time-saving aliases: `st`, `lg`, `ds`, `amend`, `undo`, `pf`, `up`, `aliases`, and more

> **Not included** (machine-specific, don't version): `[user]`, `[credential]`, absolute paths in `[core]`.

### What's in the shared shell aliases (`dotfiles/shell/bash_aliases_shared`)

- `ls` / navigation sugar
- `show_disk_space`, `ports`, `myip`, `weather`, `path`, `timestamp`
- Python helpers: `py`, `pip`, `venv`, `pprint_pypath`
- Git shell helpers: `gitm` (stash → switch main → pull), `gnb` (new branch from fresh main)
- Config editing: `open_aliases`, `open_gitconfig`, `open_bashrc`, `source_aliases`, `source_bashrc`

> **Not included** (machine-specific): aliases with hardcoded absolute paths tied to a single machine.

---

## Adding a new hook

1. Add the script to `hooks/`
2. Make it executable: `chmod +x hooks/my_new_hook.sh`
3. Add an entry to `.pre-commit-hooks.yaml`
4. Tag a new release so projects can pin to it

