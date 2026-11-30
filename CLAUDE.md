@AGENTS.md

## Claude Code specifics

The rules above apply to every tool. This section only covers what Claude Code adds.

### Skills (load the matching one before you start)

| Skill | Use it when |
|---|---|
| `laravel-pr-review` | Reviewing a diff, a branch or a PR, or self-checking before you open one |
| `write-feature-test` | Writing or fixing any PHPUnit test |
| `bookstack-permissions` | Touching any query, controller or view that reads or changes shelves, books, chapters or pages |

### Hooks (already wired in `.claude/settings.json`)

- **After every PHP edit**, `.claude/hooks/format-php.sh` runs `phpcbf` on that file. Don't hand-format.
- **Before every shell command**, `.claude/hooks/guard-db.sh` blocks destructive database commands unless they
  target `--database=mysql_testing`. If it blocks you, don't look for a way around it. Ask the human.

### Working style

- Write the failing test first, then the fix, then run the related tests.
- Keep PRs small: one behaviour change per PR, with its test.
