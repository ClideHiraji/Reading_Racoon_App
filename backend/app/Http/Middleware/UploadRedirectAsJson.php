<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Upload forms with a progress bar send their file through JavaScript (portal.js) with the
 * X-Upload-Progress header. The browser script can't stop at a redirect, so the redirect is
 * answered as {"redirect": url} and the script opens that page itself; its flash messages
 * and form errors are still in the session for it.
 * Debug: a bar that ends in "The upload stopped" got something other than a redirect here.
 */
class UploadRedirectAsJson
{
    public function handle(Request $request, Closure $next): Response
    {
        $response = $next($request);

        if ($request->hasHeader('X-Upload-Progress') && $response instanceof RedirectResponse) {
            return response()->json(['redirect' => $response->getTargetUrl()]);
        }

        return $response;
    }
}
