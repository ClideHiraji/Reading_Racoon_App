<?php

namespace Tests\Feature\Teacher;

use App\Actions\EnrollStudent;
use App\Models\AuditLog;
use App\Models\ContentFile;
use App\Models\ContentItem;
use App\Models\Section;
use App\Models\Student;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

/**
 * Library & Videos (D-019, game D-017): teachers add openly licensed books and
 * Ogg videos, and the tablets of the assigned sections download them from
 * GET /api/content/manifest and /api/content/files/{id}.
 */
class ContentLibraryTest extends TestCase
{
    use RefreshDatabase;

    /** A real 1x1 PNG (the test PHP has no GD to draw one). */
    private const PNG = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';

    private User $teacher;

    private Section $section;

    private Student $student;

    protected function setUp(): void
    {
        parent::setUp();
        Storage::fake('local');

        $this->teacher = User::factory()->registered()->create();
        $this->section = $this->teacher->sections()->create(['name' => 'Grade 1 - Sampaguita']);
        $this->student = app(EnrollStudent::class)->handle($this->section, 'Ana')['student'];
    }

    private function bookPayload(array $overrides = []): array
    {
        return array_replace_recursive([
            'title' => 'Ang Bangka ni Lolo', 'language' => 'fil', 'level' => 'easy',
            'credit' => 'Ang Bangka ni Lolo by A. Writer, Pratham Books, CC BY 4.0',
            'words' => "bangka = boat\nisda = fish",
            'sections' => [$this->section->id],
            'pages' => [
                ['text' => 'May bangka si Lolo.', 'scene' => 'river', 'pictures' => 'boat, raccoon'],
                ['text' => '', 'scene' => 'river', 'pictures' => ''],
                ['text' => 'Nakakita siya ng isda.', 'scene' => 'bay', 'pictures' => 'fish'],
            ],
            'questions' => [
                ['prompt' => 'Ano ang mayroon si Lolo?', 'answer' => 0,
                    'choices' => [['label' => 'bangka', 'picture' => 'boat'], ['label' => 'bus', 'picture' => 'bus'], ['label' => '']]],
                ['prompt' => 'Ano ang nakita niya?', 'answer' => 1,
                    'choices' => [['label' => 'pusa', 'picture' => 'cat'], ['label' => 'isda', 'picture' => 'fish']]],
            ],
        ], $overrides);
    }

    private function videoPayload(array $overrides = []): array
    {
        return array_replace_recursive([
            'title' => 'Mga Hayop sa Bukid', 'language' => 'fil', 'licence' => 'CC BY 4.0', 'seconds' => 185,
            'sections' => [$this->section->id],
            'file' => UploadedFile::fake()->createWithContent('hayop.ogv', 'OggS'.str_repeat("\x01\x02", 2000)),
            'check' => ['prompt' => 'Alin ang aso?', 'answer' => 0, 'choices' => [['label' => 'aso', 'picture' => 'dog'], ['label' => 'pusa', 'picture' => 'cat']]],
        ], $overrides);
    }

    private function manifest()
    {
        Sanctum::actingAs($this->student->user);

        return $this->getJson('/api/content/manifest')->assertOk();
    }

    public function test_a_book_needs_a_credit_line_and_known_pictures(): void
    {
        $this->actingAs($this->teacher);

        $this->post(route('teacher.content.books.store'), $this->bookPayload(['credit' => '']))
            ->assertSessionHasErrors('credit');
        $this->post(route('teacher.content.books.store'), $this->bookPayload(['pages' => [0 => ['pictures' => 'boat, unicorn']]]))
            ->assertSessionHasErrors('pages.0.pictures');
        $this->post(route('teacher.content.books.store'), $this->bookPayload(['questions' => [0 => ['answer' => 2]]]))
            ->assertSessionHasErrors('questions.0.answer');
        $this->post(route('teacher.content.books.store'), $this->bookPayload(['words' => 'bangka = spaceship']))
            ->assertSessionHasErrors('words');

        $this->assertDatabaseCount('content_items', 0);
    }

    public function test_a_book_with_no_section_cannot_be_published(): void
    {
        $this->actingAs($this->teacher);
        $payload = $this->bookPayload();
        unset($payload['sections']);
        $this->post(route('teacher.content.books.store'), $payload)->assertRedirect(route('teacher.content.index'));
        $item = ContentItem::sole();

        $this->post(route('teacher.content.publish', $item), ['published' => 1])->assertSessionHasErrors('published');
        $this->assertFalse($item->fresh()->published);
    }

    public function test_a_published_book_reaches_its_sections_tablets_in_the_games_shape(): void
    {
        $this->actingAs($this->teacher);
        $payload = $this->bookPayload();
        $payload['pages'][2]['image'] = UploadedFile::fake()->createWithContent('page.png', base64_decode(self::PNG));

        $this->post(route('teacher.content.books.store'), $payload)->assertRedirect(route('teacher.content.index'));
        $item = ContentItem::sole();
        $this->assertMatchesRegularExpression('/^tb-[a-z0-9]{8}$/', $item->id);
        $this->assertSame('CC BY 4.0', $item->licence, 'the licence is read from the credit line');
        $this->assertSame([$this->section->id], $item->sections()->pluck('sections.id')->all());

        // A draft never reaches the tablets.
        $this->assertSame([], $this->manifest()->json('books'));

        $this->actingAs($this->teacher)->post(route('teacher.content.publish', $item), ['published' => 1])->assertRedirect();
        $response = $this->manifest()->assertJsonStructure(['version', 'books', 'watch', 'server_time']);
        $book = $response->json('books.0');

        $this->assertSame(['id', 'title', 'language', 'level', 'cover', 'credit', 'licence', 'source_url', 'words', 'pages', 'full_pages', 'questions'], array_keys($book));
        $this->assertSame(['fil', 'easy', 'river', 'CC BY 4.0'], [$book['language'], $book['level'], $book['cover'], $book['licence']]);
        $this->assertSame([['word' => 'bangka', 'picture' => 'boat'], ['word' => 'isda', 'picture' => 'fish']], $book['words']);
        $this->assertCount(2, $book['pages'], 'the empty page slot is dropped');
        $this->assertSame(['text' => 'May bangka si Lolo.', 'scene' => 'river', 'pictures' => ['boat', 'raccoon']], $book['pages'][0]);
        $image = ContentFile::sole();
        $this->assertSame(1, $image->page_index, 'the picture moved with its page');
        $this->assertSame('/api/content/files/'.$image->id, $book['pages'][1]['image_url']);
        $this->assertSame('user://content/'.$image->id.'.png', $book['pages'][1]['image']);
        $this->assertSame(
            ['prompt' => 'Ano ang mayroon si Lolo?', 'choices' => [['id' => 'bangka', 'label' => 'bangka', 'picture' => 'boat'], ['id' => 'bus', 'label' => 'bus', 'picture' => 'bus']], 'answer' => 'bangka'],
            $book['questions'][0]);
        $this->assertSame('isda', $book['questions'][1]['answer']);
        $this->assertSame(['content.create', 'content.publish'], AuditLog::orderBy('id')->pluck('action')->intersect(['content.create', 'content.publish'])->values()->all());
    }

    public function test_the_manifest_version_changes_with_the_set_and_supports_if_none_match(): void
    {
        $this->actingAs($this->teacher)->post(route('teacher.content.books.store'), $this->bookPayload());
        $item = ContentItem::sole();
        $item->forceFill(['published' => true])->save();

        $version = $this->manifest()->json('version');
        $this->getJson('/api/content/manifest', ['If-None-Match' => '"'.$version.'"'])->assertStatus(304);

        $this->actingAs($this->teacher)->put(route('teacher.content.assign', $item), ['sections' => []])->assertRedirect();
        $empty = $this->manifest();
        $this->assertNotSame($version, $empty->json('version'));
        $this->assertSame([], $empty->json('books'));
    }

    public function test_a_video_must_be_ogg_and_downloads_with_its_sha256(): void
    {
        $this->actingAs($this->teacher);
        $this->post(route('teacher.content.videos.store'), $this->videoPayload(['licence' => '']))
            ->assertSessionHasErrors('licence');
        $this->post(route('teacher.content.videos.store'), $this->videoPayload(['file' => UploadedFile::fake()->createWithContent('clip.mp4', 'ftypisom')]))
            ->assertSessionHasErrors('file');
        $this->post(route('teacher.content.videos.store'), $this->videoPayload(['file' => UploadedFile::fake()->createWithContent('clip.ogv', 'RIFF....')]))
            ->assertSessionHasErrors('file');
        config(['reading_racoon.content.max_video_mb' => 1]);
        $this->post(route('teacher.content.videos.store'), $this->videoPayload(['file' => UploadedFile::fake()->createWithContent('big.ogv', 'OggS'.str_repeat('x', 1100 * 1024))]))
            ->assertSessionHasErrors('file');
        config(['reading_racoon.content.max_video_mb' => 50]);

        $upload = $this->videoPayload();
        $expectedSha = hash_file('sha256', $upload['file']->getRealPath());
        $this->post(route('teacher.content.videos.store'), $upload)->assertRedirect(route('teacher.content.index'));
        $item = ContentItem::sole();
        $this->assertMatchesRegularExpression('/^tv-[a-z0-9]{8}$/', $item->id);
        $file = ContentFile::sole();
        Storage::disk('local')->assertExists($file->path);
        $this->assertSame('content/'.$file->id.'.ogv', $file->path, 'random name, no learner or teacher data');

        $this->post(route('teacher.content.publish', $item), ['published' => 1]);
        $video = $this->manifest()->json('watch.0');
        // No scene, credit or source on the form now: the default scene, and empty fields are left out.
        // The fake file isn't a real Ogg stream, so the length comes from the browser's 185 s.
        $this->assertSame([
            'id' => $item->id, 'kind' => 'video', 'title' => 'Mga Hayop sa Bukid', 'language' => 'fil', 'scene' => 'home',
            'minutes' => 3, 'licence' => 'CC BY 4.0', 'file' => 'user://content/'.$item->id.'.ogv',
            'file_url' => '/api/content/files/'.$file->id, 'size_bytes' => 4004, 'sha256' => $expectedSha,
            'check' => ['prompt' => 'Alin ang aso?', 'choices' => [['id' => 'aso', 'label' => 'aso', 'picture' => 'dog'], ['id' => 'pusa', 'label' => 'pusa', 'picture' => 'cat']], 'answer' => 'aso'],
        ], $video);

        $download = $this->get($video['file_url'])->assertOk();
        $this->assertSame($expectedSha, $download->headers->get('X-Content-SHA256'));
        $this->assertSame('video/ogg', $download->headers->get('Content-Type'));
        $this->assertSame($expectedSha, hash_file('sha256', $download->baseResponse->getFile()->getPathname()));
    }

    public function test_files_need_a_student_token_from_an_assigned_section(): void
    {
        $this->actingAs($this->teacher)->post(route('teacher.content.videos.store'), $this->videoPayload());
        $item = ContentItem::sole();
        $file = ContentFile::sole();
        $url = '/api/content/files/'.$file->id;

        // Not published yet.
        Sanctum::actingAs($this->student->user);
        $this->getJson($url)->assertNotFound();

        $item->forceFill(['published' => true])->save();
        $this->getJson($url)->assertOk();
        $this->getJson('/api/content/files/not-a-uuid')->assertNotFound();
        $this->getJson('/api/content/files/'.Str::uuid())->assertNotFound();

        $other = app(EnrollStudent::class)->handle(Section::factory()->create(), 'Ben')['student'];
        Sanctum::actingAs($other->user);
        $this->getJson($url)->assertNotFound();
        $this->assertSame([], $this->getJson('/api/content/manifest')->json('watch'));

        Sanctum::actingAs($this->teacher);
        $this->getJson($url)->assertForbidden();

        $this->app['auth']->forgetGuards();
        $this->getJson($url)->assertUnauthorized();
    }

    public function test_teachers_only_manage_their_own_items_and_sections(): void
    {
        $this->actingAs($this->teacher)->post(route('teacher.content.books.store'), $this->bookPayload());
        $item = ContentItem::sole();
        $other = User::factory()->registered()->create();
        $otherSection = $other->sections()->create(['name' => 'Grade 1 - Rosal']);

        $this->put(route('teacher.content.assign', $item), ['sections' => [$otherSection->id]])->assertSessionHasErrors('sections.0');

        $this->actingAs($other);
        $this->get(route('teacher.content.edit', $item))->assertNotFound();
        $this->post(route('teacher.content.publish', $item), ['published' => 1])->assertNotFound();
        $this->delete(route('teacher.content.destroy', $item))->assertNotFound();
        $this->get(route('teacher.content.index'))->assertOk()->assertDontSee('Ang Bangka ni Lolo');
        $this->assertFalse($item->fresh()->published);
    }

    public function test_editing_a_book_moves_its_pictures_and_deleting_removes_the_files(): void
    {
        $this->actingAs($this->teacher);
        $payload = $this->bookPayload();
        $payload['pages'][2]['image'] = UploadedFile::fake()->createWithContent('page.png', base64_decode(self::PNG));
        $this->post(route('teacher.content.books.store'), $payload);
        $item = ContentItem::sole();
        $this->get(route('teacher.content.edit', $item))->assertOk()->assertSee('Current picture')->assertSee('May bangka si Lolo.');

        // The edit form shows the two pages in slots 0 and 1; the first page is now emptied.
        $edit = $this->bookPayload(['pages' => [
            ['text' => '', 'scene' => 'river', 'pictures' => ''],
            ['text' => 'Nakakita siya ng isda.', 'scene' => 'bay', 'pictures' => 'fish'],
            ['text' => '', 'scene' => 'river', 'pictures' => ''],
        ]]);
        $this->put(route('teacher.content.update', $item), $edit)->assertRedirect(route('teacher.content.index'));
        $file = ContentFile::sole();
        $this->assertSame(0, $file->page_index);
        $this->assertSame(['Nakakita siya ng isda.'], array_column($item->fresh()->body['pages'], 'text'));

        $this->delete(route('teacher.content.destroy', $item))->assertRedirect(route('teacher.content.index'));
        Storage::disk('local')->assertMissing($file->path);
        $this->assertDatabaseCount('content_items', 0);
        $this->assertDatabaseCount('content_files', 0);
    }

    public function test_a_book_from_a_pdf_has_picture_pages_and_needs_no_questions(): void
    {
        $this->actingAs($this->teacher);
        $png = 'data:image/png;base64,'.self::PNG;
        $payload = $this->bookPayload(['full_pages' => 1, 'publish' => 1]);
        // What the Add a book page sends after reading a PDF: a picture (and its words) per page.
        $payload['pages'] = [['image_data' => $png, 'text' => 'Ang Bangka ni Lolo'], ['image_data' => $png, 'text' => '']];
        unset($payload['questions']);

        $this->post(route('teacher.content.books.store'), $payload)->assertRedirect(route('teacher.content.index'))
            ->assertSessionHas('status', fn ($s) => str_contains($s, 'saved and published'));
        $item = ContentItem::sole();
        $this->assertTrue($item->published, 'Save and publish publishes at once');
        $this->assertSame([0, 1], ContentFile::orderBy('page_index')->pluck('page_index')->all());
        $this->assertSame('image/png', ContentFile::first()->mime);

        $book = $this->manifest()->json('books.0');
        $this->assertTrue($book['full_pages']);
        $this->assertSame([], $book['questions']);
        $this->assertCount(2, $book['pages']);
        $this->assertStringStartsWith('/api/content/files/', $book['pages'][1]['image_url'], 'a page with only a picture is kept');

        $this->actingAs($this->teacher)->get(route('teacher.content.edit', $item))->assertOk()->assertSee('data-thumb', false)->assertSee('name="pages[1][has_image]"', false);

        // Editing keeps the saved pictures, and dropping a page removes its file.
        $this->actingAs($this->teacher)->put(route('teacher.content.update', $item), [...$payload,
            'pages' => [['has_image' => 1, 'text' => 'Ang Bangka ni Lolo']]])->assertRedirect(route('teacher.content.index'));
        $this->assertSame(1, ContentFile::count());
        $this->assertCount(1, $item->fresh()->body['pages']);
    }

    public function test_a_page_picture_must_be_a_real_image_and_a_started_question_must_be_finished(): void
    {
        $this->actingAs($this->teacher);
        $payload = $this->bookPayload(['full_pages' => 1]);
        $payload['pages'] = [['image_data' => 'data:image/png;base64,'.base64_encode('<?php echo 1;'), 'text' => '']];
        $this->post(route('teacher.content.books.store'), $payload)->assertSessionHasErrors('pages.0.image');

        $empty = $this->bookPayload();   // (bookPayload merges, so replace the pages after)
        $empty['pages'] = [['text' => ''], ['text' => '']];
        $this->post(route('teacher.content.books.store'), $empty)->assertSessionHasErrors('pages');
        $this->post(route('teacher.content.books.store'), $this->bookPayload(['questions' => [1 => ['prompt' => 'Ano?', 'choices' => [['label' => 'isda'], ['label' => ''], ['label' => '']]]]]))
            ->assertSessionHasErrors('questions.1.choices');
        $this->assertDatabaseCount('content_items', 0);
    }

    public function test_a_pdf_link_is_fetched_only_from_public_addresses(): void
    {
        $this->actingAs($this->teacher);
        Http::fake([
            'https://93.184.216.34/book.pdf' => Http::response('%PDF-1.4 a small book', 200, ['Content-Type' => 'application/pdf']),
            'https://93.184.216.34/page' => Http::response('<html>a book page</html>', 200, ['Content-Type' => 'text/html']),
            'https://93.184.216.34/moved.pdf' => Http::response('', 302, ['Location' => 'https://10.0.0.5/book.pdf']),
        ]);
        $fetch = fn (string $url) => $this->post(route('teacher.content.books.fetch'), ['url' => $url]);

        $fetch('https://93.184.216.34/book.pdf')->assertOk()->assertHeader('Content-Type', 'application/pdf');
        $this->assertStringContainsString('not a PDF', $fetch('https://93.184.216.34/page')->assertStatus(422)->json('message'));
        foreach (['https://127.0.0.1/book.pdf', 'http://localhost/book.pdf', 'https://169.254.169.254/latest', 'https://93.184.216.34/moved.pdf'] as $inside) {
            $this->assertStringContainsString('private network', $fetch($inside)->assertStatus(422)->json('message'), $inside);
        }
        $fetch('file:///etc/passwd')->assertStatus(422);
        Http::assertSentCount(3);
    }

    public function test_an_upload_with_a_progress_bar_gets_its_redirect_as_json_and_keeps_its_errors(): void
    {
        $this->actingAs($this->teacher);
        $this->post(route('teacher.content.videos.store'), $this->videoPayload(), ['X-Upload-Progress' => '1'])
            ->assertOk()->assertExactJson(['redirect' => route('teacher.content.index')]);
        $this->assertSame(1, ContentItem::count());

        // A bad form: JSON points back to the form, and the errors wait in the session for that page.
        $this->from(route('teacher.content.videos.create'))
            ->post(route('teacher.content.videos.store'), ['title' => 'x'], ['X-Upload-Progress' => '1'])
            ->assertOk()->assertExactJson(['redirect' => route('teacher.content.videos.create')])
            ->assertSessionHasErrors('file');
        $this->get(route('teacher.content.videos.create'))->assertSee('data-upload-progress', false);
    }

    public function test_a_video_gets_its_title_from_the_file_and_keeps_its_question_on_edit(): void
    {
        $this->actingAs($this->teacher);
        $payload = $this->videoPayload(['title' => '', 'seconds' => '']);
        $payload['file'] = UploadedFile::fake()->createWithContent('our-little_river.ogv', 'OggS'.str_repeat("\x01", 100));
        $this->post(route('teacher.content.videos.store'), $payload)->assertRedirect(route('teacher.content.index'));
        $item = ContentItem::sole();
        $this->assertSame('Our little river', $item->title);
        $this->assertNull($item->minutes, 'no length known: the game shows its own default');
        $this->assertSame(['home', '', ''], [$item->scene, $item->credit, $item->source_url]);
        $this->assertSame('aso', $item->body['check']['answer']);

        // The edit form has no question step: saving without check fields keeps the question.
        $this->put(route('teacher.content.update', $item), ['title' => 'Ilog', 'language' => 'en', 'licence' => 'CC0 1.0', 'seconds' => 61])
            ->assertRedirect(route('teacher.content.index'));
        $item->refresh();
        $this->assertSame(['Ilog', 'en', 'CC0 1.0', 1], [$item->title, $item->language, $item->licence, $item->minutes]);
        $this->assertSame('aso', $item->body['check']['answer']);
        $this->put(route('teacher.content.update', $item), ['title' => '', 'language' => 'en', 'licence' => 'CC0 1.0'])
            ->assertSessionHasErrors('title');
    }

    public function test_a_published_video_stays_in_the_watch_list_across_syncs_and_edits(): void
    {
        $this->actingAs($this->teacher);
        $this->post(route('teacher.content.videos.store'), $this->videoPayload());
        $item = ContentItem::sole();
        $this->post(route('teacher.content.publish', $item), ['published' => 1])->assertSessionHas('status');
        $fileId = ContentFile::sole()->id;

        // First sync: one video, as a video, with its file, never in the books list.
        $first = $this->manifest();
        $this->assertSame([], $first->json('books'));
        $this->assertCount(1, $first->json('watch'));
        $this->assertSame(['video', '/api/content/files/'.$fileId, 'user://content/'.$item->id.'.ogv'],
            [$first->json('watch.0.kind'), $first->json('watch.0.file_url'), $first->json('watch.0.file')]);

        // Later syncs with nothing changed: 304, and a full fetch still has it.
        $this->getJson('/api/content/manifest', ['If-None-Match' => '"'.$first->json('version').'"'])->assertStatus(304);
        $this->assertSame($first->json('watch'), $this->manifest()->json('watch'));

        // Editing the title (no new file, sections ticked as before) keeps it published with the same file.
        $this->actingAs($this->teacher)->put(route('teacher.content.update', $item),
            ['title' => 'Mga Hayop', 'language' => 'fil', 'licence' => 'CC BY 4.0', 'sections' => [$this->section->id]])
            ->assertSessionHas('status');
        $edited = $this->manifest();
        $this->assertNotSame($first->json('version'), $edited->json('version'));
        $this->assertSame(['Mga Hayop', 'video', '/api/content/files/'.$fileId, $first->json('watch.0.sha256')],
            [$edited->json('watch.0.title'), $edited->json('watch.0.kind'), $edited->json('watch.0.file_url'), $edited->json('watch.0.sha256')]);

        // A new file: still one video, now pointing at the new file.
        $this->actingAs($this->teacher)->put(route('teacher.content.update', $item), $this->videoPayload([
            'sections' => [$this->section->id],
            'file' => UploadedFile::fake()->createWithContent('hayop2.ogv', 'OggS'.str_repeat("\x03", 3000)),
        ]));
        $replaced = $this->manifest();
        $newFile = ContentFile::sole();
        $this->assertNotSame($fileId, $newFile->id);
        $this->assertCount(1, $replaced->json('watch'));
        $this->assertSame(['video', '/api/content/files/'.$newFile->id, $newFile->sha256],
            [$replaced->json('watch.0.kind'), $replaced->json('watch.0.file_url'), $replaced->json('watch.0.sha256')]);
        $this->get($replaced->json('watch.0.file_url'))->assertOk();

        // Unticking every section takes it off the tablets.
        $this->actingAs($this->teacher)->put(route('teacher.content.assign', $item), ['sections' => []])->assertRedirect();
        $this->assertSame([], $this->manifest()->json('watch'));
    }

    public function test_a_book_keeps_its_licence_when_the_credit_names_none(): void
    {
        $this->actingAs($this->teacher);
        $payload = $this->bookPayload(['credit' => 'By A. Writer']);
        $payload['pages'] = [['text' => 'Isa', 'scene' => 'bay']];
        $this->post(route('teacher.content.books.store'), $payload)->assertRedirect(route('teacher.content.index'));
        $item = ContentItem::sole();
        $this->assertSame(['', 'bay', ''], [$item->licence, $item->scene, $item->source_url], 'the first page scene is the cover');

        $item->forceFill(['licence' => 'CC BY-SA 4.0'])->save();
        $this->put(route('teacher.content.update', $item), $payload)->assertRedirect(route('teacher.content.index'));
        $this->assertSame('CC BY-SA 4.0', $item->fresh()->licence);
        $this->put(route('teacher.content.update', $item), [...$payload, 'credit' => 'By A. Writer, CC BY-NC-SA 4.0']);
        $this->assertSame('CC BY-NC-SA 4.0', $item->fresh()->licence);
    }

    public function test_the_library_pages_render(): void
    {
        $this->actingAs($this->teacher);
        $this->post(route('teacher.content.books.store'), $this->bookPayload());
        $this->followingRedirects()->post(route('teacher.content.videos.store'), $this->videoPayload());
        $this->get(route('teacher.content.index'))->assertOk()->assertSee('Library &amp; Videos', false)->assertSee('openly licensed')
            ->assertSee('Ang Bangka ni Lolo')->assertSee('Mga Hayop sa Bukid');
        $this->get(route('teacher.content.books.create'))->assertOk()->assertSee('picture-names', false)->assertSee('Page 12');
        $this->get(route('teacher.content.books.create'))->assertDontSee('name="source_url"', false)->assertDontSee('name="licence"', false)->assertDontSee('name="cover"', false);
        $this->get(route('teacher.content.videos.create'))->assertOk()->assertSee('ffmpeg')
            ->assertDontSee('name="source_url"', false)->assertDontSee('name="credit"', false)->assertDontSee('name="minutes"', false)->assertDontSee('name="scene"', false);
        $this->get(route('teacher.sections.show', $this->section))->assertSee(route('teacher.content.index'), false);
    }
}
