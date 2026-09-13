#!/usr/bin/env bash
# =============================================================================
# bootstrap.sh — pull developer_tools and run setup.sh in one command
#
# Run without cloning the repo first:
#
#   bash <(curl -fsSL https://raw.githubusercontent.com/vandan-revanur/developer_tools/master/python-cookiecutter/bootstrap.sh) [OPTIONS]
#
# All OPTIONS are forwarded verbatim to setup.sh.  See setup.sh --help (or
# the README) for the full flag reference.
#
# Environment variables:
#   DEVELOPER_TOOLS_REPO   Override the source repo URL
#                          (default: https://github.com/vandan-revanur/developer_tools.git)
#   DEVELOPER_TOOLS_REF    Branch / tag / SHA to checkout
#                          (default: master)
#
# Examples:
#   # Interactive — prompts for every field:
#   bash <(curl -fsSL https://raw.githubusercontent.com/vandan-revanur/developer_tools/master/python-cookiecutter/bootstrap.sh)
#
#   # Fully non-interactive:
#   bash <(curl -fsSL https://raw.githubusercontent.com/vandan-revanur/developer_tools/master/python-cookiecutter/bootstrap.sh) \
#     --project-name "My Project" \
#     --project-slug my-project \
#     --package-name my_project \
#     --description  "Does great things" \
#     --author       "Your Name" \
#     --python-version 3.11 \
#     --coverage-threshold 90 \
#     --git-remote git@github.com:<org>/my-project.git
#
#   # Dry-run (nothing is created):
#   bash <(curl -fsSL https://raw.githubusercontent.com/vandan-revanur/developer_tools/master/python-cookiecutter/bootstrap.sh) --dry-run
#
#   # Pin to a specific release:
#   DEVELOPER_TOOLS_REF=v1.2.0 bash <(curl -fsSL ...)
# =============================================================================
set -euo pipefail

REPO="${DEVELOPER_TOOLS_REPO:-https://github.com/vandan-revanur/developer_tools.git}"
REF="${DEVELOPER_TOOLS_REF:-master}"

# ── colours (best-effort — bootstrap output is minimal) ──────────────────────
if [[ -t 1 ]]; then
  BOLD='\033[1m'; CYAN='\033[0;36m'; GREEN='\033[0;32m'; RESET='\033[0m'
else
  BOLD=''; CYAN=''; GREEN=''; RESET=''
fi
info()    { echo -e "${CYAN}[bootstrap]${RESET} $*"; }
success() { echo -e "${GREEN}[bootstrap]${RESET} $*"; }

# ── guard: git must be available ─────────────────────────────────────────────
command -v git &>/dev/null || {
  echo "[bootstrap] ERROR: git is required but was not found in PATH." >&2
  exit 1
}

# ── clone into a temp dir ────────────────────────────────────────────────────
TMP_DIR="$(mktemp -d)"
# Always clean up the temp clone on exit (success or failure)
trap 'rm -rf "$TMP_DIR"' EXIT

info "Cloning ${BOLD}${REPO}${RESET} @ ${REF} …"
git clone --depth 1 --branch "$REF" "$REPO" "$TMP_DIR/developer_tools" \
  --quiet 2>&1 | grep -v "^$" || true   # suppress blank lines, keep errors

success "Cloned — handing off to setup.sh"
echo

# ── delegate entirely to setup.sh, passing all flags through ─────────────────
exec bash "$TMP_DIR/developer_tools/python-cookiecutter/setup.sh" "$@"

