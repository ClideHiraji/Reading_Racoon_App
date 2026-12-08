<?php

use App\Http\Middleware\AuthenticateAdmin;
use App\Http\Middleware\ConcealAdminPortal;
use App\Http\Middleware\EnsureApprovedTeacher;
use App\Http\Middleware\EnsureUserHasRole;
use App\Http\Middleware\SecurityHeaders;
use App\Http\Middleware\UploadRedirectAsJson;
use App\Models\SystemLog;
use App\Support\AdminPortal;
use Illuminate\Cookie\Middleware\AddQueuedCookiesToResponse;
use Illuminate\Cookie\Middleware\EncryptCookies;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Foundation\Http\Middleware\ValidateCsrfToken;
use Illuminate\Http\Request;
use Illuminate\Routing\Middleware\SubstituteBindings;
use Illuminate\Session\Middleware\StartSession;
use Illuminate\Support\Facades\Route;
use Illuminate\View\Middleware\ShareErrorsFromSession;
use Symfony\Component\Console\Exception\ExceptionInterface as ConsoleException;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
        // The hidden admin portal exists only under the secret ADMIN_PATH from .env,
        // and not at all while it's unset or too short.
        then: function () {
            if ($path = AdminPortal::path()) {
                Route::prefix($path)->middleware('admin')->name('admin.')->group(base_path('routes/admin.php'));
            }
        },
    )
    ->withMiddleware(function (Middleware $middleware): void {
        // The tunnel program on this laptop (cloudflared) is the only proxy trusted
        // to say who the client is and that it used https (config/trustedproxy.php).
        // Without it every school shares one rate-limit bucket (127.0.0.1) and the admin IP
        // allowlist can't work.
        $middleware->trustProxies(headers: Request::HEADER_X_FORWARDED_FOR
            | Request::HEADER_X_FORWARDED_HOST
            | Request::HEADER_X_FORWARDED_PORT
            | Request::HEADER_X_FORWARDED_PROTO);

        // CSP, HSTS and other safety headers on every response.
        $middleware->append(SecurityHeaders::class);

        // Upload forms with a progress bar get their redirect as JSON.
        $middleware->web(append: [UploadRedirectAsJson::class]);

        $middleware->alias([
            'role' => EnsureUserHasRole::class,
            'teacher' => EnsureApprovedTeacher::class,
            'admin.auth' => AuthenticateAdmin::class,
        ]);

        // Like the "web" group, but ConcealAdminPortal runs first: the IP
        // allowlist comes before the session, and every refusal becomes the
        // site's ordinary 404 without a session cookie.
        $middleware->group('admin', [
            ConcealAdminPortal::class,
            EncryptCookies::class,
            AddQueuedCookiesToResponse::class,
            StartSession::class,
            ShareErrorsFromSession::class,
            ValidateCsrfToken::class,
            SubstituteBindings::class,
        ]);

        // API guests get a JSON 401, never a redirect to a "login" web page
        // (which doesn't exist, so it was a 500 for clients without an Accept header).
        $middleware->redirectGuestsTo(
            fn (Request $request) => $request->is('api/*') ? null : route('login')
        );
        $middleware->redirectUsersTo(fn () => route('teacher.home'));

        // Synced payloads are research data: store them exactly as the device sent them.
        $isSync = fn (Request $request) => $request->is('api/sync', 'api/student/profile');
        $middleware->trimStrings(except: [$isSync]);
        $middleware->convertEmptyStringsToNull(except: [$isSync]);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        // The Godot client may not send "Accept: application/json"; answer API
        // routes with JSON anyway (401/403/422 instead of HTML or a redirect).
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson()
        );

        // Server errors show in the admin portal's system log as anomalies.
        $exceptions->report(function (Throwable $e) {
            // A mistyped artisan command (missing argument, unknown option or
            // command) is someone at the keyboard, not a server fault: it stays
            // in the terminal and laravel.log, not the admin's anomaly list.
            if ($e instanceof ConsoleException) {
                return;
            }
            try {
                SystemLog::record('server.error', 'error', [
                    'exception' => $e::class,
                    'message' => mb_substr($e->getMessage(), 0, 300),
                    'at' => basename($e->getFile()).':'.$e->getLine(),
                ], anomaly: true);
            } catch (Throwable) {
                // The database may be what failed; the file log still has it.
            }
        });
    })->create();
