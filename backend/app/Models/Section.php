<?php

namespace App\Models;

use Database\Factories\SectionFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

/**
 * A Grade 1 class section, owned by one teacher.
 */
class Section extends Model
{
    /** @use HasFactory<SectionFactory> */
    use HasFactory;

    /** The game's language tracks: key => what the teacher sees. */
    public const TRACKS = [
        'bridge' => 'Bridge: Bisaya, then Filipino, then English',
        'english' => 'English',
    ];

    protected $fillable = ['name'];

    protected $casts = ['post_test_open' => 'boolean'];

    /** True when the game shows this section's children the post-test (the class switch, or the server-wide one). */
    public function postTestOpen(): bool
    {
        return $this->post_test_open || (bool) config('reading_racoon.post_test_open');
    }

    /**
     * @return HasMany<Student, $this>
     */
    public function students(): HasMany
    {
        return $this->hasMany(Student::class);
    }

    /**
     * @return BelongsTo<User, $this>
     */
    public function teacher(): BelongsTo
    {
        return $this->belongsTo(User::class, 'teacher_id');
    }

    /**
     * Play windows. May be missing: use AccessSchedule::forSection().
     *
     * @return HasOne<AccessSchedule, $this>
     */
    public function schedule(): HasOne
    {
        return $this->hasOne(AccessSchedule::class);
    }

    /**
     * Library books and videos given to this section.
     *
     * @return BelongsToMany<ContentItem, $this>
     */
    public function contentItems(): BelongsToMany
    {
        return $this->belongsToMany(ContentItem::class, 'content_item_section');
    }
}
