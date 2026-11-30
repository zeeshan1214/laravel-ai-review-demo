# AI code review setup for Laravel teams: a live demo

AI coding tools now write code faster than teams can review it. Agents also ignore a team's conventions
and repeat mistakes the team already fixed. This repo shows the fix on a real Laravel codebase that I didn't
write: **[BookStack](https://github.com/BookStackApp/BookStack)** (Laravel 13, 19k ★, 157 test files).

Everything added on top of BookStack is in a few small commits after the `import` tag:

```bash
git diff import..main --stat
```

## See it catch a bad pull request

**[Demo PR: "Add recent changes page for books"](https://github.com/zeeshan1214/laravel-ai-review-demo/pull/1)**
looks like a typical AI-written feature. It's clean, it's commented, it passes the linter, and it works when you
click through it as an admin. It also has five real problems:

| # | Problem | What actually happens |
|---|---|---|
| 1 | Skips BookStack's permission layer | A viewer who gets a 404 on a restricted page can read its name in the list. Restricted books and other users' drafts leak too |
| 2 | N+1 queries | The query count grows with every page in the book |
| 3 | Unvalidated `?days=` and `?sort=` | `?days=abc` returns a 500, and `?sort=` goes straight into `ORDER BY` |
| 4 | Hardcoded English | Bypasses the lang files every other screen uses |
| 5 | No tests | Nothing proves a restricted user can't see restricted content |

In testing, the review checklist flagged all five and returned **Block merge**. It wasn't told what to look
for. Its inline comments show up on the PR after the review workflow runs.

## What's in the setup

| File | What it does |
|---|---|
| [`AGENTS.md`](AGENTS.md) | Rules every AI tool reads (Claude Code, Cursor, Codex, Copilot): folder map, commands, and 7 non-negotiable rules taken from this codebase |
| [`CLAUDE.md`](CLAUDE.md) | Imports `AGENTS.md` and lists the Claude Code skills and hooks |
| [`laravel-pr-review`](.claude/skills/laravel-pr-review/SKILL.md) | The review checklist, ordered by severity. Every finding must be confirmed in the code and name how it fails |
| [`bookstack-permissions`](.claude/skills/bookstack-permissions/SKILL.md) | Domain knowledge: how visibility works, and the traps (`$book->pages` is *not* permission-filtered) |
| [`write-feature-test`](.claude/skills/write-feature-test/SKILL.md) | How this codebase writes tests, including the "restricted user can't see it" test |
| [`format-php.sh`](.claude/hooks/format-php.sh) | Formats every PHP file the agent edits with the project's own phpcs rules |
| [`guard-db.sh`](.claude/hooks/guard-db.sh) | Blocks `migrate:fresh`, `db:wipe` and similar commands unless they target the test database |
| [`ai-review.yml`](.github/workflows/ai-review.yml) | Runs the same review checklist on every pull request and posts inline comments |
| [`tests.yml`](.github/workflows/tests.yml) | phpcs plus the full PHPUnit suite on MySQL 8 |

The review on GitHub and the review a developer runs locally use **the same checklist file**. One source of
truth, no drift.

## Run it yourself

```bash
git clone https://github.com/zeeshan1214/laravel-ai-review-demo.git && cd laravel-ai-review-demo
composer install
docker run -d --name bookstack-test-db -p 127.0.0.1:3307:3306 \
  -e MYSQL_ROOT_PASSWORD=root -e MYSQL_DATABASE=bookstack-test \
  -e MYSQL_USER=bookstack-test -e MYSQL_PASSWORD=bookstack-test mysql:8.0
export TEST_DATABASE_URL='mysql://bookstack-test:bookstack-test@127.0.0.1:3307/bookstack-test'
php artisan migrate --force --database=mysql_testing
php artisan db:seed --force --class=DummyContentSeeder --database=mysql_testing

git checkout demo/flawed-pr
claude "Review this branch against main with the laravel-pr-review skill"
```

To turn on the PR review in your own copy, add an `ANTHROPIC_API_KEY` repository secret.

## Want this on your codebase?

I set this up on existing Laravel codebases: rules written from *your* code, skills for your domain, review
automation in CI, and a working session with your team.

Open an issue on this repo, or reach me through my GitHub profile,
[@zeeshan1214](https://github.com/zeeshan1214).

---

*Built on [BookStack](https://github.com/BookStackApp/BookStack) by Dan Brown and contributors, used under the
MIT license. This demo isn't affiliated with or endorsed by the BookStack project. BookStack's original readme
is in [BOOKSTACK-README.md](BOOKSTACK-README.md).*
