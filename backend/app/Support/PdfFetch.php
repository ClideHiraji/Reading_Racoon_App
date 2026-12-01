<?php

namespace App\Support;

use Illuminate\Support\Facades\Http;
use RuntimeException;

/**
 * Downloads a book PDF from a link the teacher pasted, for the Add a book page.
 * The server only fetches public https/http addresses (never this server, the school
 * network or cloud metadata), follows at most 3 redirects, each checked the same way, and
 * stops at the size limit. The PDF goes back to the teacher's browser, which turns it into pages.
 * Debug: a "not a PDF" answer usually means the link is a book's web page, not its file.
 */
final class PdfFetch
{
    public const MAX_BYTES = 30 * 1024 * 1024;

    /** @return string the PDF's bytes */
    public static function get(string $url): string
    {
        for ($hop = 0; $hop <= 3; $hop++) {
            [$host, $ip, $port] = self::check($url);
            $response = Http::timeout(25)->connectTimeout(8)
                ->withOptions([
                    'allow_redirects' => false,
                    'stream' => true,
                    // Connect to the address we checked, so DNS can't switch it afterwards.
                    'curl' => [CURLOPT_RESOLVE => ["{$host}:{$port}:{$ip}"]],
                ])
                ->withHeaders(['Accept' => 'application/pdf'])
                ->get($url);

            if ($response->redirect()) {
                $next = (string) $response->header('Location');
                $url = self::absolute($next, $url);

                continue;
            }
            if (! $response->successful()) {
                throw new RuntimeException('That link answered with an error ('.$response->status().'). Check the link, or download the PDF and upload it.');
            }
            $body = $response->toPsrResponse()->getBody();
            $bytes = '';
            while (! $body->eof()) {
                $bytes .= $body->read(65536);
                if (strlen($bytes) > self::MAX_BYTES) {
                    throw new RuntimeException('That PDF is bigger than 30 MB.');
                }
            }
            if (! str_starts_with(ltrim(substr($bytes, 0, 1024)), '%PDF')) {
                throw new RuntimeException("That link is a web page, not a PDF. On StoryWeaver or Let's Read, open the book, press Download, choose PDF, then upload the file here.");
            }

            return $bytes;
        }
        throw new RuntimeException('That link redirects too many times.');
    }

    /**
     * The link's host, the public address it resolves to, and its port.
     *
     * @return array{0: string, 1: string, 2: int}
     */
    public static function check(string $url): array
    {
        $parts = parse_url($url);
        $scheme = strtolower($parts['scheme'] ?? '');
        $host = strtolower(trim($parts['host'] ?? '', '[]'));
        if (! in_array($scheme, ['http', 'https'], true) || $host === '' || isset($parts['user']) || isset($parts['pass'])) {
            throw new RuntimeException('Paste a full link that starts with https://');
        }
        $port = (int) ($parts['port'] ?? ($scheme === 'https' ? 443 : 80));
        if (! in_array($port, [80, 443], true)) {
            throw new RuntimeException('That link uses an unusual port; download the PDF and upload it instead.');
        }
        $ips = filter_var($host, FILTER_VALIDATE_IP) ? [$host] : (gethostbynamel($host) ?: []);
        if ($ips === []) {
            throw new RuntimeException('That website could not be found. Check the link.');
        }
        foreach ($ips as $ip) {
            if (! filter_var($ip, FILTER_VALIDATE_IP, FILTER_FLAG_NO_PRIV_RANGE | FILTER_FLAG_NO_RES_RANGE)) {
                throw new RuntimeException('That link points inside a private network; use a public link.');
            }
        }

        return [$host, $ips[0], $port];
    }

    private static function absolute(string $location, string $base): string
    {
        if (preg_match('#^https?://#i', $location)) {
            return $location;
        }
        $b = parse_url($base);
        $origin = $b['scheme'].'://'.$b['host'].(isset($b['port']) ? ':'.$b['port'] : '');

        return str_starts_with($location, '/') ? $origin.$location : $origin.'/'.$location;
    }
}
