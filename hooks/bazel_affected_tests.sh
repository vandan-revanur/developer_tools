#!/usr/bin/env bash
# hooks/bazel_affected_tests.sh
#
# Pre-commit hook: run only the Bazel py_test targets affected by staged .py files.
#
# How it works
# ────────────
# 1. Collect all staged .py files.
# 2. Derive the Bazel label for each file from its path:
#       src/foo/bar.py  →  //src/foo:bar
#       root_file.py    →  //:root_file
# 3. Use `bazel query "rdeps(//..., <label>) intersect kind(py_test, //...)"` to
#    find every test target that transitively depends on the changed source.
# 4. Run only those targets — Bazel serves anything unchanged from its cache.
#
# Special cases
# ─────────────
#   __init__.py   → query all py_test targets that depend on the whole package
#   conftest.py   → run all py_test targets in the same directory tier
#   test_*.py     → run the test target directly (it IS the target)
#
# This script is project-agnostic: it contains no hardcoded package or module
# names. It works for any Bazel Python workspace where targets follow the
# convention:  <dir>/<module>.py  →  //<dir>:<module>
#
# Usage in .pre-commit-config.yaml:
#   - repo: https://github.com/<you>/developer_tools
#     rev: v1.0.0
#     hooks:
#       - id: bazel-affected-tests

set -euo pipefail

REPO_ROOT=$(git rev-parse --show-toplevel)
cd "$REPO_ROOT"

# ── Guard: skip gracefully if Bazel is not installed ─────────────────────────
if ! command -v bazel &>/dev/null; then
  echo "⚠  bazel not found — skipping affected-test check."
  exit 0
fi

# ── Collect staged .py files ──────────────────────────────────────────────────
mapfile -t STAGED < <(git diff --cached --name-only --diff-filter=ACMR -- '*.py')

if [[ ${#STAGED[@]} -eq 0 ]]; then
  echo "ℹ  No staged .py files — skipping Bazel tests."
  exit 0
fi

echo "▶  Staged Python files:"
printf '     %s\n' "${STAGED[@]}"
echo ""

# ── Helper: add a test target (dedup) ────────────────────────────────────────
declare -A _SEEN=()
declare -a TEST_TARGETS=()

add_test() {
  local t="$1"
  [[ -n "${_SEEN[$t]+x}" ]] && return
  _SEEN["$t"]=1
  TEST_TARGETS+=("$t")
}

# ── Helper: bazel label for a file path ──────────────────────────────────────
# <dir>/<file>.py  →  //<dir>:<file>
# <file>.py        →  //:<file>
bazel_label() {
  local file="$1"
  local dir base
  dir=$(dirname "$file")
  base=$(basename "$file" .py)
  if [[ "$dir" == "." ]]; then
    echo "//:${base}"
  else
    echo "//${dir}:${base}"
  fi
}

# ── Helper: find py_test targets that transitively depend on a label ─────────
rdeps_tests() {
  local label="$1"
  bazel query \
    "rdeps(//..., ${label}) intersect kind(py_test, //...)" \
    --output label --noshow_progress 2>/dev/null || true
}

# ── Map each staged file → Bazel label → affected test targets ───────────────
for file in "${STAGED[@]}"; do
  dir=$(dirname "$file")
  base=$(basename "$file" .py)

  case "$base" in

    # ── __init__.py — affects every test that uses the package ───────────────
    __init__)
      while IFS= read -r t; do add_test "$t"; done < <(
        bazel query \
          "kind(py_test, //...) intersect rdeps(//..., //${dir}:all)" \
          --output label --noshow_progress 2>/dev/null || true
      )
      ;;

    # ── conftest.py — affects all tests in the same directory ────────────────
    conftest)
      while IFS= read -r t; do add_test "$t"; done < <(
        bazel query "kind(py_test, //${dir}/...)" \
          --output label --noshow_progress 2>/dev/null || true
      )
      ;;

    # ── test file itself — run it directly ───────────────────────────────────
    test_*)
      add_test "$(bazel_label "$file")"
      ;;

    # ── any other source file — find all tests that depend on it ─────────────
    *)
      label="$(bazel_label "$file")"
      while IFS= read -r t; do add_test "$t"; done < <(rdeps_tests "$label")
      ;;

  esac
done

# ── Run ───────────────────────────────────────────────────────────────────────
if [[ ${#TEST_TARGETS[@]} -eq 0 ]]; then
  echo "ℹ  No affected test targets found — skipping Bazel tests."
  exit 0
fi

echo "▶  Affected test targets:"
printf '     %s\n' "${TEST_TARGETS[@]}"
echo ""

exec bazel test "${TEST_TARGETS[@]}" --test_output=errors

