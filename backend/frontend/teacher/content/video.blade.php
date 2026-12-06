@extends('layouts.app')
@section('title', $item ? 'Edit video' : 'Upload a video')

@php
    $c = config('reading_racoon.content');
    $video = $item?->video();
@endphp

@section('content')
<nav class="crumbs" aria-label="Breadcrumb">
    <ol>
        <li><a href="{{ route('teacher.content.index') }}">Library &amp; Videos</a></li>
        <li aria-current="page">{{ $item ? 'Edit video' : 'Upload a video' }}</li>
    </ol>
</nav>
<div class="page-head">
    <div>
        <h1>{{ $item ? 'Edit video' : 'Upload a video' }}</h1>
        <p class="meta measure">Tablets download the video on Wi-Fi and play it offline in Watch &amp; Listen.</p>
    </div>
</div>

<form class="wizard" data-wizard data-video-form method="POST" action="{{ $item ? route('teacher.content.update', $item) : route('teacher.content.videos.store') }}" enctype="multipart/form-data">
    @csrf
    @if ($item) @method('PUT') @endif
    {{-- Filled by the script below from the chosen file; the server reads the file itself too. --}}
    <input type="hidden" name="seconds" value="" data-video-seconds>

    @include('teacher.content.partials.steps', ['steps' => ['Video file', 'About the video', 'Sections and save']])

    @if ($errors->any())
        <div class="alert alert-warn"><p>Your typing is kept, but browsers can't keep chosen files after an error: <strong>choose the video file again</strong> before saving.</p></div>
    @endif

    <div class="panel">
        {{-- 1. The file. Choosing one fills in the title and shows its length and size. --}}
        <section class="step form-group" aria-labelledby="step-file">
            <h2 id="step-file" tabindex="-1">Video file</h2>
            <label for="file">Video file{{ $item ? ', only to replace it' : '' }}</label>
            <input id="file" type="file" name="file" accept=".ogv,video/ogg" {{ $item ? '' : 'required' }} data-video-file aria-describedby="file-hint @error('file') file-error @enderror" @error('file') aria-invalid="true" @enderror>
            <p class="hint" id="file-hint">An <strong>.ogv</strong> file (the format the game plays), at most {{ $c['max_video_mb'] }} MB. Have an MP4? Ask your school's ICT coordinator to convert it, or use a free online converter "to OGV".</p>
            <p class="small" data-video-details aria-live="polite" hidden></p>
            @include('partials.field-error', ['field' => 'file'])
            <details class="disclosure">
                <summary>For the ICT coordinator: converting MP4</summary>
                <p class="disclosure-body small">With ffmpeg: <code>ffmpeg -i in.mp4 -c:v libtheora -q:v 6 -c:a libvorbis out.ogv</code></p>
            </details>
            @if ($video)
                <p class="small muted" style="margin-top: var(--s3);">Current file: {{ $item->minutes ? $item->minutes.' min · ' : '' }}{{ number_format($video->size_bytes / 1048576, 1) }} MB · <a href="{{ route('teacher.content.file', [$item, $video]) }}" target="_blank" rel="noopener">Play it</a></p>
            @endif
        </section>

        {{-- 2. About: the title starts as the file name; the length is read from the file. --}}
        <section class="step form-group" aria-labelledby="step-about">
            <h2 id="step-about" tabindex="-1">About the video</h2>
            <div class="field">
                <label for="title">Title</label>
                <input id="title" type="text" name="title" value="{{ old('title', $item?->title) }}" maxlength="150" {{ $item ? 'required' : '' }} data-video-title
                       aria-describedby="title-hint @error('title') title-error @enderror" @error('title') aria-invalid="true" @enderror>
                <p class="hint" id="title-hint">Left empty, the file's name is used.</p>
                @include('partials.field-error', ['field' => 'title'])
            </div>
            <div class="field-row">
                <div>
                    <label for="language">Language</label>
                    <select id="language" name="language" required @error('language') aria-invalid="true" aria-describedby="language-error" @enderror>
                        @foreach ($c['languages'] as $code => $name)
                            <option value="{{ $code }}" @selected(old('language', $item?->language) === $code)>{{ $name }}</option>
                        @endforeach
                    </select>
                    @include('partials.field-error', ['field' => 'language'])
                </div>
                <div>
                    <label for="licence">Open licence</label>
                    <select id="licence" name="licence" required @error('licence') aria-invalid="true" aria-describedby="licence-error" @enderror>
                        <option value="">Choose...</option>
                        @foreach ($c['licences'] as $licence)
                            <option value="{{ $licence }}" @selected(old('licence', $item?->licence) === $licence)>{{ $licence }}</option>
                        @endforeach
                    </select>
                    @include('partials.field-error', ['field' => 'licence'])
                </div>
            </div>
        </section>

        <section class="step form-group" aria-labelledby="step-sections">
            <h2 id="step-sections" tabindex="-1">Sections and save</h2>
            <p class="hint">Which sections get it on their tablets. It is saved as a draft; publish it from Library &amp; Videos when it's ready.</p>
            @include('teacher.content.partials.sections')
        </section>

        @include('teacher.content.partials.step-nav', ['save' => $item ? 'Save video' : 'Upload video'])
    </div>
</form>
@endsection

@push('scripts')
<script nonce="{{ \Illuminate\Support\Facades\Vite::cspNonce() }}">
// Upload a video: reads the chosen file in the browser (size, length) and fills in the title
// from the file name. The length goes to the server in the hidden "seconds" field.
// Debug: a file the browser can't play (e.g. Safari and .ogv) just leaves the length out.
(function () {
    var form = document.querySelector('form[data-video-form]');
    if (!form) return;
    var input = form.querySelector('[data-video-file]');
    var details = form.querySelector('[data-video-details]');
    var title = form.querySelector('[data-video-title]');
    var seconds = form.querySelector('[data-video-seconds]');
    var autoTitle = '';

    function mb(bytes) { return (bytes / 1048576).toFixed(1) + ' MB'; }

    input.addEventListener('change', function () {
        var file = input.files[0];
        seconds.value = '';
        details.hidden = !file;
        if (!file) return;
        // Fill the title only if the teacher hasn't typed one (or it was our last guess).
        if (!title.value.trim() || title.value === autoTitle) {
            var t = file.name.replace(/\.[^.]+$/, '').replace(/[\s._-]+/g, ' ').trim();
            autoTitle = t.charAt(0).toUpperCase() + t.slice(1);
            title.value = autoTitle;
        }
        details.textContent = 'Chosen: ' + file.name + ' (' + mb(file.size) + ')';

        var probe = document.createElement('video');
        var url = URL.createObjectURL(file);
        probe.preload = 'metadata';
        probe.onloadedmetadata = function () {
            if (isFinite(probe.duration) && probe.duration > 0) {
                seconds.value = probe.duration.toFixed(2);
                var m = Math.floor(probe.duration / 60), s = Math.round(probe.duration % 60);
                details.textContent = 'Chosen: ' + file.name + ' (' + (m ? m + ' min ' : '') + s + ' s, ' + mb(file.size) + ')';
            }
            URL.revokeObjectURL(url);
        };
        probe.onerror = function () { URL.revokeObjectURL(url); };
        probe.src = url;
    });
})();
</script>
@endpush
