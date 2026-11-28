<?php

namespace Tests\Feature\Teacher;

use App\Actions\EnrollStudent;
use App\Models\AuditLog;
use App\Models\Section;
use App\Models\Student;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

/**
 * The language track: the teacher sets it per section or per learner, and the game gets it
 * with the login and every access check.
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

    public function test_a_new_section_uses_the_bridge_track(): void
    {
        $this->assertSame('bridge', $this->section->fresh()->language_track);
        $this->assertSame('bridge', $this->student->fresh()->languageTrack());
    }

    public function test_the_teacher_sets_the_section_track_and_the_game_gets_it(): void
    {
        $this->actingAs($this->teacher)
            ->put(route('teacher.sections.track', $this->section), ['language_track' => 'english'])
            ->assertRedirect();
        $this->assertSame('english', $this->section->fresh()->language_track);
        $this->assertTrue(AuditLog::where('action', 'section.track')->exists());

        Sanctum::actingAs($this->student->user);
        $this->getJson('/api/access/student/status')->assertOk()->assertJsonPath('language_track', 'english');
    }

    public function test_a_learner_can_have_their_own_track_and_go_back_to_the_sections(): void
    {
        $this->actingAs($this->teacher)
            ->put(route('teacher.students.track', $this->student), ['language_track' => 'english'])
            ->assertRedirect();
        $this->assertSame('english', $this->student->fresh()->languageTrack());

        $this->put(route('teacher.students.track', $this->student), ['language_track' => ''])->assertRedirect();
        $this->assertNull($this->student->fresh()->language_track);
        $this->assertSame('bridge', $this->student->fresh()->languageTrack());
    }

    public function test_only_known_tracks_are_saved(): void
    {
        $this->actingAs($this->teacher)
            ->put(route('teacher.sections.track', $this->section), ['language_track' => 'klingon'])
            ->assertSessionHasErrors('language_track');
        $this->assertSame('bridge', $this->section->fresh()->language_track);
    }

    public function test_another_teacher_cannot_see_or_change_the_track(): void
    {
        $other = User::factory()->registered()->create();
        $this->actingAs($other)
            ->put(route('teacher.sections.track', $this->section), ['language_track' => 'english'])
            ->assertNotFound();
        $this->actingAs($other)
            ->put(route('teacher.students.track', $this->student), ['language_track' => 'english'])
            ->assertNotFound();
        $this->assertSame('bridge', $this->student->fresh()->languageTrack());
    }

    public function test_the_track_is_fixed_between_the_pre_and_post_test(): void
    {
        $this->assertFalse($this->student->trackFixed());
        $this->assessment('pre');
        $this->assertTrue($this->student->fresh()->trackFixed());
        $this->actingAs($this->teacher)->get(route('teacher.students.show', $this->student))
            ->assertOk()->assertSee('Fixed until the post-test');
        $this->assessment('post');
        $this->assertFalse($this->student->fresh()->trackFixed());
    }

    public function test_the_login_says_the_track(): void
    {
        $this->section->forceFill(['language_track' => 'english'])->save();
        $code = app(EnrollStudent::class)->handle($this->section, 'Ben')['login_code'];
        $this->postJson('/api/auth/login', ['login_code' => $code, 'device_name' => 'test'])
            ->assertOk()->assertJsonPath('student.language_track', 'english');
    }

    private function assessment(string $kind): void
    {
        DB::table('sync_events')->insert(['uuid' => (string) Str::uuid(), 'student_id' => $this->student->id,
            'type' => 'assessment', 'payload' => json_encode(['kind' => $kind, 'correct' => 10, 'total' => 20]),
            'device_time' => now()]);
    }
}
