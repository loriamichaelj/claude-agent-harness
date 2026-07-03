#!/usr/bin/env bash
# PostToolUse hook (matcher: Edit|Write) — runs after every file edit/write.
#
# Contract: event JSON arrives on stdin. exit 0 = no decision; exit 2 = block
# and feed stderr back to Claude; any other code = non-blocking error.
#
# This placeholder no-ops safely so a fresh clone runs green. Wire in your
# formatter/linter on the changed file — that's the highest-value harness hook,
# because it enforces style on every edit for free (memory guides, hooks
# guarantee). Example wiring is commented out below.
set -euo pipefail

# The changed file path is in the event JSON on stdin. With `jq` available:
#
#   file=$(jq -r '.tool_input.file_path // empty')
#   [ -z "$file" ] && exit 0
#
#   case "$file" in
#     *.ts|*.tsx|*.js|*.jsx) npx --no-install prettier --write "$file" && npx --no-install eslint --fix "$file" ;;
#     *.py)                  ruff format "$file" && ruff check --fix "$file" ;;
#     *.go)                  gofmt -w "$file" ;;
#     *.rs)                  rustfmt "$file" ;;
#   esac
#
# If the linter reports an unfixable error you want Claude to see and correct,
# print it to stderr and `exit 2`.

exit 0
