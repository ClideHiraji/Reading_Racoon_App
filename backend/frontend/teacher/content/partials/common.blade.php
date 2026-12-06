{{-- Fields shared by the book and video forms: title and language. The section tick boxes are in sections.blade.php. --}}
@php($c = config('reading_racoon.content'))
@php($invalid = fn (string $name) => $errors->has($name) ? 'aria-invalid=true aria-describedby='.$name.'-error' : '')
<div class="field">
    <label for="title">Title</label>
    <input id="title" type="text" name="title" value="{{ old('title', $item?->title) }}" required maxlength="150" {!! $invalid('title') !!}>
    @include('partials.field-error', ['field' => 'title'])
</div>
<div class="field">
    <label for="language">Language</label>
    <select id="language" name="language" required {!! $invalid('language') !!}>
        @foreach ($c['languages'] as $code => $name)
            <option value="{{ $code }}" @selected(old('language', $item?->language) === $code)>{{ $name }}</option>
        @endforeach
    </select>
    @include('partials.field-error', ['field' => 'language'])
</div>
<datalist id="picture-names">
    @foreach ($c['pictures'] as $picture)
        <option value="{{ $picture }}">
    @endforeach
</datalist>
