@extends('layouts.app')
@section('title', $item ? 'Edit book' : 'Add a book')

@php
    $c = config('reading_racoon.content');
    $pages = $item?->body['pages'] ?? [];
    $images = $item?->files->where('role', 'page_image')->keyBy('page_index') ?? collect();
    $words = collect($item?->body['words'] ?? [])->map(fn ($w) => $w['word'].(isset($w['picture']) ? ' = '.$w['picture'] : ''))->implode("\n");
    // A book made from a PDF: every page is one picture. A new book starts as a PDF upload.
    $full = (bool) old('full_pages', $item ? ($item->body['full_pages'] ?? false) : true);
    $way = $item && ! $full ? 'type' : 'pdf';
    // Typed books: the pages in use plus one empty one; "Add a page" shows the next.
    $used = 0;
    for ($i = 0; $i < $c['max_pages']; $i++) {
        if (filled(old("pages.$i.text", $pages[$i]['text'] ?? null)) || $images->has($i)) {
            $used = $i + 1;
        }
    }
    $shown = min($c['max_pages'], $used + 1);
    $questions = $item?->body['questions'] ?? [];
    $askQuestions = collect(old('questions', $questions))->contains(fn ($q) => filled($q['prompt'] ?? null));
@endphp

@section('content')
<nav class="crumbs" aria-label="Breadcrumb">
    <ol>
        <li><a href="{{ route('teacher.content.index') }}">Library &amp; Videos</a></li>
        <li aria-current="page">{{ $item ? 'Edit book' : 'Add a book' }}</li>
    </ol>
</nav>
<div class="page-head">
    <div>
        <h1>{{ $item ? 'Edit book' : 'Add a book' }}</h1>
        <p class="meta measure">Upload an openly licensed picture book as a PDF, or paste its link. We turn it into pages for the tablets.</p>
    </div>
</div>

<form class="wizard" data-wizard data-book-form method="POST" action="{{ $item ? route('teacher.content.update', $item) : route('teacher.content.books.store') }}" enctype="multipart/form-data"
      data-fetch-url="{{ route('teacher.content.books.fetch') }}" data-max-pages="{{ $c['max_pages'] }}" data-max-image-kb="{{ $c['max_image_kb'] }}">
    @csrf
    @if ($item) @method('PUT') @endif
    <input type="hidden" name="full_pages" value="{{ $full ? 1 : 0 }}" data-full-pages>

    @include('teacher.content.partials.steps', ['steps' => ['The book', 'About the book', 'Questions', 'Sections and save']])

    @if ($errors->any())
        <div class="alert alert-warn"><p>Your typing is kept, but browsers can't keep chosen files after an error: <strong>choose the PDF (or any page pictures) again</strong> before saving.</p></div>
    @endif

    <div class="panel">
        {{-- 1. The book: a PDF, a link to one, or typed page by page. --}}
        <section class="step" aria-labelledby="step-book" data-step-check="pages">
            <h2 id="step-book" tabindex="-1">The book</h2>
            <div class="ways" role="group" aria-label="How to add the book" data-ways hidden>
                <button type="button" class="way" data-way="pdf" aria-pressed="{{ $way === 'pdf' ? 'true' : 'false' }}"><b>Upload a PDF</b><span>The book file from StoryWeaver, Let's Read, or your own copy</span></button>
                <button type="button" class="way" data-way="link" aria-pressed="false"><b>Paste a link</b><span>A link that ends in .pdf</span></button>
                <button type="button" class="way" data-way="type" aria-pressed="{{ $way === 'type' ? 'true' : 'false' }}"><b>Type it page by page</b><span>No PDF? Type each page's words</span></button>
            </div>

            <div class="drop" data-way-panel="pdf" data-drop hidden>
                <p class="big">Drop the PDF here</p>
                <label class="btn btn-secondary" for="pdf-file" style="margin: var(--s2) 0 0; display: inline-flex;">Choose a PDF…</label>
                <input id="pdf-file" type="file" accept="application/pdf,.pdf" class="sr-only" data-pdf-file>
                <p class="hint">Up to {{ $c['max_pages'] }} pages and 30 MB. Picture books work best. On StoryWeaver or Let's Read, open the book and press Download, then choose PDF.</p>
            </div>
            <div data-way-panel="link" hidden>
                <label for="pdf-link" style="margin-top: 0;">Link to the book's PDF</label>
                <div class="row" style="flex-wrap: nowrap;">
                    <input id="pdf-link" type="url" inputmode="url" placeholder="https://…/book.pdf" data-pdf-link>
                    <button type="button" class="btn" data-pdf-fetch>Get the book</button>
                </div>
                <p class="hint">A link straight to the PDF file. A book's web page won't work: download its PDF and upload it instead.</p>
            </div>

            <div class="import-status" data-import-status hidden aria-live="polite">
                <p class="big" data-import-title>Reading the book…</p>
                <div class="progress"><span data-import-bar></span></div>
                <p class="hint" data-import-step></p>
            </div>
            <p class="import-error" data-import-error hidden role="alert"></p>
            @include('partials.field-error', ['field' => 'pages'])

            {{-- Picture pages: from the PDF just read (built by book-import.js) or saved before. --}}
            <div data-pages="picture" @if (! $full) hidden @endif>
                <div class="found" data-found @if (! ($full && $images->isNotEmpty())) hidden @endif>
                    <span data-found-text>{{ $item && $full ? count($pages).' '.Str::plural('page', count($pages)).'. Tap ✕ to drop one.' : '' }}</span>
                </div>
                <ol class="thumbs" data-thumbs>
                    @if ($item && $full)
                        @foreach ($pages as $i => $page)
                            @php($image = $images->get($i))
                            <li class="thumb" data-thumb>
                                @if ($image)
                                    <img src="{{ route('teacher.content.file', [$item, $image]) }}" alt="Page {{ $i + 1 }}" loading="lazy">
                                    <input type="hidden" name="pages[{{ $i }}][has_image]" value="1">
                                @endif
                                <input type="hidden" name="pages[{{ $i }}][text]" value="{{ $page['text'] ?? '' }}">
                                <span class="thumb-n">{{ $i === 0 ? 'Cover' : 'Page '.($i + 1) }}</span>
                                <button type="button" class="thumb-x" data-thumb-drop aria-label="Drop page {{ $i + 1 }}">✕</button>
                            </li>
                        @endforeach
                    @endif
                </ol>
            </div>

            {{-- Typed pages: words, a scene and pictures from the game's list, an optional picture. --}}
            <div data-pages="typed" @if ($full) hidden @endif>
                <p class="hint">Type each page's words. Pictures are names from the game's picture list (start typing to see them). A page picture upload is optional (PNG or JPG, up to {{ $c['max_image_kb'] / 1024 }} MB). Up to {{ $c['max_pages'] }} pages; an empty page is skipped.</p>
                @for ($i = 0; $i < $c['max_pages']; $i++)
                    @php($image = $full ? null : $images->get($i))
                    @php($scene = old("pages.$i.scene", $pages[$i]['scene'] ?? $item?->scene ?? $c['scenes'][0]))
                    <fieldset @class(['page-box', 'is-spare' => $i >= $shown]) data-page @disabled($full)>
                        <legend>Page {{ $i + 1 }}</legend>
                        <div class="page-grid">
                            <div>
                                <label for="page-text-{{ $i }}" class="sr-only">Page {{ $i + 1 }} text</label>
                                <textarea id="page-text-{{ $i }}" name="pages[{{ $i }}][text]" rows="3" maxlength="400" placeholder="What this page says (up to 400 letters)" data-preview-text @error("pages.$i.text") aria-invalid="true" aria-describedby="page-text-{{ $i }}-error" @enderror>{{ $full ? '' : old("pages.$i.text", $pages[$i]['text'] ?? '') }}</textarea>
                                @include('partials.field-error', ['field' => "pages.$i.text", 'id' => "page-text-$i"])
                                <div class="field-row">
                                    <div>
                                        <label class="small" for="scene-{{ $i }}">Scene</label>
                                        <select id="scene-{{ $i }}" name="pages[{{ $i }}][scene]" data-preview-scene>
                                            @foreach ($c['scenes'] as $sceneName)
                                                <option value="{{ $sceneName }}" @selected($scene === $sceneName)>{{ ucfirst($sceneName) }}</option>
                                            @endforeach
                                        </select>
                                    </div>
                                    <div>
                                        <label class="small" for="pictures-{{ $i }}">Pictures <span class="muted">(optional, comma-separated)</span></label>
                                        <input id="pictures-{{ $i }}" type="text" name="pages[{{ $i }}][pictures]" list="picture-names" value="{{ $full ? '' : old("pages.$i.pictures", implode(', ', $pages[$i]['pictures'] ?? [])) }}">
                                    </div>
                                </div>
                                <label class="small" for="image-{{ $i }}">Page picture <span class="muted">(optional, PNG or JPG)</span></label>
                                <input id="image-{{ $i }}" type="file" name="pages[{{ $i }}][image]" accept="image/png,image/jpeg" data-preview-image @error("pages.$i.image") aria-invalid="true" aria-describedby="image-{{ $i }}-error" @enderror>
                                @include('partials.field-error', ['field' => "pages.$i.image", 'id' => "image-$i"])
                                @if ($image)
                                    <input type="hidden" name="pages[{{ $i }}][has_image]" value="1">
                                    <div class="row small" style="margin-top: .3rem;">
                                        <a href="{{ route('teacher.content.file', [$item, $image]) }}" target="_blank" rel="noopener">Current picture</a>
                                        <label class="check is-plain" style="margin: 0;"><input type="checkbox" name="pages[{{ $i }}][remove_image]" value="1"> Remove</label>
                                    </div>
                                @endif
                            </div>
                            <div aria-hidden="true">
                                <p class="page-preview-label">On the tablet</p>
                                <div class="page-preview" data-preview @if ($image) data-image="{{ route('teacher.content.file', [$item, $image]) }}" @endif>
                                    <span class="scene">{{ ucfirst((string) $scene) }}</span>
                                    <p>{{ $full ? '' : old("pages.$i.text", $pages[$i]['text'] ?? '') }}</p>
                                </div>
                            </div>
                        </div>
                    </fieldset>
                @endfor
                <button class="btn btn-secondary add-page" type="button" data-add-page hidden>+ Add a page</button>
            </div>
        </section>

        {{-- 2. About the book: filled in from the PDF where it can be; the teacher checks it. --}}
        <section class="step form-group" aria-labelledby="step-about">
            <h2 id="step-about" tabindex="-1">About the book</h2>
            <p class="hint" data-about-hint>Who made it, so the children see it. The cover comes from the book itself.</p>
            @include('teacher.content.partials.common')
            <div class="field-row">
                <div>
                    <label for="level">Level</label>
                    <select id="level" name="level" required>
                        @foreach ($c['levels'] as $level)
                            <option value="{{ $level }}" @selected(old('level', $item?->level) === $level)>{{ ucfirst($level) }}</option>
                        @endforeach
                    </select>
                </div>
            </div>
            <label for="credit">Credit line</label>
            <input id="credit" type="text" name="credit" value="{{ old('credit', $item?->credit) }}" required maxlength="500" placeholder="Title by Author, illustrated by Illustrator, Pratham Books, CC BY 4.0" aria-describedby="credit-hint @error('credit') credit-error @enderror" @error('credit') aria-invalid="true" @enderror>
            <p class="hint" id="credit-hint">Copy it from the book's own page, with its licence (for example CC BY 4.0). It is shown to the children with the book.</p>
            @include('partials.field-error', ['field' => 'credit'])
            <label for="words">Key words, one per line <span class="muted">(optional)</span></label>
            <textarea id="words" name="words" rows="3" placeholder="word = picture" aria-describedby="words-hint">{{ old('words', $words) }}</textarea>
            <p class="hint" id="words-hint">Words the child collects after reading. For example <code>bangka = boat</code>; the picture is optional and comes from the game's picture list.</p>
            @include('partials.field-error', ['field' => 'words'])
        </section>

        {{-- 3. Questions: optional. Off = the book ends with its star. --}}
        <section class="step form-group" aria-labelledby="step-questions">
            <h2 id="step-questions" tabindex="-1">Questions after the story</h2>
            <label class="toggle">
                <input type="checkbox" data-questions-toggle @checked($askQuestions)>
                Ask questions after the last page <span class="muted">(optional)</span>
            </label>
            <div data-questions @if (! $askQuestions) hidden @endif>
                <p class="hint">Up to two picture questions the child hears after the last page. Leave them out and the book just ends with a star.</p>
                @foreach ([0, 1] as $q)
                    @include('teacher.content.partials.question', ['name' => "questions[$q]", 'label' => 'Question '.($q + 1), 'question' => $questions[$q] ?? null, 'required' => false])
                @endforeach
            </div>
        </section>

        <section class="step form-group" aria-labelledby="step-sections">
            <h2 id="step-sections" tabindex="-1">Sections and save</h2>
            <p class="hint">Which sections get it on their tablets.</p>
            @include('teacher.content.partials.sections')
        </section>

        @include('teacher.content.partials.step-nav', ['save' => $item?->published ? 'Save book' : 'Save as draft', 'busy' => 'Saving the book…',
            'publish' => ! $item?->published])
    </div>
</form>
@endsection

@push('scripts')
<script type="module" src="{{ asset('js/book-import.js') }}?v={{ @filemtime(public_path('js/book-import.js')) ?: 1 }}"></script>
@endpush
