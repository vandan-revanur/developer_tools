#!/usr/bin/env bash
# dotfiles/install.sh
#
# Non-destructive install: wires the shared configs into the current machine
# using git's [include] mechanism and shell sourcing.
# Nothing in your existing ~/.gitconfig or ~/.bash_aliases is overwritten.
#
# Usage:
#   ./dotfiles/install.sh             # install everything
#   ./dotfiles/install.sh --git       # git config only
#   ./dotfiles/install.sh --shell     # shell aliases only
#   ./dotfiles/install.sh --dry-run   # preview what would change

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GITCONFIG_SHARED="${REPO_ROOT}/dotfiles/git/gitconfig_shared"
ALIASES_SHARED="${REPO_ROOT}/dotfiles/shell/bash_aliases_shared"

DRY_RUN=false
DO_GIT=true
DO_SHELL=true

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=true ;;
    --git)     DO_SHELL=false ;;
    --shell)   DO_GIT=false ;;
    --help|-h)
      echo "Usage: $0 [--git] [--shell] [--dry-run]"
      exit 0
      ;;
  esac
done

log() { echo "  $*"; }
run() {
  if $DRY_RUN; then
    echo "  [dry-run] $*"
  else
    eval "$@"
  fi
}

echo ""
echo "╔══════════════════════════════════════════════╗"
echo "║        developer_tools dotfile install       ║"
echo "╚══════════════════════════════════════════════╝"
$DRY_RUN && echo "  ── DRY RUN — no changes will be made ──"
echo ""

# ── 1. Git config ─────────────────────────────────────────────────────────────
if $DO_GIT; then
  echo "▶ Git shared config"

  CURRENT_INCLUDES=$(git config --global --get-all include.path 2>/dev/null || true)

  if echo "$CURRENT_INCLUDES" | grep -qF "$GITCONFIG_SHARED"; then
    log "already included — skipping"
  else
    log "adding include.path → ${GITCONFIG_SHARED}"
    run "git config --global --add include.path '${GITCONFIG_SHARED}'"
    log "✔ done (verify with: git config --global --list | grep -A1 'include')"
  fi
  echo ""
fi

# ── 2. Shell aliases ──────────────────────────────────────────────────────────
if $DO_SHELL; then
  echo "▶ Shell aliases"

  ALIASES_FILE="${HOME}/.bash_aliases"
  SOURCE_LINE="source \"${ALIASES_SHARED}\""

  if [[ -f "$ALIASES_FILE" ]] && grep -qF "$ALIASES_SHARED" "$ALIASES_FILE"; then
    log "already sourced in ${ALIASES_FILE} — skipping"
  else
    log "appending source line to ${ALIASES_FILE}"
    run "echo '' >> '${ALIASES_FILE}'"
    run "echo '# developer_tools shared aliases' >> '${ALIASES_FILE}'"
    run "echo '${SOURCE_LINE}' >> '${ALIASES_FILE}'"
    log "✔ done (run 'source ~/.bash_aliases' or open a new shell to activate)"
  fi
  echo ""
fi

echo "Install complete."
if ! $DRY_RUN; then
  echo ""
  echo "  Tip: run 'git config --global --list' to verify git settings."
  echo "  Tip: run 'source ~/.bash_aliases' to activate shell aliases now."
fi

