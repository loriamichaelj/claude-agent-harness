#!/usr/bin/env bash
# SubagentStop hook — fires when a subagent finishes. The matcher (set in
# settings.json) can narrow to a specific agent name; unset means all workers.
#
# Event JSON on stdin includes which agent stopped. Use this to tear down
# per-agent resources, audit delegation, or log worker completions. Placeholder
# no-ops. exit 0 = fine; exit 2 would block the stop and feed stderr back.
set -euo pipefail

# Example: append an audit line (uncomment; requires jq).
#   agent=$(jq -r '.subagent_type // .agent_name // "unknown"')
#   printf '%s worker finished\n' "$agent" >> "${CLAUDE_PROJECT_DIR}/.claude/worker-audit.log"

exit 0
