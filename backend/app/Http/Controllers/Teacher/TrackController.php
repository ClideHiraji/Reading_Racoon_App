<?php

namespace App\Http\Controllers\Teacher;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\Section;
use App\Models\Student;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/**
 * The language track the game uses: set for a whole section, or for one learner.
 * The game takes a new track only before the pre-test or after the post-test, so a
 * learner's test results stay in one language; the pages say so.
 */
class TrackController extends Controller
{
    public function section(Request $request, Section $section): RedirectResponse
    {
        $data = $request->validate(['language_track' => ['required', Rule::in(array_keys(Section::TRACKS))]]);
        $section->forceFill($data)->save();
        AuditLog::record($request->user(), 'section.track', $section, $data);

        return back()->with('status', 'Language track saved: '.Section::TRACKS[$data['language_track']]
            .'. Learners who already took the pre-test keep theirs until the post-test.');
    }

    public function student(Request $request, Student $student): RedirectResponse
    {
        $data = $request->validate(['language_track' => ['nullable', Rule::in(array_keys(Section::TRACKS))]]);
        $track = $data['language_track'] ?? null;
        $student->forceFill(['language_track' => $track])->save();
        AuditLog::record($request->user(), 'student.track', ['student', $student->code], ['language_track' => $track]);

        return back()->with('status', $track === null
            ? "{$student->displayName()} follows the section's language track."
            : "{$student->displayName()} gets the ".Section::TRACKS[$track].' track.');
    }
}
