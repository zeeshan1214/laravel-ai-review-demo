@extends('layouts.simple')

@section('body')

    <div class="container small">

        <div class="my-s">
            @include('entities.breadcrumbs', ['crumbs' => [
                $book,
                $book->getUrl('/recent-changes') => [
                    'text' => 'Recent changes',
                    'icon' => 'history',
                ]
            ]])
        </div>

        <main class="card content-wrap">
            <h1 class="list-heading">Recent changes</h1>
            <p class="text-muted">Pages updated in the last {{ $days }} days.</p>

            @if($pages->isEmpty())
                <p class="text-muted italic">No pages changed in the last {{ $days }} days.</p>
            @else
                <div class="entity-list">
                    @foreach($pages as $page)
                        <a href="{{ $page->getUrl() }}" class="entity-list-item">
                            <span class="entity-list-item-name">{{ $page->name }}</span>
                            <span class="text-muted text-small">
                                @if($page->chapter){{ $page->chapter->name }} &middot; @endif
                                Updated by {{ $page->updatedBy->name }} {{ $page->updated_at->diffForHumans() }}
                            </span>
                        </a>
                    @endforeach
                </div>
            @endif
        </main>

    </div>

@stop
