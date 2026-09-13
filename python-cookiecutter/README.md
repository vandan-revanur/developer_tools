# python-cookiecutter

A [Cookiecutter](https://cookiecutter.readthedocs.io/) template for Python projects with batteries included:

| What | Tool |
|------|------|
| Linting & formatting | [Ruff](https://docs.astral.sh/ruff/) |
| Type checking | [Mypy](https://mypy.readthedocs.io/) |
| Secret scanning | [detect-secrets](https://github.com/Yelp/detect-secrets) |
| Affected-test selection | [pytest-testmon](https://github.com/tarpas/pytest-testmon) |
| Parallel test runner | [pytest-xdist](https://pytest-xdist.readthedocs.io/) |
| Code coverage gate | [pytest-cov](https://pytest-cov.readthedocs.io/) |
| Pre-commit hooks | [pre-commit](https://pre-commit.com/) |
| CI | GitHub Actions |
| Package manager | [uv](https://docs.astral.sh/uv/) |

---

## Using this cookiecutter in a **fresh** repo

### ⚡ One command — no local clone required (recommended)

`bootstrap.sh` clones `developer_tools` into a temporary directory, runs
`setup.sh`, then cleans up.  You only need `bash`, `git`, and `curl`.

```bash
# Interactive — prompts for every field:
bash <(curl -fsSL https://raw.githubusercontent.com/vandan-revanur/developer_tools/master/python-cookiecutter/bootstrap.sh)

# Fully non-interactive — supply everything as flags:
bash <(curl -fsSL https://raw.githubusercontent.com/vandan-revanur/developer_tools/master/python-cookiecutter/bootstrap.sh) \
  --project-name "My Python Project" \
  --project-slug my-python-project \
  --package-name my_python_project \
  --description  "A short description" \
  --author       "Your Name" \
  --python-version 3.11 \
  --coverage-threshold 90 \
  --git-remote git@github.com:<org>/my-python-project.git

# Preview what would happen without making any changes:
bash <(curl -fsSL https://raw.githubusercontent.com/vandan-revanur/developer_tools/master/python-cookiecutter/bootstrap.sh) --dry-run

# Pin to a specific release tag:
DEVELOPER_TOOLS_REF=v1.0.0 bash <(curl -fsSL https://raw.githubusercontent.com/vandan-revanur/developer_tools/master/python-cookiecutter/bootstrap.sh)
```

**What `bootstrap.sh` does:**

1. Shallow-clones `developer_tools` to a temp directory.
2. Delegates immediately to `setup.sh` inside that clone, forwarding all flags.
3. `setup.sh` then handles everything end-to-end (see below).
4. The temp clone is deleted automatically on exit.

**Environment variable overrides for `bootstrap.sh`:**

| Variable | Default | Description |
|---|---|---|
| `DEVELOPER_TOOLS_REPO` | `https://github.com/vandan-revanur/developer_tools.git` | Override the source repo (e.g. a fork) |
| `DEVELOPER_TOOLS_REF` | `master` | Branch, tag, or SHA to check out |

---

### What `setup.sh` does (end-to-end)

Once the repo is available (either cloned by `bootstrap.sh` or already on disk),
`setup.sh` performs every step automatically:

1. Checks for **uv** and **cookiecutter** — installs them if missing.
2. Collects project variables (flags take precedence; missing values are prompted).
3. Runs `cookiecutter` to generate the project directory.
4. Inside the new project: `uv sync`, `detect-secrets scan`, installs pre-commit
   hooks for both `pre-commit` and `pre-push` stages.
5. Smoke-test pass: `pre-commit run --all-files` + `pytest`.
6. `git init` + initial commit; optionally `git remote add origin` + `git push`.

**Available flags** (all flags work identically whether you call `bootstrap.sh` or `setup.sh` directly):

| Flag | Description | Default |
|------|-------------|---------|
| `--project-name NAME` | Human-readable project name | prompted |
| `--project-slug SLUG` | Directory / repo name (kebab-case) | derived from name |
| `--package-name PKG` | Python package name (snake_case) | derived from slug |
| `--description DESC` | One-line description | prompted |
| `--author AUTHOR` | Author name | `git config user.name` |
| `--python-version VER` | Minimum Python version | `3.11` |
| `--coverage-threshold N` | Minimum coverage % | `90` |
| `--output-dir DIR` | Where to create the project | `.` (current dir) |
| `--git-remote URL` | Add remote `origin` and push | *(skip)* |
| `--no-verify` | Skip the pre-commit + pytest smoke tests | off |
| `--dry-run` | Print what would happen; make no changes | off |

---

### Alternative: run `setup.sh` from a local clone

If you already have `developer_tools` cloned:

```bash
cd /path/to/developer_tools/python-cookiecutter

# Interactive:
./setup.sh

# Non-interactive:
./setup.sh \
  --project-name "My Python Project" \
  --project-slug my-python-project \
  --package-name my_python_project \
  --description  "A short description" \
  --author       "Your Name" \
  --python-version 3.11 \
  --coverage-threshold 90 \
  --git-remote git@github.com:<org>/my-python-project.git
```

---

### Manual setup (step-by-step reference)

<details>
<summary>Expand if you prefer to run each step yourself</summary>

#### 1. Install cookiecutter

```bash
uv tool install cookiecutter
```

#### 2. Generate the project

```bash
# From the developer_tools repo root:
cookiecutter /path/to/developer_tools/python-cookiecutter

# Or directly from GitHub:
cookiecutter gh:vandan-revanur/developer_tools --directory python-cookiecutter
```

You will be prompted for:

| Variable | Default | Description |
|----------|---------|-------------|
| `project_name` | `My Python Project` | Human-readable project name |
| `project_slug` | `my-python-project` | Directory / repo name (kebab-case) |
| `package_name` | `my_python_project` | Python package name (snake_case) |
| `description` | *(prompt)* | One-line description |
| `author` | `Your Name` | Author name |
| `python_version` | `3.11` | Minimum Python version |
| `coverage_threshold` | `90` | Minimum coverage % (CI fails below this) |

#### 3. Bootstrap the generated project

```bash
cd my-python-project
uv sync
uv run detect-secrets scan > .secrets.baseline
uv run pre-commit install --install-hooks
uv run pre-commit install --hook-type pre-push
uv run pre-commit run --all-files
uv run pytest tests/unit/ -n auto --cov=my_python_project
```

#### 4. Initialise git and push

```bash
git init
git add .
git commit -m "chore: initial project scaffold from python-cookiecutter"
git remote add origin git@github.com:<org>/<repo>.git
git push -u origin main
```

</details>

---

## Incorporating the cookiecutter into an **existing** repo

Use this approach when you want to adopt the same tooling in a project that already has code and tests.

### 1. Generate into a temporary directory

```bash
cookiecutter /path/to/developer_tools/python-cookiecutter \
  --output-dir /tmp \
  project_slug="scratch" \
  package_name="scratch"
```

### 2. Cherry-pick the config files you need

Copy the relevant files over your existing repo, adjusting paths as needed:

```bash
EXISTING=~/src/my-existing-project
SCRATCH=/tmp/scratch

# Pre-commit hooks
cp $SCRATCH/.pre-commit-config.yaml $EXISTING/

# GitHub Actions CI
mkdir -p $EXISTING/.github/workflows
cp $SCRATCH/.github/workflows/ci.yml $EXISTING/.github/workflows/

# Editor config
cp $SCRATCH/.editorconfig $EXISTING/

# Secrets baseline (if you don't have one already)
cp $SCRATCH/.secrets.baseline $EXISTING/
```

Then edit each file to match your actual package name, test paths and Python version.

### 3. Add dev dependencies to your existing `pyproject.toml`

If you already have a `pyproject.toml`, add the `[dependency-groups]` section:

```toml
[dependency-groups]
dev = [
    "pytest>=8.0",
    "pytest-cov>=5.0",
    "ruff>=0.11",
    "mypy>=1.0",
    "pytest-testmon>=2.2.0",
    "pytest-xdist>=3.8.0",
]
```

And the tool configuration sections for `ruff`, `mypy`, `pytest`, and `coverage`
(see the generated `pyproject.toml` for reference values).

### 4. Update paths in `.pre-commit-config.yaml`

Edit the two local hooks at the bottom to point at your actual test directory:

```yaml
- id: pytest-testmon
  entry: .venv/bin/pytest <your_tests_unit_dir> --testmon

- id: pytest-xdist-full-unit
  entry: .venv/bin/pytest <your_tests_unit_dir> -n auto
```

### 5. Bootstrap

```bash
cd $EXISTING
uv sync
uv run detect-secrets scan > .secrets.baseline   # if not already present
uv run pre-commit install --install-hooks
uv run pre-commit install --hook-type pre-push
uv run pre-commit run --all-files
```

---

## What the CI pipeline does

```
push / PR
│
├── lint (ruff check, ruff format --check, mypy)   ← fast gate, ~30 s
│
├── unit  (pytest -n auto --cov --cov-fail-under)  ← parallel, needs: lint
│
└── integration  (pytest tests/integration/)       ← needs: unit
```

All jobs run on `ubuntu-latest` using [astral-sh/setup-uv](https://github.com/astral-sh/setup-uv)
for reproducible, fast installs.

---

## Pre-commit hook behaviour

| Hook | Stage | What it does |
|------|-------|-------------|
| `trailing-whitespace` | pre-commit | Strips trailing whitespace |
| `end-of-file-fixer` | pre-commit | Ensures files end with a newline |
| `check-yaml` | pre-commit | Validates YAML syntax |
| `check-merge-conflict` | pre-commit | Blocks accidental conflict markers |
| `check-added-large-files` | pre-commit | Warns on large file additions |
| `ruff` | pre-commit | Lints Python (with auto-fix) |
| `ruff-format` | pre-commit | Formats Python |
| `detect-secrets` | pre-commit | Checks for leaked secrets |
| `pytest-testmon` | pre-commit | Runs **only** tests affected by changed files |
| `pytest-xdist` | pre-push | Runs **full** unit suite in parallel before push |

