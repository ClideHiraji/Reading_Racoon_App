{{-- Back / Next under a step-by-step form; the save buttons show on the last step (or always, without the script).
$publish: also offer "Save and publish" (sends publish=1). --}}
{{-- Shown by portal.js while a chosen file uploads, or why the upload stopped. --}}
<div class="upload-progress" data-upload-progress hidden>
    <progress max="100" value="0" aria-label="Upload progress"></progress>
    <p class="small" data-upload-text aria-live="polite"></p>
</div>
<div class="step-nav">
    <button class="btn btn-secondary" type="button" data-step-back>Back</button>
    <a class="btn btn-quiet" href="{{ route('teacher.content.index') }}">Cancel</a>
    <button class="btn push" type="button" data-step-next>Next</button>
    @if ($publish ?? false)
        <button class="btn btn-secondary push" type="submit" name="publish" value="0" data-step-save @isset($busy) data-busy-label="{{ $busy }}" @endisset>{{ $save }}</button>
        <button class="btn" type="submit" name="publish" value="1" data-step-save @isset($busy) data-busy-label="{{ $busy }}" @endisset>Save and publish</button>
    @else
        <button class="btn push" type="submit" data-step-save @isset($busy) data-busy-label="{{ $busy }}" @endisset>{{ $save }}</button>
    @endif
</div>
