<?php

namespace App\Http\Controllers\Teacher;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\Section;
use App\Support\SectionStats;
use App\Support\SkillCatalog;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

/**
 * The teacher's sections and the class dashboard: mastery per sub-skill, ARAL band counts
 * from the highest unlocked map level, open flags and the class list.
 */
class SectionController extends Controller
{
    public function index(Request $request): View|RedirectResponse
    {
        $sections = $request->user()->sections()->withCount('students')->orderBy('name')->get();
        if ($sections->count() === 1 && ! $request->has('all')) {
            return redirect()->route('teacher.sections.show', $sections->first());
        }

        // The same counts as each class page, so the numbers always agree.
        $summaries = $sections->mapWithKeys(function (Section $section) {
            $stats = SectionStats::for($section);

            return [$section->id => ['need' => $stats->needingHelpCount(), 'better' => count($stats->betterRows()),
                'sync' => $stats->lastSectionSync()]];
        });

        return view('teacher.home', ['sections' => $sections, 'summaries' => $summaries]);
    }

    public function store(Request $request): RedirectResponse
    {
        $data = $request->validate(['name' => ['required', 'string', 'max:100']]);
        $section = $request->user()->sections()->create($data);
        AuditLog::record($request->user(), 'section.create', $section, ['name' => $section->name]);

        return redirect()->route('teacher.sections.show', $section)->with('status', "Section \"{$section->name}\" created.");
    }

    /** PUT /teacher/sections/{section}/post-test: open or close the post-test for this class. */
    public function postTest(Request $request, Section $section): RedirectResponse
    {
        $open = $request->boolean('open');
        $section->forceFill(['post_test_open' => $open])->save();
        AuditLog::record($request->user(), $open ? 'section.post_test_opened' : 'section.post_test_closed', ['section', $section->id]);

        return back()->with('status', $open
            ? "Post-test opened for {$section->name}. It shows in the game the next time the tablets check in."
            : "Post-test closed for {$section->name}.");
    }

    public function show(Request $request, Section $section): View
    {
        $stats = SectionStats::for($section);
        AuditLog::record($request->user(), 'section.view', $section);

        return view('teacher.section', [
            'section' => $section,
            'stats' => $stats,
            'otherSections' => $request->user()->sections()->whereKeyNot($section->id)->orderBy('name')->get(),
            'skillLabels' => array_map(fn ($s) => SkillCatalog::label($s), SkillCatalog::skills()),
        ]);
    }
}
