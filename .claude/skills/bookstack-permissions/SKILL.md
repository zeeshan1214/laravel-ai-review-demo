---
name: bookstack-permissions
description: How BookStack decides who can see and change shelves, books, chapters and pages, and the exact APIs to use so new code never leaks restricted content. Use before writing or changing any query, controller, view, API endpoint or export that reads or modifies entities.
---

# BookStack permissions

## The model in one minute

1. **Role permissions** are app-wide abilities attached to roles, such as `Permission::SettingsManage`,
   `Permission::UsersManage` and `Permission::BookCreateAll`. Check them with `checkPermission()` or `userCan()`.
2. **Entity permissions** are per-item overrides for `view`, `create`, `update` and `delete`. They're set per
   role on a shelf, book, chapter or page.
3. **Inheritance:** a page inherits from its chapter, which inherits from its book, unless the item sets its
   own permissions.
4. **Joint permissions:** `JointPermissionBuilder` pre-computes the result of 1–3 into the
   `joint_permissions` table. That's what queries filter on, so reads are fast and consistent.
5. **Drafts:** an unpublished page draft is visible **only** to the user who created it.
   `Page::scopeVisible()` handles this through `PermissionApplicator::restrictDraftsOnPageQuery()`.

## Reading entities: use these, and only these

```php
// Single item by slug or id: throws NotFoundException (404) if missing OR not visible
$book    = $this->queries->books->findVisibleBySlugOrFail($slug);
$page    = $this->queries->pages->findVisibleBySlugsOrFail($bookSlug, $pageSlug);
$page    = $this->queries->pages->findVisibleByIdOrFail($id);

// Lists: visibility and drafts handled, with list-sized columns selected
$pages   = $this->queries->pages->visibleForList()->where('book_id', '=', $book->id)->get();
$chapter = $this->queries->chapters->findVisibleBySlugsOrFail($bookSlug, $chapterSlug);
$pages   = $this->queries->pages->visibleForChapterList($chapter->id)->get();

// Starting from a model or relation: add the scope yourself
$chapters = $book->chapters()->scopes('visible')->get();
Page::query()->scopes('visible')->where(...);
```

`$this->queries` is an injected `BookStack\Entities\Queries\EntityQueries`. It exposes `->books`, `->pages`,
`->chapters` and `->shelves`. Controllers receive it through constructor injection:

```php
public function __construct(
    protected EntityQueries $queries,
) {
}
```

### Traps

| Looks safe | Why it leaks | Use instead |
|---|---|---|
| `$book->pages` / `$book->pages()->get()` | Relationships are **not** filtered | `$this->queries->pages->visibleForList()->where('book_id', '=', $book->id)` |
| `$book->chapters` | Same | `$book->chapters()->scopes('visible')` |
| `Page::find($id)` | No visibility, no draft check | `$this->queries->pages->findVisibleByIdOrFail($id)` |
| `Book::where('slug', $slug)->firstOrFail()` | Shows restricted books | `$this->queries->books->findVisibleBySlugOrFail($slug)` |
| A visible book, then its child list | Children can be restricted even when the book is visible | Scope the child query too |

## Changing entities: check the action

```php
$this->checkOwnablePermission(Permission::PageUpdate, $page);   // update this page
$this->checkOwnablePermission(Permission::PageCreate, $book);   // create a page inside this book or chapter
$this->checkOwnablePermission(Permission::BookDelete, $book);
$this->checkPermission(Permission::SettingsManage);             // app-wide ability
```

In Blade, show or hide controls with `userCan(\BookStack\Permissions\Permission::PageUpdate, $page)`. Hiding a
button is **not** protection: the controller must still check.

## Testing permission behaviour

Always prove the negative case with a non-admin user:

```php
$page = $this->entities->page();
$this->permissions->setEntityPermissions($page);   // no actions, no roles: only admins can view it

$this->asViewer()->get($page->book->getUrl('/your-new-route'))
    ->assertDontSee($page->name);
```

See the `write-feature-test` skill for the full test conventions.
