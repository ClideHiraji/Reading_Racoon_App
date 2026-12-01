{{-- Which sections get the item: one tick box per section the teacher owns. --}}
<fieldset>
    <legend class="sr-only">Sections</legend>
    <div class="choose-sections">
        @forelse ($sections as $section)
            <label class="check is-plain">
                <input type="checkbox" name="sections[]" value="{{ $section->id }}" @checked(in_array($section->id, array_map('intval', old('sections', $item?->sections->pluck('id')->all() ?? [])), true))> {{ $section->name }}
            </label>
        @empty
            <p class="muted small">You have no sections yet.</p>
        @endforelse
    </div>
    @include('partials.field-error', ['field' => 'sections'])
</fieldset>
