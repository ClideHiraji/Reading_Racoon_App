<?php

namespace App\Support;

use Illuminate\Http\Request;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator as ValidatorInstance;

/**
 * Checks the teacher's book and video forms and turns them into the game's JSON
 * (reading-racoon/content/library.json and watch.json).
 * Only openly licensed material: a book's credit line names its licence, a video picks one.
 */
final class ContentForm
{
    /**
     * @param  list<int>  $sectionIds  the teacher's own sections
     * @return array{attributes: array<string, mixed>, body: array<string, mixed>, slots: array<int, int>, sections: list<int>}
     *                                                                                                                          `slots` maps a page slot in the form to its page index
     */
    public static function book(Request $request, array $sectionIds): array
    {
        $c = config('reading_racoon.content');
        $validator = Validator::make($request->all(), self::common($sectionIds) + [
            'credit' => ['required', 'string', 'max:500'],
            'level' => ['required', Rule::in($c['levels'])],
            // No cover field on the form any more: the first page's scene (or picture) is the cover.
            'cover' => ['nullable', Rule::in($c['scenes'])],
            'words' => ['nullable', 'string', 'max:2000'],
            'pages' => ['required', 'array', 'max:'.$c['max_pages']],
            'pages.*.text' => ['nullable', 'string', 'max:400'],
            'pages.*.scene' => ['nullable', Rule::in($c['scenes'])],
            'pages.*.pictures' => ['nullable', 'string', 'max:200'],
            'pages.*.image' => ['nullable', 'image', 'mimes:png,jpg,jpeg', 'max:'.$c['max_image_kb']],
            'pages.*.remove_image' => ['nullable', 'boolean'],
            // A page picture made in the browser from a PDF page: "data:image/jpeg;base64,..."
            // (a data URL, not a file, so a 40-page book isn't stopped by PHP's max_file_uploads).
            'pages.*.image_data' => ['nullable', 'string', 'max:'.(int) ceil($c['max_image_kb'] * 1024 * 4 / 3 + 64)],
            'pages.*.has_image' => ['nullable', 'boolean'],
            'full_pages' => ['nullable', 'boolean'],
            // Questions are optional: up to two, and only the ones with a question typed count.
            'questions' => ['nullable', 'array', 'max:2'],
            'questions.*.prompt' => ['nullable', 'string', 'max:200'],
            'questions.*.choices' => ['nullable', 'array', 'max:3'],
            'questions.*.choices.*.label' => ['nullable', 'string', 'max:60'],
            'questions.*.choices.*.picture' => ['nullable', Rule::in($c['pictures'])],
            'questions.*.answer' => ['nullable', 'integer', 'between:0,2'],
        ], self::messages());

        $validator->after(function (ValidatorInstance $v) use ($request) {
            if (collect($request->input('pages', []))->filter(fn ($p, $slot) => self::pageUsed($request, $slot))->isEmpty()) {
                $v->errors()->add('pages', 'Add at least one page: its words or its picture.');
            }
            foreach ($request->input('pages', []) as $i => $page) {
                if (filled($page['image_data'] ?? null) && self::decodeImage((string) $page['image_data']) === null) {
                    $v->errors()->add("pages.$i.image", 'Page '.($i + 1).': the picture could not be read. Choose the PDF again.');
                }
            }
            foreach ($request->input('pages', []) as $i => $page) {
                if (self::badPictures($page['pictures'] ?? '') !== []) {
                    $v->errors()->add("pages.$i.pictures", 'Page '.($i + 1).': use picture names from the list ('.implode(', ', self::badPictures($page['pictures'])).' unknown).');
                }
            }
            foreach ($request->input('questions', []) as $q => $question) {
                if (filled($question['prompt'] ?? null)) {
                    self::checkQuestion($v, "questions.$q", $question, 'Question '.($q + 1));
                }
            }
            self::words((string) $request->input('words', ''), $v);
        });
        $data = $validator->validate();

        $pages = [];
        $slots = [];
        $cover = $data['cover'] ?? null;
        foreach ($data['pages'] as $slot => $page) {
            if (! self::pageUsed($request, $slot)) {
                continue;
            }
            $cover ??= $page['scene'] ?? null;
            $slots[$slot] = count($pages);
            $pages[] = [
                'text' => trim((string) ($page['text'] ?? '')),
                'scene' => $page['scene'] ?? $cover ?? $c['scenes'][0],
                'pictures' => self::pictures($page['pictures'] ?? ''),
            ];
        }
        // The licence is read from the credit line; none found = keep what the book had.
        $licence = self::licenceIn((string) $data['credit']);

        return [
            'attributes' => self::attributes($data) + ['credit' => trim($data['credit']), 'level' => $data['level'],
                'scene' => $cover ?? $c['scenes'][0], 'minutes' => null] + ($licence ? ['licence' => $licence] : []),
            'body' => [
                'words' => self::words((string) ($data['words'] ?? '')),
                'pages' => $pages,
                'questions' => array_values(array_map(fn (array $q) => self::question($q),
                    array_filter($data['questions'] ?? [], fn ($q) => filled($q['prompt'] ?? null)))),
                // Each page is one whole picture (from a PDF): the game shows it like a printed book.
                'full_pages' => (bool) ($data['full_pages'] ?? false),
            ],
            'slots' => $slots,
            'sections' => array_map('intval', $data['sections'] ?? []),
        ];
    }

    /**
     * @param  list<int>  $sectionIds
     * @return array{attributes: array<string, mixed>, body: array<string, mixed>, file: ?UploadedFile, sections: list<int>}
     */
    public static function video(Request $request, array $sectionIds, bool $creating): array
    {
        $c = config('reading_racoon.content');
        // No title typed: use the file's name, e.g. "our-little-river.ogv" = "Our little river".
        if (blank($request->input('title')) && $request->file('file') instanceof UploadedFile) {
            $request->merge(['title' => self::titleFromFile($request->file('file')->getClientOriginalName())]);
        }
        $validator = Validator::make($request->all(), self::common($sectionIds) + [
            'licence' => ['required', Rule::in($c['licences'])],
            // The length the teacher's browser read from the file; the server's own reading wins.
            'seconds' => ['nullable', 'numeric', 'between:0,36000'],
            'file' => [$creating ? 'required' : 'nullable', 'file', 'max:'.($c['max_video_mb'] * 1024), self::oggRule()],
            'check' => ['nullable', 'array'],
            'check.prompt' => ['nullable', 'string', 'max:200'],
            'check.choices' => ['nullable', 'array', 'max:3'],
            'check.choices.*.label' => ['nullable', 'string', 'max:60'],
            'check.choices.*.picture' => ['nullable', Rule::in($c['pictures'])],
            'check.answer' => ['nullable', 'integer', 'between:0,2'],
        ], self::messages() + [
            'file.required' => 'Choose the video file (.ogv).',
            'file.max' => 'The video can be at most '.$c['max_video_mb'].' MB.',
            'file.uploaded' => 'The upload failed; the file may be bigger than the server allows.',
        ]);
        $validator->after(function (ValidatorInstance $v) use ($request) {
            if (filled($request->input('check.prompt'))) {
                self::checkQuestion($v, 'check', $request->input('check'), 'The check question');
            }
        });
        $data = $validator->validate();
        $file = $request->file('file');
        $seconds = ($file ? OggDuration::seconds($file->getRealPath()) : null) ?? (isset($data['seconds']) ? (float) $data['seconds'] : null);

        return [
            // Scene and credit are no longer asked: a new video gets the defaults in SaveContentItem.
            'attributes' => self::attributes($data) + ['level' => null, 'licence' => $data['licence']]
                // A new file of unknown length clears the old length; no new file keeps it.
                + ($seconds > 0 ? ['minutes' => max(1, (int) round($seconds / 60))] : ($file ? ['minutes' => null] : [])),
            // The form has no question step now: without check fields, keep the saved question.
            'body' => $request->has('check') ? (filled($data['check']['prompt'] ?? null) ? ['check' => self::question($data['check'])] : []) : null,
            'file' => $file,
            'sections' => array_map('intval', $data['sections'] ?? []),
        ];
    }

    /**
     * A page slot counts when it has words, a new picture, or keeps its saved picture.
     */
    private static function pageUsed(Request $request, int|string $slot): bool
    {
        $page = (array) $request->input("pages.$slot", []);
        $keeps = filter_var($page['has_image'] ?? false, FILTER_VALIDATE_BOOLEAN)
            && ! filter_var($page['remove_image'] ?? false, FILTER_VALIDATE_BOOLEAN);

        return filled($page['text'] ?? null) || filled($page['image_data'] ?? null)
            || $request->hasFile("pages.$slot.image") || $keeps;
    }

    /**
     * A page picture sent as a data URL, checked: a real JPEG or PNG within the size limit.
     *
     * @return array{bytes: string, extension: string}|null
     */
    public static function decodeImage(string $dataUrl): ?array
    {
        if (! preg_match('#^data:image/(jpeg|png);base64,([A-Za-z0-9+/=]+)$#', $dataUrl, $m)) {
            return null;
        }
        $bytes = base64_decode($m[2], true);
        if ($bytes === false || strlen($bytes) > config('reading_racoon.content.max_image_kb') * 1024) {
            return null;
        }
        $info = @getimagesizefromstring($bytes);
        $type = $m[1] === 'png' ? IMAGETYPE_PNG : IMAGETYPE_JPEG;
        if ($info === false || $info[2] !== $type || $info[0] < 1 || $info[0] > 4000 || $info[1] > 4000) {
            return null;
        }

        return ['bytes' => $bytes, 'extension' => $m[1] === 'png' ? 'png' : 'jpg'];
    }

    /**
     * Parses "word = picture" lines (picture optional) into [{word, picture}].
     *
     * @return list<array{word: string, picture?: string}>
     */
    public static function words(string $text, ?ValidatorInstance $validator = null): array
    {
        $words = [];
        foreach (preg_split('/\R/', $text) as $n => $line) {
            if (trim($line) === '') {
                continue;
            }
            [$word, $picture] = array_pad(array_map('trim', preg_split('/\s*[=,:]\s*/', $line, 2)), 2, '');
            if ($picture !== '' && ! in_array(strtolower($picture), config('reading_racoon.content.pictures'), true)) {
                $validator?->errors()->add('words', 'Line '.($n + 1).": \"{$picture}\" is not a picture name from the list.");
            }
            $words[] = array_filter(['word' => mb_substr($word, 0, 40), 'picture' => strtolower($picture)], fn ($v) => $v !== '');
        }
        if (count($words) > 12) {
            $validator?->errors()->add('words', 'Choose at most 12 key words.');
        }

        return array_slice($words, 0, 12);
    }

    /**
     * @param  list<int>  $sectionIds
     * @return array<string, mixed>
     */
    private static function common(array $sectionIds): array
    {
        $c = config('reading_racoon.content');

        return [
            'title' => ['required', 'string', 'max:150'],
            'language' => ['required', Rule::in(array_keys($c['languages']))],
            'sections' => ['nullable', 'array'],
            'sections.*' => ['integer', Rule::in($sectionIds)],
        ];
    }

    /**
     * @return array<string, string>
     */
    private static function messages(): array
    {
        return [
            'licence.required' => 'Choose the open licence. Only openly licensed books and videos may be used.',
            'licence.in' => 'Choose one of the open licences in the list.',
            'credit.required' => 'Write the credit line: title, author, illustrator and source.',
        ];
    }

    /**
     * @param  array<string, mixed>  $data
     * @return array<string, mixed>
     */
    private static function attributes(array $data): array
    {
        return [
            'title' => trim($data['title']),
            'language' => $data['language'],
        ];
    }

    /** The open licence named in a credit line ("..., CC BY 4.0"), or null. Longest name first. */
    public static function licenceIn(string $credit): ?string
    {
        $licences = config('reading_racoon.content.licences');
        usort($licences, fn ($a, $b) => strlen($b) <=> strlen($a));
        foreach ($licences as $licence) {
            if (stripos($credit, $licence) !== false) {
                return $licence;
            }
        }

        return null;
    }

    /** "our-little_river.ogv" -> "Our little river", at most 150 letters. */
    public static function titleFromFile(string $name): string
    {
        $title = trim(preg_replace('/[\s._-]+/', ' ', pathinfo($name, PATHINFO_FILENAME)));

        return mb_substr(Str::ucfirst($title), 0, 150);
    }

    /**
     * One question in the game's shape: {prompt, choices [{id, label, picture?}], answer}.
     *
     * @param  array<string, mixed>  $q
     * @return array{prompt: string, choices: list<array<string, string>>, answer: string}
     */
    private static function question(array $q): array
    {
        $choices = [];
        $answer = '';
        foreach ($q['choices'] ?? [] as $k => $choice) {
            $label = trim((string) ($choice['label'] ?? ''));
            if ($label === '') {
                continue;
            }
            $id = Str::slug($label, '_') ?: 'choice_'.$k;
            while (in_array($id, array_column($choices, 'id'), true)) {
                $id .= '_'.$k;
            }
            $choices[] = array_filter(['id' => $id, 'label' => $label, 'picture' => $choice['picture'] ?? null]);
            if ((int) $q['answer'] === (int) $k) {
                $answer = $id;
            }
        }

        return ['prompt' => trim($q['prompt']), 'choices' => $choices, 'answer' => $answer];
    }

    /**
     * @param  mixed  $question
     */
    private static function checkQuestion(ValidatorInstance $v, string $key, $question, string $name): void
    {
        $choices = collect(is_array($question) ? ($question['choices'] ?? []) : []);
        $filled = $choices->filter(fn ($c) => filled($c['label'] ?? null));
        if ($filled->count() < 2) {
            $v->errors()->add("$key.choices", "$name needs at least two answer choices.");
        }
        $answer = is_array($question) ? ($question['answer'] ?? null) : null;
        if ($answer === null || ! $filled->has((int) $answer)) {
            $v->errors()->add("$key.answer", "$name: mark which choice is right.");
        }
    }

    /**
     * @return list<string>
     */
    private static function pictures(?string $text): array
    {
        return array_values(array_filter(array_map(fn ($p) => strtolower(trim($p)), preg_split('/[\s,]+/', (string) $text))));
    }

    /**
     * @return list<string>
     */
    private static function badPictures(?string $text): array
    {
        return array_values(array_diff(self::pictures($text), config('reading_racoon.content.pictures')));
    }

    /** An Ogg file (Theora video) by extension and its "OggS" magic bytes. */
    private static function oggRule(): \Closure
    {
        return function (string $attribute, mixed $value, \Closure $fail) {
            $ok = $value instanceof UploadedFile && $value->isValid()
                && strtolower($value->getClientOriginalExtension()) === 'ogv'
                && file_get_contents($value->getRealPath(), false, null, 0, 4) === 'OggS';
            if (! $ok) {
                $fail('Upload an Ogg Theora video (.ogv), the format the game plays. Convert MP4 first, for example with ffmpeg.');
            }
        };
    }
}
