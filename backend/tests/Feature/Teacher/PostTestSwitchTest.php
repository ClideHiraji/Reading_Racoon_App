<?php

namespace Tests\Feature\Teacher;

use App\Actions\EnrollStudent;
use App\Models\Section;
use App\Models\Student;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

/**
 * The teacher opens and closes the post-test per section on the class page; the game reads it from
 * GET /api/access/student/status.
 */
class PostTestSwitchTest extends TestCase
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

    public function test_the_teacher_opens_and_closes_the_post_test_and_the_game_sees_it(): void
    {
        $this->actingAs($this->teacher)->get(route('teacher.sections.show', $this->section))->assertOk()->assertSee('Open post-test');
        $this->assertFalse($this->gameSees()['post_test_open']);

        $this->actingAs($this->teacher)->put(route('teacher.sections.post-test', $this->section), ['open' => 1])->assertSessionHasNoErrors()->assertRedirect()->assertSessionHas('status');
        $this->assertTrue($this->section->fresh()->post_test_open);
        $this->assertTrue($this->gameSees()['post_test_open']);
        $this->actingAs($this->teacher)->get(route('teacher.sections.show', $this->section))->assertSee('Close post-test');

        $this->actingAs($this->teacher)->put(route('teacher.sections.post-test', $this->section), ['open' => 0]);
        $this->assertFalse($this->gameSees()['post_test_open']);
    }

    public function test_another_teacher_cannot_open_it(): void
    {
        $other = User::factory()->registered()->create();
        $this->actingAs($other)->put(route('teacher.sections.post-test', $this->section), ['open' => 1])->assertNotFound();   // another teacher's section is hidden, as elsewhere
        $this->assertFalse($this->section->fresh()->post_test_open);
    }

    public function test_the_server_wide_switch_still_opens_it(): void
    {
        config(['reading_racoon.post_test_open' => true]);
        $this->assertTrue($this->gameSees()['post_test_open']);
    }

    /** @return array<string, mixed> */
    private function gameSees(): array
    {
        $this->app['auth']->forgetGuards();
        Sanctum::actingAs($this->student->user->fresh());   // a fresh user, as a real request has

        return $this->getJson('/api/access/student/status')->assertOk()->json();
    }
}
