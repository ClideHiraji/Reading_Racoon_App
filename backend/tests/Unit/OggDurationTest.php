<?php

namespace Tests\Unit;

use App\Support\OggDuration;
use PHPUnit\Framework\TestCase;

/** The video length read from a hand-made Ogg file: header pages first, the last page's position at the end. */
class OggDurationTest extends TestCase
{
    /** One Ogg page: "OggS", version 0, flags, granule, serial, sequence, CRC (unchecked), one segment. */
    private static function page(int $serial, int $granule, string $data): string
    {
        return 'OggS'."\x00\x00".pack('P', $granule).pack('V', $serial).pack('V', 0).pack('V', 0)
            .chr(1).chr(strlen($data)).$data;
    }

    private static function file(string $bytes): string
    {
        $path = tempnam(sys_get_temp_dir(), 'ogg');
        file_put_contents($path, $bytes);

        return $path;
    }

    public function test_it_reads_the_length_from_the_theora_and_vorbis_streams(): void
    {
        // Theora: 25 frames per second, keyframe shift 6 (bits 5..9 of the two bytes after NOMBR).
        $theora = "\x80theora".str_repeat("\x00", 15).pack('N', 25).pack('N', 1).str_repeat("\x00", 10).pack('n', 6 << 5).str_repeat("\x00", 4);
        $vorbis = "\x01vorbis".pack('V', 0).chr(2).pack('V', 44100).str_repeat("\x00", 20);
        // 90 s: frame 2250 = keyframe 2240 << 6 plus 10 frames after it; Vorbis stops at 80 s.
        $bytes = self::page(7, 0, $theora).self::page(9, 0, $vorbis).str_repeat("\x00", 1000)
            .self::page(9, 44100 * 80, 'audio').self::page(7, (2240 << 6) + 10, 'video').self::page(7, -1, 'unfinished');

        $this->assertSame(90.0, OggDuration::seconds(self::file($bytes)));
    }

    public function test_anything_else_gives_null(): void
    {
        $this->assertNull(OggDuration::seconds(self::file('OggS'.str_repeat("\x01\x02", 2000))));
        $this->assertNull(OggDuration::seconds(self::file('')));
        $this->assertNull(OggDuration::seconds(sys_get_temp_dir().'/no-such-file.ogv'));
        // Header but no position at the end.
        $vorbis = "\x01vorbis".pack('V', 0).chr(2).pack('V', 44100).str_repeat("\x00", 20);
        $this->assertNull(OggDuration::seconds(self::file(self::page(1, 0, $vorbis))));
    }
}
