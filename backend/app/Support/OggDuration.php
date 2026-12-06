<?php

namespace App\Support;

/**
 * Reads how long an Ogg video (.ogv) plays, in plain PHP: the first pages say each stream's
 * rate (Theora frames per second, Vorbis samples per second) and the last pages say how far
 * each stream got. Returns null when the file doesn't look like that, never throws.
 * Debug: dump $rates and the granule positions it finds near the end of the file.
 */
final class OggDuration
{
    private const HEAD_BYTES = 65536;

    private const TAIL_BYTES = 262144;

    public static function seconds(string $path): ?float
    {
        try {
            // is_file first: a missing path would raise a filesize() warning
            $size = is_file($path) ? filesize($path) : false;
            $fh = $size ? fopen($path, 'rb') : false;
            if (! $size || ! $fh) {
                return null;
            }
            $head = (string) fread($fh, self::HEAD_BYTES);
            fseek($fh, max(0, $size - self::TAIL_BYTES));
            $tail = (string) fread($fh, self::TAIL_BYTES);
            fclose($fh);

            $rates = [];
            foreach (self::pages($head) as $page) {
                if ($rate = self::rate($page['data'])) {
                    $rates[$page['serial']] ??= $rate;
                }
            }
            if ($rates === []) {
                return null;
            }

            $best = null;
            foreach (self::pages($tail) as $page) {
                $rate = $rates[$page['serial']] ?? null;
                if ($rate === null || $page['granule'] < 0) {
                    continue;
                }
                $units = $rate['shift'] > 0
                    ? ($page['granule'] >> $rate['shift']) + ($page['granule'] & ((1 << $rate['shift']) - 1))
                    : $page['granule'];
                $seconds = $units / $rate['per_second'];
                $best = max($best ?? 0.0, $seconds);
            }

            // Over 10 hours is a broken file, not a Grade 1 video.
            return $best !== null && $best > 0 && $best < 36000 ? round($best, 2) : null;
        } catch (\Throwable) {
            return null;
        }
    }

    /**
     * Every whole Ogg page in a chunk of the file: its stream serial, granule position and
     * the start of its data (enough for the first packet's header).
     *
     * @return list<array{serial: int, granule: int, data: string}>
     */
    private static function pages(string $bytes): array
    {
        $pages = [];
        $at = 0;
        while (($at = strpos($bytes, 'OggS', $at)) !== false) {
            if ($at + 27 > strlen($bytes) || ord($bytes[$at + 4]) !== 0) {
                $at += 4;

                continue;
            }
            $granule = unpack('P', substr($bytes, $at + 6, 8))[1];
            $serial = unpack('V', substr($bytes, $at + 14, 4))[1];
            $segments = ord($bytes[$at + 26]);
            $start = $at + 27 + $segments;
            $pages[] = ['serial' => $serial, 'granule' => $granule, 'data' => substr($bytes, $start, 64)];
            $at += 27;
        }

        return $pages;
    }

    /**
     * The stream's rate from its first header packet, or null for other packets.
     *
     * @return array{per_second: float, shift: int}|null
     */
    private static function rate(string $packet): ?array
    {
        if (str_starts_with($packet, "\x80theora") && strlen($packet) >= 42) {
            $num = unpack('N', substr($packet, 22, 4))[1];
            $den = unpack('N', substr($packet, 26, 4))[1];
            $shift = (unpack('n', substr($packet, 40, 2))[1] >> 5) & 0x1F;

            return $num > 0 && $den > 0 ? ['per_second' => $num / $den, 'shift' => $shift] : null;
        }
        if (str_starts_with($packet, "\x01vorbis") && strlen($packet) >= 16) {
            $rate = unpack('V', substr($packet, 12, 4))[1];

            return $rate > 0 ? ['per_second' => (float) $rate, 'shift' => 0] : null;
        }

        return null;
    }
}
