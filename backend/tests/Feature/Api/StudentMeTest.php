<?php

namespace Tests\Feature\Api;

use App\Actions\EnrollStudent;
use App\Models\Section;
use App\Models\Student;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

/**
 * GET /api/student/me: the server's official state, shaped for the client's
 * StudentModel.from_dict() (FR-03, FR-07, D-008, D-011).
 */
class StudentMeTest extends TestCase
{
    use RefreshDatabase;

    private Student $student;

    protected function setUp(): void
    {
        parent::setUp();

        $section = Section::factory()->create(['name' => 'Grade 1 - Sampaguita']);
        $this->student = app(EnrollStudent::class)->handle($section, 'Ana')['student'];
    }

    public function test_a_new_student_gets_their_starting_state(): void
    {
        Sanctum::actingAs($this->student->user);

        $response = $this->getJson('/api/student/me')->assertOk()
            ->assertJsonPath('student.code', $this->student->code)
            ->assertJsonPath('student.name', 'Ana')
            ->assertJsonPath('student.section.name', 'Grade 1 - Sampaguita')
            ->assertJsonPath('model.highest_unlocked', 1)
            ->assertJsonPath('model.states.phonics:1', ['p' => 0.25, 'attempts' => 0, 'mastered' => false, 'review' => false])
            ->assertJsonPath('aral_band', 'ARAL Basic')
            ->assertJsonPath('wallet', ['xp' => 0, 'coins' => 0])
            ->assertJsonPath('items', [['item_id' => 'scarf_teal', 'slot' => 'neck', 'equipped' => true]])
            ->assertJsonPath('equipped', ['neck' => 'scarf_teal'])
            ->assertJsonStructure(['server_time', 'bkt_version', 'path' => ['worlds'], 'equipped']);

        $this->assertCount(14, $response->json('model.states'));
        // Objects, not [] arrays, so Godot's JSON gives Dictionaries.
        $this->assertStringContainsString('"worlds":{}', $response->getContent());
    }

    public function test_it_returns_the_replayed_state_after_a_sync(): void
    {
        Sanctum::actingAs($this->student->user);
        $events = [];
        foreach ([['phonological_awareness', 1], ['phonics', 1]] as [$skill, $level]) {
            for ($i = 0; $i < 5; $i++) {
                $events[] = ['id' => (string) Str::uuid(), 'type' => 'response', 'device_time' => '2026-10-20T01:00:00Z',
                    'payload' => ['skill' => $skill, 'level' => $level, 'correct' => true, 'num_choices' => 3]];
            }
        }
        $events[] = ['id' => (string) Str::uuid(), 'type' => 'chest', 'payload' => ['level' => 1], 'device_time' => '2026-10-20T01:00:01Z'];
        // 15 (chest) + 15 (3 stars) + 20 (Level Up bonus) = 50 coins, then a 20-coin pin.
        $events[] = ['id' => (string) Str::uuid(), 'type' => 'lesson_end', 'payload' => ['level' => 1, 'node' => 0, 'correct' => 8, 'total' => 8], 'device_time' => '2026-10-20T01:00:01Z'];
        $events[] = ['id' => (string) Str::uuid(), 'type' => 'purchase', 'payload' => ['item' => 'pin_star', 'price' => 20, 'coins_left' => 0], 'device_time' => '2026-10-20T01:00:02Z'];
        $events[] = ['id' => (string) Str::uuid(), 'type' => 'outfit', 'payload' => ['equipped' => ['badge' => 'pin_star']], 'device_time' => '2026-10-20T01:00:03Z'];
        $this->postJson('/api/sync', ['events' => $events])->assertOk();

        $this->getJson('/api/student/me')->assertOk()
            ->assertJsonPath('model.highest_unlocked', 2)
            ->assertJsonPath('model.states.phonics:1.mastered', true)
            ->assertJsonPath('model.states.phonics:1.attempts', 5)
            ->assertJsonPath('aral_band', 'ARAL Basic / Plus')
            ->assertJsonPath('wallet.coins', 30)
            ->assertJsonPath('items', [
                ['item_id' => 'scarf_teal', 'slot' => 'neck', 'equipped' => false],
                ['item_id' => 'pin_star', 'slot' => 'badge', 'equipped' => true],
            ])
            ->assertJsonPath('equipped', ['badge' => 'pin_star'])
            ->assertJsonPath('path.worlds.1.chest', true);
    }

    public function test_a_save_file_uploaded_on_one_laptop_comes_back_on_another(): void
    {
        Sanctum::actingAs($this->student->user);
        $this->getJson('/api/student/me')->assertJsonPath('profile', null)->assertJsonPath('profile_saved_at', null);

        $profile = ['version' => 1, 'wallet' => ['xp' => 40, 'coins' => 15], 'buddy' => ['who' => '', 'lang' => 'bis'],
            'assessments' => ['pre' => ['correct' => 12, 'total' => 20]], 'collection' => ['stickers' => ['fish' => '2026-12-01'], 'days' => []]];
        $saved = $this->putJson('/api/student/profile', ['profile' => $profile])->assertOk()->json('saved_at');

        // Another laptop: a fresh sign-in, not the user object cached by the first request.
        Sanctum::actingAs($this->student->user->fresh());
        $me = $this->getJson('/api/student/me')->assertOk();
        $this->assertSame($saved, $me->json('profile_saved_at'));
        // As sent (jsonb keeps its own key order): empty strings and empty lists aren't rewritten.
        $this->assertEquals($profile, $me->json('profile'));
        $this->assertStringContainsString('"who":""', $me->getContent());

        $later = $this->putJson('/api/student/profile', ['profile' => ['version' => 1]])->assertOk()->json('saved_at');
        $this->assertGreaterThan($saved, $later, 'a newer copy sorts after an older one as text');
    }

    /** Laptop A was left signed in with an old save while the child played on laptop B. */
    public function test_an_old_laptop_cannot_overwrite_a_newer_save(): void
    {
        Sanctum::actingAs($this->student->user);
        $monday = $this->putJson('/api/student/profile', ['profile' => ['day' => 'monday'], 'based_on' => ''])->assertOk()->json('saved_at');
        $tuesday = $this->putJson('/api/student/profile', ['profile' => ['day' => 'tuesday'], 'based_on' => $monday])->assertOk()->json('saved_at');

        // Laptop A still started from Monday's copy: refused, and it gets Tuesday's copy back.
        $this->putJson('/api/student/profile', ['profile' => ['day' => 'monday again'], 'based_on' => $monday])
            ->assertStatus(409)
            ->assertJsonPath('profile', ['day' => 'tuesday'])
            ->assertJsonPath('saved_at', $tuesday);
        // A laptop that never had a copy can't overwrite one either.
        $this->putJson('/api/student/profile', ['profile' => ['day' => 'fresh'], 'based_on' => ''])->assertStatus(409);
        $this->assertSame(['day' => 'tuesday'], json_decode($this->student->fresh()->profile, true));

        // Built on the newest copy: accepted.
        $this->putJson('/api/student/profile', ['profile' => ['day' => 'wednesday'], 'based_on' => $tuesday])->assertOk();
        // Older game builds send no based_on and still overwrite, as before.
        $this->putJson('/api/student/profile', ['profile' => ['day' => 'old build']])->assertOk();
        $this->assertSame(['day' => 'old build'], json_decode($this->student->fresh()->profile, true));

        $this->putJson('/api/student/profile', ['profile' => ['day' => 'x'], 'based_on' => 'not a time'])->assertStatus(422);
    }

    public function test_a_bad_save_file_is_refused(): void
    {
        Sanctum::actingAs($this->student->user);

        $this->putJson('/api/student/profile', ['profile' => [1, 2, 3]])->assertStatus(422);
        $this->putJson('/api/student/profile', ['profile' => 'text'])->assertStatus(422);
        $this->putJson('/api/student/profile', ['profile' => ['note' => "a\u{0}b"]])->assertStatus(422);
        $this->putJson('/api/student/profile', ['profile' => ['big' => str_repeat('x', 300_000)]])->assertStatus(422);
        $this->assertNull($this->student->fresh()->profile);
    }

    public function test_only_students_can_read_it(): void
    {
        $this->getJson('/api/student/me')->assertUnauthorized();
        $this->putJson('/api/student/profile', ['profile' => ['version' => 1]])->assertUnauthorized();

        Sanctum::actingAs(User::factory()->create());
        $this->getJson('/api/student/me')->assertForbidden();
        $this->putJson('/api/student/profile', ['profile' => ['version' => 1]])->assertForbidden();
    }
}
