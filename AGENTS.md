# AGENTS.md

Rules for any AI coding agent working in this repository (Claude Code, Cursor, Codex, Copilot).
Read this file before changing code. Where a rule here conflicts with a guess, the rule wins.

## What this codebase is

- **BookStack**: a wiki/documentation platform. Laravel 13, PHP 8.3+, MySQL, Blade views and vanilla JS.
- PHP namespace root is `BookStack\`, mapped to `app/`.
- Config lives in `app/Config/`, **not** `config/`.

## Where things are

| Path | What lives there |
|---|---|
| `app/Entities/` | Shelves, books, chapters, pages. `Models/`, `Queries/` (visibility-aware reads), `Repos/` (writes), `Controllers/`, `Tools/` |
| `app/Permissions/` | `Permission` enum, `PermissionApplicator` (query scoping), `JointPermissionBuilder` |
| `app/Access/` | Login, LDAP, SAML, OIDC, MFA |
| `app/Activity/` | Activity log, comments, views, notifications |
| `app/Http/Controller.php` | Base controller: `checkPermission()`, `checkOwnablePermission()`, `validate()` |
| `app/App/helpers.php` | Global helpers: `user()`, `userCan()`, `setting()` |
| `lang/en/*.php` | Every user-facing English string |
| `resources/views/` | Blade views |
| `resources/js`, `resources/sass` | Front-end source. CSS/JS under `public/` is built output |
| `routes/web.php`, `routes/api.php` | Routes. Web routes for signed-in users sit in the `Route::middleware('auth')` group |
| `database/migrations/` | Schema history |
| `tests/` | PHPUnit feature tests, with helpers in `tests/Helpers/` |

## Commands

Tests need a MySQL test database. Point `TEST_DATABASE_URL` at it:

```bash
export TEST_DATABASE_URL='mysql://bookstack-test:bookstack-test@127.0.0.1:3307/bookstack-test'
./vendor/bin/phpunit tests/Entity/BookTest.php          # one file
./vendor/bin/phpunit --filter test_book_create          # one test
composer refresh-test-database                          # rebuild + seed the test DB
composer lint                                           # PSR-12 check (phpcs)
composer format                                         # auto-fix style (phpcbf)
composer check-static                                   # PHPStan / Larastan
```

Run the tests related to your change, not the whole suite, unless the change is cross-cutting.

## Non-negotiable rules

### 1. Every entity read must respect permissions
Content can be restricted per role, per item, and inherited from book to chapter to page. Page drafts are
visible only to their creator. **Never** read entities in user-facing code with a bare query such as
`Page::query()`, `Book::where(...)` or `Page::find($id)`.

Use the visibility-aware APIs instead:

```php
$book  = $this->queries->books->findVisibleBySlugOrFail($slug);    // single item, 404 if hidden
$pages = $this->queries->pages->visibleForList()                    // lists, drafts handled
    ->where('book_id', '=', $book->id);
Page::query()->scopes('visible');                                   // when you must start from the model
```

See `.claude/skills/bookstack-permissions/SKILL.md` for the full model.

### 2. Every action must check permission
- Role-wide actions: `$this->checkPermission(Permission::SettingsManage);`
- Actions on a specific item: `$this->checkOwnablePermission(Permission::PageUpdate, $page);`
- In Blade: `@if(userCan(\BookStack\Permissions\Permission::PageUpdate, $page))`
- Use the `Permission` enum, not string literals.

### 3. Validate all input
- In web controllers: `$this->validate($request, [...])`. This is the house style, used about 70 times.
- API controllers declare their rules in `rules()`.
- Never pass raw request input to `orderBy`, `take`, `whereRaw`, `selectRaw` or `DB::raw`. Allow-list sort
  columns and cast numbers.

### 4. No hardcoded text
User-facing strings go in `lang/en/<file>.php` and are read with `trans('file.key')`. This covers views, flash
messages, notifications and exceptions shown to users.

### 5. No N+1 queries
If a loop or a Blade `@foreach` touches a relation (`updatedBy`, `createdBy`, `book`, `chapter`, `tags` …),
eager-load it with `->with([...])`. List queries should select only the needed columns (see
`PageQueries::$listAttributes`).

### 6. Every behaviour change ships with a test
Add or extend a PHPUnit feature test under `tests/`. Anything that reads content needs a test proving a user
**without** access cannot see it. See `.claude/skills/write-feature-test/SKILL.md`.

### 7. Never
- Edit an existing migration. Add a new one instead.
- Run `migrate:fresh`, `migrate:refresh`, `migrate:reset`, `migrate:rollback` or `db:wipe` against anything
  except the `mysql_testing` connection.
- Edit built CSS/JS under `public/`. Change `resources/` instead.
- Commit `.env` or any secret.

## Code review

Every pull request is reviewed against `.claude/skills/laravel-pr-review/SKILL.md`. GitHub Actions runs this
automatically. Run the same checklist locally before opening a PR.
