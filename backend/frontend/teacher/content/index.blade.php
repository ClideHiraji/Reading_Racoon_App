@extends('layouts.app')
@section('title', 'Library & Videos')

@php($languages = config('reading_racoon.content.languages'))

@section('content')
<div class="page-head">
    <div>
        <h1>Library &amp; Videos</h1>
        <p class="meta measure">The books and videos your learners see in the game's Library and Watch &amp; Listen.</p>
    </div>
    @if ($items->isNotEmpty())
        <div class="actions">
            <a class="btn" href="{{ route('teacher.content.books.create') }}">Add a book</a>
            <a class="btn btn-secondary" href="{{ route('teacher.content.videos.create') }}">Upload a video</a>
        </div>
    @endif
</div>

<div class="library-intro">
    <img src="{{ asset('img/racoon.svg') }}" alt="" width="64" height="64">
    <div>
        <p class="big">Only what you publish here reaches the tablets.</p>
        <p class="small">Published items show on your learners' tablets under "From your teacher" after their next sync. Only use <strong>openly licensed</strong> books and videos (for example StoryWeaver or Let's Read, under Creative Commons) and give their source.</p>
    </div>
</div>

@if ($items->isEmpty())
    <div class="panel empty-library">
        <img src="{{ asset('img/racoon.svg') }}" alt="" width="96" height="96">
        <h2>Your class library is empty</h2>
        <p class="muted">Until you add something, the game's Library and Watch &amp; Listen have nothing to show your learners.</p>
        <div class="row" style="justify-content: center; margin-top: var(--s4);">
            <a class="btn" href="{{ route('teacher.content.books.create') }}">Add a book</a>
            <a class="btn btn-secondary" href="{{ route('teacher.content.videos.create') }}">Upload a video</a>
        </div>
        <ol class="how">
            <li><strong>Add it</strong>Copy a picture book page by page, or upload a short video.</li>
            <li><strong>Choose sections</strong>Pick which of your sections get it.</li>
            <li><strong>Publish</strong>Tablets download it on Wi-Fi and play it offline.</li>
        </ol>
    </div>
@else
    <ul class="cards">
        @foreach ($items as $item)
            @php($video = $item->isBook() ? null : $item->video())
            @php($missingFile = ! $item->isBook() && $video === null)
            @php($coverImage = $item->isBook() ? $item->files->firstWhere(fn ($f) => $f->role === 'page_image' && $f->page_index === 0) : null)
            <li class="item-card">
                <div @class(['item-cover', 'is-book' => $item->isBook(), 'has-image' => $coverImage])>
                    @if ($coverImage)
                        <img src="{{ route('teacher.content.file', [$item, $coverImage]) }}" alt="" loading="lazy">
                    @endif
                    <span class="badge {{ $item->isBook() ? 'badge-amber' : 'badge-blue' }}">{{ $item->isBook() ? 'Book' : 'Video' }}</span>
                    @if ($item->published)
                        <span class="badge badge-green">Published</span>
                    @elseif ($missingFile)
                        <span class="badge badge-amber">Draft · needs its video file</span>
                    @else
                        <span class="badge">Draft</span>
                    @endif
                    @if ($item->isBook())
                        <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 6.5C10 5 7 4.5 4 5v13c3-.5 6 0 8 1.5 2-1.5 5-2 8-1.5V5c-3-.5-6 0-8 1.5zM12 6.5v13"/></svg>
                    @else
                        <svg viewBox="0 0 24 24" aria-hidden="true"><rect x="3" y="5" width="18" height="14" rx="3"/><path d="M10 9.5v5l4.5-2.5z"/></svg>
                    @endif
                </div>
                <div class="item-body">
                    <h2>{{ $item->title }}</h2>
                    <p class="muted small">
                        {{ $languages[$item->language] ?? $item->language }}
                        @if ($item->isBook())
                            · {{ ucfirst((string) $item->level) }} · {{ count($item->body['pages'] ?? []) }} {{ Str::plural('page', count($item->body['pages'] ?? [])) }}
                        @else
                            · {{ $item->minutes }} min
                            @if ($video) · {{ number_format($video->size_bytes / 1048576, 1) }} MB @endif
                        @endif
                        · {{ $item->licence }}
                    </p>
                    <div class="item-classes">
                        @if ($sections->isEmpty())
                            <span class="muted">No sections yet.</span>
                        @else
                            <span><strong>Sections:</strong> {{ $item->sections->pluck('name')->join(', ') ?: 'None chosen' }}</span>
                            <details class="disclosure" style="margin-top: .1rem;">
                                <summary class="small">Change<span class="sr-only"> sections for {{ $item->title }}</span></summary>
                                <form method="POST" action="{{ route('teacher.content.assign', $item) }}" class="disclosure-body" style="margin-top: .25rem;">
                                    @csrf
                                    @method('PUT')
                                    @foreach ($sections as $section)
                                        <label class="check is-plain" style="margin: .1rem 0;">
                                            <input type="checkbox" name="sections[]" value="{{ $section->id }}" @checked($item->sections->contains($section))> {{ $section->name }}
                                        </label>
                                    @endforeach
                                    <button class="btn btn-secondary btn-sm" type="submit">Save sections</button>
                                </form>
                            </details>
                        @endif
                    </div>
                    <div class="item-actions">
                        @if ($missingFile && ! $item->published)
                            <a class="btn btn-sm" href="{{ route('teacher.content.edit', $item) }}">Add the video file</a>
                        @else
                            <form method="POST" action="{{ route('teacher.content.publish', $item) }}"
                                  @if ($item->published) data-confirm="Hide &quot;{{ $item->title }}&quot; from the tablets? It stays here as a draft." @endif>
                                @csrf
                                <input type="hidden" name="published" value="{{ $item->published ? 0 : 1 }}">
                                <button class="btn btn-sm {{ $item->published ? 'btn-secondary' : '' }}" type="submit">{{ $item->published ? 'Unpublish' : 'Publish' }}<span class="sr-only"> {{ $item->title }}</span></button>
                            </form>
                            <a class="btn btn-secondary btn-sm" href="{{ route('teacher.content.edit', $item) }}">Edit<span class="sr-only"> {{ $item->title }}</span></a>
                        @endif
                        <form method="POST" action="{{ route('teacher.content.destroy', $item) }}" class="push" data-confirm="Delete &quot;{{ $item->title }}&quot;? Tablets remove it at their next sync.">
                            @csrf
                            @method('DELETE')
                            <button class="btn btn-danger-outline btn-sm" type="submit">Delete<span class="sr-only"> {{ $item->title }}</span></button>
                        </form>
                    </div>
                </div>
            </li>
        @endforeach
    </ul>
@endif
@endsection
