#!/usr/bin/env bash
# hooks/bazel_full_unit_tests.sh
#
# Pre-push hook: run the complete unit test suite via Bazel.
#
# Why this is fast in practice
# ─────────────────────────────
# The pre-commit hook (bazel_affected_tests.sh) keeps the Bazel cache warm on
# every commit. By the time you push, all unit targets whose inputs have not
# changed are already cached — Bazel serves them in milliseconds.
#
# Worst case (first push, cold cache):  depends on suite size
# Typical case (cache warm):            < 5 s
#
# Configuration
# ─────────────
# Pass the Bazel unit test target pattern as the first argument, or set the
# BAZEL_UNIT_TEST_TARGET environment variable. Defaults to //tests/unit/...
#
# Example in .pre-commit-config.yaml:
#   - repo: https://github.com/<you>/developer_tools
#     rev: v1.0.0
#     hooks:
#       - id: bazel-full-unit-tests
#         args: ["//my_custom/unit/..."]

set -euo pipefail

REPO_ROOT=$(git rev-parse --show-toplevel)
cd "$REPO_ROOT"

if ! command -v bazel &>/dev/null; then
  echo "⚠  bazel not found — skipping full unit-test check."
  exit 0
fi

# ── Resolve target pattern ────────────────────────────────────────────────────
# Priority: CLI arg → env var → default
TARGET="${1:-${BAZEL_UNIT_TEST_TARGET:-//tests/unit/...}}"

echo "▶  Running full unit test suite via Bazel..."
echo "   Target: ${TARGET}"
echo "   (cached targets are served instantly — only changed modules execute)"
echo ""

exec bazel test "${TARGET}" --test_output=errors

