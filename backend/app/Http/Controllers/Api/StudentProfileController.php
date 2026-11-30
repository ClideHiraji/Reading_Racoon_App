<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/**
 * PUT /api/student/profile: the game's whole save file for this child, kept as a copy.
 * Another laptop downloads it from GET /api/student/me at sign-in.
 * It's only a copy: the teacher pages and exports still come from the synced events.
 *
 * `based_on` is the saved_at of the copy the laptop last uploaded or downloaded ("" for none).
 * If the server's copy is newer (another laptop saved since), nothing is written and the reply
 * is 409 with that newer copy, so an old laptop can't wipe out newer progress.
 * Without `based_on` (older game builds) the upload always wins, as before.
 * To check by hand: SELECT profile_saved_at, length(profile::text) FROM students WHERE code = '...';
 */
class StudentProfileController extends Controller
{
    public function __invoke(Request $request): JsonResponse
    {
        $student = $request->user()->student;
        abort_if($student === null, 403);

        $profile = $request->input('profile');
        abort_unless(is_array($profile) && ($profile === [] || ! array_is_list($profile)), 422, 'The profile must be a JSON object.');
        $json = json_encode($profile === [] ? new \stdClass : $profile, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_PRESERVE_ZERO_FRACTION);
        $max = config('reading_racoon.sync.max_profile_bytes');
        // PostgreSQL jsonb refuses \u0000.
        abort_unless($json !== false && strlen($json) <= $max && ! str_contains($json, '\u0000'), 422, "The profile must be valid JSON of at most {$max} bytes.");
        $request->validate(['based_on' => ['nullable', 'string', 'date']]);

        // The database clock, so two laptops' copies are ordered the same way.
        $savedAt = DB::selectOne('select clock_timestamp() as now')->now;
        $row = DB::table('students')->where('id', $student->id);
        if ($request->has('based_on')) {
            // Check and write in one statement, so two laptops uploading at once can't both win.
            $basedOn = $request->input('based_on');
            $row->where(fn ($q) => $q->whereNull('profile_saved_at')
                ->when(filled($basedOn), fn ($q) => $q->orWhere('profile_saved_at', '<=', $basedOn)));
        }

        if ($row->update(['profile' => $json, 'profile_saved_at' => $savedAt]) === 0) {
            $current = DB::table('students')->where('id', $student->id)->first(['profile', 'profile_saved_at']);

            return response()->json([
                'message' => 'Another laptop saved a newer copy.',
                'profile' => json_decode((string) $current->profile),
                'saved_at' => self::time($current->profile_saved_at),
            ], 409);
        }

        return response()->json(['saved_at' => self::time($savedAt)]);
    }

    /** UTC with microseconds, so two copies a moment apart still compare correctly as text. */
    public static function time(mixed $value): ?string
    {
        return $value === null ? null : CarbonImmutable::parse($value)->utc()->format('Y-m-d\TH:i:s.u\Z');
    }
}
