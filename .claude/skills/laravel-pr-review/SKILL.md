---
name: laravel-pr-review
description: Review a diff, branch or pull request in this BookStack/Laravel codebase for permission leaks, missing authorization, unvalidated input, N+1 queries, hardcoded text and missing tests. Use when asked to review code, a PR or a branch, and as a self-check before opening a PR.
---

# Laravel PR review (BookStack)

The goal is a short list of real problems, each one confirmed in the code and each with a concrete way it
fails. A review that lists ten "consider…" items is worse than one that finds the single permission leak.

## 1. Get the change

| Reviewing | Command |
|---|---|
| Local branch | `git diff main...HEAD` and `git diff --stat main...HEAD` |
| GitHub PR | `gh pr view <n>` and `gh pr diff <n>` |

**Read every changed file in full, not just the diff hunks.** A missing permission check or a missing
`->with()` is invisible inside a hunk.

## 2. Check in this order

Work top to bottom. The first sections find the problems that block a merge.

### A. Permission leaks (CRITICAL)
Content in this app is restricted per role, per item, and by inheritance (book → chapter → page). Page drafts
are visible only to their creator.

Flag any user-facing read of shelves, books, chapters or pages that skips the visibility layer:
- `Page::`, `Book::`, `Chapter::` or `Bookshelf::` with `query()`, `where()`, `find()`, `all()` or `firstOrFail()`
- `DB::table('pages' | 'books' | 'chapters' | 'bookshelves')`
- **Relationships are NOT filtered.** `$book->pages`, `$book->chapters` and `$chapter->pages` return
  everything, including restricted pages and other users' drafts.

It's safe only if the query passes through one of these:
- `$this->queries->{books|pages|chapters|shelves}->findVisible*()` or `->visibleForList()` / `->visibleForContent()`
- `->scopes('visible')`
- `PermissionApplicator::restrictEntityQuery()` or `restrictEntityRelationQuery()`

**Confirm it** by tracing the query from the controller to the view. **Failure to report:** "A viewer with
no access to page X sees its name/content", or "User A sees User B's draft".

### B. Missing authorization on actions (CRITICAL)
This section covers actions that **create, change or delete** data. For a read-only endpoint, the
visibility layer *is* the authorization: report a bypass once, under A, not again here.

- A new route or controller method that creates, changes or deletes data without
  `$this->checkPermission(...)` or `$this->checkOwnablePermission(Permission::…, $entity)`.
- A new web route placed outside the `Route::middleware('auth')` group without a reason.
- Mass assignment: `fill($request->all())`, `create($request->all())` or `update($request->all())`.

### C. Unvalidated input (HIGH)
- Request input used without `$this->validate($request, [...])` (the house style) or API `rules()`.
- Raw input reaching `orderBy`, `take`, `limit`, `whereRaw`, `selectRaw`, `DB::raw` or date maths such as
  `subDays()`. Sort columns need an allow-list, and numbers need validation or a cast.
- **Failure to report:** "`?days=abc` gives a 500", "`?sort=password` orders by a column the user shouldn't
  probe".

### D. Query performance (MEDIUM)
- **N+1:** a relation (`updatedBy`, `createdBy`, `ownedBy`, `book`, `chapter`, `tags` …) used inside a
  `foreach` or Blade `@foreach` without `->with([...])` on the query. Count it: 1 query plus N per row.
- **Hidden N+1 in URLs:** `$page->getUrl()` (and chapter URLs) read `$this->book->slug` unless the query
  selected `book_slug`. `visibleForList()` selects it; a bare `Page::where(...)` doesn't, so every link in a
  loop loads its book.
- Unbounded lists: `->get()` on user content with no limit or pagination.
- Fetching everything and then filtering in PHP.

### E. Tests (HIGH)
- A behaviour change with no new or updated test under `tests/`.
- A new read path with no test proving a user **without** access cannot see restricted content.
- A test that only covers the admin user. Admins bypass most restrictions, so it proves nothing about leaks.

### F. Text and translations (LOW)
- Hardcoded English in views, controllers, flash messages or notifications. It belongs in `lang/en/*.php`,
  read with `trans()`.

### G. Migrations (HIGH)
- Editing an existing migration instead of adding a new one.
- A destructive column or table change with no data-preservation step.

### H. House style (LOW, report only if it matters)
- String permission names instead of the `Permission` enum.
- Formatting is phpcs's job (`composer lint`). Don't report spacing or brace style.

## 3. Rules for findings

- Report only what you **confirmed by reading the code**. If you're unsure, read more code. Don't hedge.
- Every finding names a concrete failure: who does what, and what goes wrong.
- One finding per root cause. A leak in the controller that also shows in the view is one finding.
- No praise, no generic advice, no style nits.
- If you find nothing, say "No issues found" and list what you checked.

## 4. Output format

For each finding:

```
**[CRITICAL] Restricted pages are listed to any viewer** — `app/Entities/Controllers/Foo.php:42`
- What: `Page::where('book_id', $book->id)->get()` skips the visibility layer.
- Fails when: a viewer opens /books/x/foo and sees pages they have no permission to view, and other users' drafts.
- Fix: `$this->queries->pages->visibleForList()->where('book_id', '=', $book->id)->get()`
```

Severity: **CRITICAL** (data leak, missing authorization, data loss) · **HIGH** (broken behaviour,
unvalidated input, missing tests) · **MEDIUM** (performance) · **LOW** (text, style that matters).

End with exactly one summary line in this form, and nothing after it except an optional "Checked and
clean" list:

```
Summary: 1 CRITICAL · 2 HIGH · 1 MEDIUM · 0 LOW. Verdict: **Block merge**
```

- **Block merge** if there is any CRITICAL or HIGH finding.
- **OK to merge after fixes**, or **OK to merge**, otherwise.

## 5. In GitHub Actions

Post each finding as an inline comment on the exact line, then one top-level summary comment with the
counts and the verdict. Don't approve or request changes. Humans decide.
