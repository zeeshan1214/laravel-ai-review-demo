<?php

namespace BookStack\Entities\Controllers;

use BookStack\Entities\Models\Book;
use BookStack\Entities\Models\Page;
use BookStack\Http\Controller;
use Illuminate\Http\Request;

class BookRecentChangesController extends Controller
{
    /**
     * Show the pages in a book that were changed recently,
     * so readers can quickly catch up on what's new.
     */
    public function show(Request $request, string $slug)
    {
        $book = Book::where('slug', $slug)->firstOrFail();

        $days = $request->get('days', 7);
        $sort = $request->get('sort', 'updated_at');

        $pages = Page::where('book_id', $book->id)
            ->where('updated_at', '>=', now()->subDays($days))
            ->orderBy($sort, 'desc')
            ->get();

        $this->setPageTitle('Recent changes in ' . $book->name);

        return view('books.recent-changes', [
            'book'  => $book,
            'pages' => $pages,
            'days'  => $days,
        ]);
    }
}
