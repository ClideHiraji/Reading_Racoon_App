{{-- The step buttons above a step-by-step form. portal.js shows them and one step at a time;
without the script every step shows, one under the other. $steps = labels in order. --}}
<ol class="steps" style="--n: {{ count($steps) }}" data-steps hidden>
    @foreach ($steps as $i => $step)
        <li><button type="button" data-step-go="{{ $i }}">{{ $step }}</button></li>
    @endforeach
</ol>
