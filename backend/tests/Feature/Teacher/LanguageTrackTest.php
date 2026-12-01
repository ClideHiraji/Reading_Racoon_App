<?php

namespace Tests\Feature\Teacher;

use App\Actions\EnrollStudent;
use App\Models\Section;
use App\Models\Student;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

/**
 * The language track: the game picks it from the language the child chose and sends it with
 * each test result; the teacher only sees it.
 */
class LanguageTrackTest extends TestCase
{
    use RefreshDatabase;

    private User $teacher;

    private Section $section;

    private Student $student;

    protected function setUp(): void
    {
        parent::setUp();
        $this->teacher = User::factory()->registered()->create();
        $this->section = $this->teacher->sections()->create(['name' => 'Grade 1 - Rizal']);
        $this->student = app(EnrollStudent::class)->handle($this->section, 'Ana')['student'];
    }

    public function test_before_the_pre_test_the_track_is_not_known(): void
    {
        $this->assertNull($this->student->testTrack());
        $this->actingAs($this->teacher)->get(route('teacher.students.show', $this->student))
            ->assertOk()->assertSee('Shows here after the pre-test.');
    }

    public function test_the_page_shows_the_track_of_the_childs_tests(): void
    {
        $this->assessment('pre', 'english', now()->subDay());
        $this->assertSame('english', $this->student->testTrack());
        $this->assertTrue($this->student->trackFixed());
        $this->actingAs($this->teacher)->get(route('teacher.students.show', $this->student))
            ->assertOk()->assertDontSee('Shows here after the pre-test.')->assertSee('Fixed until the post-test');

        $this->assessment('post', 'english', now());
        $this->assertFalse($this->student->fresh()->trackFixed());
        $this->assertSame('english', $this->student->fresh()->testTrack());
    }

    public function test_an_unknown_track_or_an_old_result_without_one_shows_nothing(): void
    {
        $this->assessment('pre', 'klingon', now()->subDay());
        $this->assertNull($this->student->testTrack());
        $this->assessment('post', null, now());
        $this->assertNull($this->student->fresh()->testTrack());
    }

    public function test_the_teacher_no_longer_sets_it_and_the_game_is_not_sent_one(): void
    {
        $this->assertFalse(Route::has('teacher.sections.track'));
        $this->assertFalse(Route::has('teacher.students.track'));
        Sanctum::actingAs($this->student->user);
        $this->getJson('/api/access/student/status')->assertOk()->assertJsonMissingPath('language_track');
    }

    private function assessment(string $kind, ?string $track, mixed $at): void
    {
        $payload = ['kind' => $kind, 'correct' => 10, 'total' => 20] + ($track === null ? [] : ['track' => $track]);
        DB::table('sync_events')->insert(['uuid' => (string) Str::uuid(), 'student_id' => $this->student->id,
            'type' => 'assessment', 'payload' => json_encode($payload), 'device_time' => $at]);
    }
}
