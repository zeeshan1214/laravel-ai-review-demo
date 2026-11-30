#!/usr/bin/env bash
# PreToolUse hook (Bash): block destructive database commands unless they explicitly target the
# throwaway test connection (--database=mysql_testing).
#
# Exit 0 = allowed.  Exit 2 = blocked: the command does not run and stderr is shown to the agent.
set -u

cmd=$(php -r '$d = json_decode(stream_get_contents(STDIN), true); echo $d["tool_input"]["command"] ?? "";')

destructive='artisan[[:space:]]+(migrate:(fresh|refresh|reset|rollback)|db:wipe)([[:space:]]|$)'
testing_db='--database(=|[[:space:]]+)mysql_testing([[:space:]]|$)'

# Check each chained command on its own, so "safe && unsafe" cannot hide behind the safe one.
while IFS= read -r segment; do
  if printf '%s' "$segment" | grep -Eq "$destructive" && ! printf '%s' "$segment" | grep -Eq -- "$testing_db"; then
    {
      echo "Blocked by .claude/hooks/guard-db.sh: this command can wipe or roll back a real database:"
      echo "  $(printf '%s' "$segment" | sed 's/^[[:space:]]*//')"
      echo "Destructive migrate/db commands are only allowed with --database=mysql_testing."
      echo "If you really need this on another database, stop and ask the human to run it."
    } >&2
    exit 2
  fi
done < <(printf '%s\n' "$cmd" | sed -E 's/(&&|\|\||;|\|)/\n/g')
exit 0
