#!/usr/bin/env bash
# =============================================================================
# setup.sh — full bootstrap for python-cookiecutter
#
# Normally invoked via bootstrap.sh (no local clone needed):
#
#   bash <(curl -fsSL https://raw.githubusercontent.com/vandan-revanur/developer_tools/master/python-cookiecutter/bootstrap.sh) [OPTIONS]
#
# Can also be run directly if developer_tools is already cloned:
#
#   ./setup.sh [OPTIONS]
#
# Options:
#   --project-name NAME        Human-readable project name  (default: prompted)
#   --project-slug SLUG        Directory / repo name (kebab-case)
#   --package-name PKG         Python package name (snake_case)
#   --description DESC         One-line description
#   --author AUTHOR            Author name
#   --python-version VERSION   Minimum Python version  (default: 3.11)
#   --coverage-threshold PCT   Minimum coverage %      (default: 90)
#   --output-dir DIR           Where to create the project (default: .)
#   --git-remote URL           Add this remote as 'origin' and push
#   --no-verify                Skip the final pre-commit + pytest smoke tests
#   --dry-run                  Print what would happen; make no changes
#   -h, --help                 Show this help and exit
#
# Examples:
#   # Fully interactive (guided prompts):
#   ./setup.sh
#
#   # Fully non-interactive:
#   ./setup.sh \
#     --project-name "Awesome Lib" \
#     --project-slug awesome-lib \
#     --package-name awesome_lib \
#     --description "Does awesome things" \
#     --author "Jane Doe" \
#     --python-version 3.12 \
#     --coverage-threshold 85 \
#     --git-remote git@github.com:org/awesome-lib.git
# =============================================================================
set -euo pipefail

# ── colours ──────────────────────────────────────────────────────────────────
if [[ -t 1 ]]; then
  BOLD='\033[1m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
  RED='\033[0;31m'; CYAN='\033[0;36m'; RESET='\033[0m'
else
  BOLD=''; GREEN=''; YELLOW=''; RED=''; CYAN=''; RESET=''
fi

info()    { echo -e "${CYAN}[INFO]${RESET}  $*"; }
success() { echo -e "${GREEN}[OK]${RESET}    $*"; }
warn()    { echo -e "${YELLOW}[WARN]${RESET}  $*"; }
error()   { echo -e "${RED}[ERROR]${RESET} $*" >&2; }
step()    { echo -e "\n${BOLD}==> $*${RESET}"; }
die()     { error "$*"; exit 1; }

# ── locate this script so cookiecutter path is always correct ─────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ── defaults ─────────────────────────────────────────────────────────────────
OPT_PROJECT_NAME=""
OPT_PROJECT_SLUG=""
OPT_PACKAGE_NAME=""
OPT_DESCRIPTION=""
OPT_AUTHOR=""
OPT_PYTHON_VERSION=""
OPT_COVERAGE_THRESHOLD=""
OPT_OUTPUT_DIR="."
OPT_GIT_REMOTE=""
OPT_NO_VERIFY=false
OPT_DRY_RUN=false

# ── parse args ────────────────────────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
  case "$1" in
    --project-name)       OPT_PROJECT_NAME="$2";       shift 2 ;;
    --project-slug)       OPT_PROJECT_SLUG="$2";       shift 2 ;;
    --package-name)       OPT_PACKAGE_NAME="$2";       shift 2 ;;
    --description)        OPT_DESCRIPTION="$2";        shift 2 ;;
    --author)             OPT_AUTHOR="$2";             shift 2 ;;
    --python-version)     OPT_PYTHON_VERSION="$2";     shift 2 ;;
    --coverage-threshold) OPT_COVERAGE_THRESHOLD="$2"; shift 2 ;;
    --output-dir)         OPT_OUTPUT_DIR="$2";         shift 2 ;;
    --git-remote)         OPT_GIT_REMOTE="$2";         shift 2 ;;
    --no-verify)          OPT_NO_VERIFY=true;          shift ;;
    --dry-run)            OPT_DRY_RUN=true;            shift ;;
    -h|--help)
      sed -n '/^# Usage:/,/^# ====/p' "$0" | sed 's/^# \?//'
      exit 0 ;;
    *) die "Unknown option: $1  (run with --help)" ;;
  esac
done

# ── dry-run helper ────────────────────────────────────────────────────────────
run() {
  if $OPT_DRY_RUN; then
    echo -e "  ${YELLOW}[dry-run]${RESET} $*"
  else
    "$@"
  fi
}

# ── helper: prompt with default ───────────────────────────────────────────────
prompt() {
  # prompt <var_name> <question> <default>
  local var_name="$1" question="$2" default="$3" value
  if [[ -n "${!var_name}" ]]; then
    return  # already set via flag
  fi
  read -r -p "$(echo -e "${BOLD}${question}${RESET} [${default}]: ")" value
  value="${value:-$default}"
  printf -v "$var_name" '%s' "$value"
}

# ── helper: derive slug / package from name ───────────────────────────────────
slugify()   { echo "$1" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g' | sed 's/--*/-/g' | sed 's/^-//;s/-$//'; }
packageify(){ echo "$1" | tr '-' '_' | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9_]/_/g'; }

# ── step 1: check / install prerequisites ─────────────────────────────────────
step "Checking prerequisites"

# uv
if ! command -v uv &>/dev/null; then
  warn "uv not found — installing via the official installer..."
  run curl -LsSf https://astral.sh/uv/install.sh | sh
  # shellcheck disable=SC1090
  [[ -f "$HOME/.local/bin/env" ]] && run source "$HOME/.local/bin/env"
  command -v uv &>/dev/null || die "uv installation failed. Install manually: https://docs.astral.sh/uv/getting-started/installation/"
fi
success "uv $(uv --version 2>/dev/null | head -1)"

# cookiecutter (use uv tool so it's isolated)
if ! command -v cookiecutter &>/dev/null; then
  info "cookiecutter not found — installing with: uv tool install cookiecutter"
  run uv tool install cookiecutter
  if ! $OPT_DRY_RUN; then
    # Add uv tools bin to PATH for this session if needed
    UV_TOOLS_BIN="$(uv tool dir 2>/dev/null)/bin"
    if [[ -d "$UV_TOOLS_BIN" && ":$PATH:" != *":$UV_TOOLS_BIN:"* ]]; then
      export PATH="$UV_TOOLS_BIN:$PATH"
    fi
    command -v cookiecutter &>/dev/null || die "cookiecutter installation failed. Try: uv tool install cookiecutter"
  fi
fi
if ! $OPT_DRY_RUN; then
  success "cookiecutter $(cookiecutter --version 2>/dev/null | head -1)"
else
  success "cookiecutter (skipped — dry-run)"
fi

# ── step 2: gather project variables ─────────────────────────────────────────
step "Project configuration"

prompt OPT_PROJECT_NAME     "Project name"         "My Python Project"
# derive slug + package from name if not set
[[ -z "$OPT_PROJECT_SLUG" ]]    && OPT_PROJECT_SLUG="$(slugify "$OPT_PROJECT_NAME")"
[[ -z "$OPT_PACKAGE_NAME" ]]    && OPT_PACKAGE_NAME="$(packageify "$OPT_PROJECT_SLUG")"

prompt OPT_PROJECT_SLUG     "Project slug (kebab)"  "$OPT_PROJECT_SLUG"
prompt OPT_PACKAGE_NAME     "Package name (snake)"  "$OPT_PACKAGE_NAME"
prompt OPT_DESCRIPTION      "Short description"     "A short description of the project"
prompt OPT_AUTHOR           "Author name"           "$(git config user.name 2>/dev/null || echo 'Your Name')"
prompt OPT_PYTHON_VERSION   "Python version"        "3.11"
prompt OPT_COVERAGE_THRESHOLD "Coverage threshold %" "90"

echo
info "Will create project: ${BOLD}${OPT_PROJECT_SLUG}${RESET} in ${OPT_OUTPUT_DIR}/"
echo -e "  package_name       = ${OPT_PACKAGE_NAME}"
echo -e "  description        = ${OPT_DESCRIPTION}"
echo -e "  author             = ${OPT_AUTHOR}"
echo -e "  python_version     = ${OPT_PYTHON_VERSION}"
echo -e "  coverage_threshold = ${OPT_COVERAGE_THRESHOLD}"

# ── step 3: generate project via cookiecutter ─────────────────────────────────
step "Generating project from cookiecutter template"

PROJECT_DIR="${OPT_OUTPUT_DIR}/${OPT_PROJECT_SLUG}"
if [[ -d "$PROJECT_DIR" && ! "$OPT_DRY_RUN" == "true" ]]; then
  die "Directory '${PROJECT_DIR}' already exists. Remove it or choose a different slug."
fi

run cookiecutter "$SCRIPT_DIR" \
  --no-input \
  --output-dir "$OPT_OUTPUT_DIR" \
  project_name="$OPT_PROJECT_NAME" \
  project_slug="$OPT_PROJECT_SLUG" \
  package_name="$OPT_PACKAGE_NAME" \
  description="$OPT_DESCRIPTION" \
  author="$OPT_AUTHOR" \
  python_version="$OPT_PYTHON_VERSION" \
  coverage_threshold="$OPT_COVERAGE_THRESHOLD"

success "Project generated at ${PROJECT_DIR}"

# ── step 4: initialise git (must exist before detect-secrets / pre-commit) ────
step "Initialising git repository"

if ! $OPT_DRY_RUN; then
  cd "$PROJECT_DIR"
fi
run git init

# ── step 5: bootstrap the generated project ───────────────────────────────────
step "Bootstrapping project"

# 5a. create venv + install dev deps
info "Running: uv sync"
run uv sync

# 5b. initialise detect-secrets baseline
info "Running: detect-secrets scan"
run uv run detect-secrets scan --baseline .secrets.baseline

# 5c. install pre-commit hooks
info "Installing pre-commit hooks (pre-commit + pre-push stages)"
run uv run pre-commit install --install-hooks
run uv run pre-commit install --hook-type pre-push

success "Bootstrap complete"

# ── step 6: smoke tests (optional) ────────────────────────────────────────────
if ! $OPT_NO_VERIFY; then
  step "Running smoke tests"

  info "Running: pre-commit run --all-files"
  run uv run pre-commit run --all-files || warn "pre-commit reported issues — review output above"

  info "Running: pytest tests/unit/ -n auto --cov=${OPT_PACKAGE_NAME}"
  run uv run pytest tests/unit/ -n auto --cov="$OPT_PACKAGE_NAME" || warn "pytest reported failures — review output above"

  success "Smoke tests done"
fi

# ── step 7: initial commit ────────────────────────────────────────────────────
step "Creating initial commit"

# The pre-commit hook may auto-fix files on first run (e.g. end-of-file-fixer).
# That makes the first commit attempt fail by design, so retry once after re-staging.
run git add .
if ! $OPT_DRY_RUN; then
  if ! git commit -m "chore: initial project scaffold from python-cookiecutter"; then
    warn "pre-commit auto-fixed files on first attempt, re-staging and retrying commit"
    git add .
    git commit -m "chore: initial project scaffold from python-cookiecutter"
  fi
else
  run git commit -m "chore: initial project scaffold from python-cookiecutter"
fi

# Use the branch name git init actually created (depends on the user's
# init.defaultBranch config) instead of assuming "main".
CURRENT_BRANCH="$(git branch --show-current 2>/dev/null || echo main)"

if [[ -n "$OPT_GIT_REMOTE" ]]; then
  run git remote add origin "$OPT_GIT_REMOTE"
  info "Pushing to origin ${CURRENT_BRANCH}..."
  run git push -u origin "$CURRENT_BRANCH"
  success "Pushed to ${OPT_GIT_REMOTE}"
else
  info "No --git-remote supplied, skipping remote add / push."
  info "When ready, run:"
  echo "    git remote add origin git@github.com:<org>/${OPT_PROJECT_SLUG}.git"
  echo "    git push -u origin ${CURRENT_BRANCH}"
fi

# ── done ──────────────────────────────────────────────────────────────────────
echo
success "🎉  ${BOLD}${OPT_PROJECT_SLUG}${RESET} is ready!"
if ! $OPT_DRY_RUN; then
  echo -e "    ${CYAN}cd ${PROJECT_DIR}${RESET}"
fi



