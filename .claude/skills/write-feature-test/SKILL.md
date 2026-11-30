---
name: write-feature-test
description: How tests are written and run in this BookStack codebase — PHPUnit feature tests, the built-in entity/user/permission helpers, naming, and the permission-negative test every read path needs. Use when writing, fixing or extending any test.
---

# Writing tests in BookStack

## Where and how

- PHPUnit 12 feature tests, extending `Tests\TestCase`. Put them in the folder that matches the area:
  `tests/Entity/`, `tests/Permissions/`, `tests/Api/`, `tests/References/` …
- Method names use snake case: `public function test_viewer_cannot_see_restricted_pages()`.
- Tests run against a **real MySQL test database** that has been seeded with demo content.

```bash
export TEST_DATABASE_URL='mysql://bookstack-test:bookstack-test@127.0.0.1:3307/bookstack-test'
./vendor/bin/phpunit tests/Entity/BookTest.php
./vendor/bin/phpunit --filter test_viewer_cannot_see_restricted_pages
```

## Built-in helpers (use these, don't build data by hand)

| Helper | Gives you |
|---|---|
| `$this->asAdmin()` / `asEditor()` / `asViewer()` | Act as a seeded user with that role |
| `$this->users->editor()` / `viewer()` / `admin()` | The user model itself |
| `$this->entities->book()` / `chapter()` / `page()` / `shelf()` | An existing seeded entity |
| `$this->entities->bookHasChaptersAndPages()` | A book with real structure |
| `$this->entities->newPage([...])` / `newBook([...])` | A fresh entity |
| `$this->entities->newDraftPage()` | A draft page owned by the **current** user |
| `$this->permissions->setEntityPermissions($entity)` | Lock an entity so only admins can see it |
| `$this->permissions->setEntityPermissions($entity, ['view'], [$role])` | Allow only that role to view |
| `$this->permissions->grantUserRolePermissions($user, [...])` | Give a user role permissions |
| `$this->assertPermissionError($resp)` | The response is the permission-denied redirect |
| `$this->assertActivityExists($type, $entity)` | An activity-log row was written |

## The test every read path needs

Admins bypass most restrictions, so an admin-only test proves nothing about leaks. For any new page, list,
export or API endpoint that shows content, write at least these:

```php
public function test_lists_visible_pages()
{
    $book = $this->entities->bookHasChaptersAndPages();
    $page = $book->pages()->first();

    $this->asViewer()->get($book->getUrl('/new-route'))
        ->assertOk()
        ->assertSee($page->name);
}

public function test_hides_restricted_pages_from_viewer()
{
    $book = $this->entities->bookHasChaptersAndPages();
    $page = $book->pages()->first();
    $this->permissions->setEntityPermissions($page);

    $this->asViewer()->get($book->getUrl('/new-route'))
        ->assertOk()
        ->assertDontSee($page->name);
}

public function test_hides_other_users_drafts()
{
    $this->actingAs($this->users->editor());
    $draft = $this->entities->newDraftPage(['name' => 'Secret draft', 'html' => '<p>x</p>']);

    $this->asViewer()->get($draft->book->getUrl('/new-route'))
        ->assertDontSee('Secret draft');
}
```

For input, add one test per validation rule that matters. For example, `?days=abc` should give a validation
error, not a 500.

## Workflow

1. Write the test. Run it and **watch it fail** for the right reason.
2. Write the code. Run the test until it passes.
3. Run the other tests in the same area (the whole file or folder), not just your new one.
