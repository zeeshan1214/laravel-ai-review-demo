#!/usr/bin/env bash
# PostToolUse hook (Edit|MultiEdit|Write): format the PHP file the agent just edited with the
# project's own PHP_CodeSniffer rules (phpcs.xml, PSR-12), then report anything left unfixed.
#
# Exit 0  = clean (or not a PHP file): nothing shown to the agent.
# Exit 2  = phpcbf could not fix everything: stderr is shown to the agent so it fixes the rest.
set -u

input=$(cat)
file=$(printf '%s' "$input" | php -r '$d = json_decode(stream_get_contents(STDIN), true); echo $d["tool_input"]["file_path"] ?? "";')

case "$file" in
  *.blade.php) exit 0 ;;   # Blade templates are not PHP_CodeSniffer's job
  *.php) ;;
  *) exit 0 ;;
esac
[ -f "$file" ] || exit 0

root="${CLAUDE_PROJECT_DIR:-$(git -C "$(dirname "$file")" rev-parse --show-toplevel 2>/dev/null)}"
[ -x "$root/vendor/bin/phpcbf" ] || exit 0
cd "$root" || exit 0

# phpcbf exits 1 when it fixed something; that is success here.
./vendor/bin/phpcbf -q --standard=phpcs.xml "$file" >/dev/null 2>&1

remaining=$(./vendor/bin/phpcs -q --report=emacs --standard=phpcs.xml "$file" 2>/dev/null)
if [ -n "$remaining" ]; then
  {
    echo "phpcs found issues that phpcbf could not auto-fix in $file:"
    echo "$remaining"
  } >&2
  exit 2
fi
exit 0
