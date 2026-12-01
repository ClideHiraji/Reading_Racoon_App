<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="robots" content="noindex, nofollow">
    <meta name="theme-color" content="#fdf8ee">
    <title>@yield('title', 'Teacher') · Reading Racoon</title>
    @include('partials.styles', ['teacher' => true])
    @stack('head')
</head>
<body @class(['teacher', 'is-guest' => ! auth()->check()]) @auth data-idle-minutes="{{ (int) config('session.lifetime') }}" @endauth>
<a class="skip-link" href="#main">Skip to main content</a>
@auth
    @php
        // The class this page belongs to (a class page, or one of its learners), to mark it in the menu.
        $route = request()->route();
        $currentSection = $route?->parameter('section')?->id ?? $route?->parameter('student')?->section_id;
        $menuSections = auth()->user()->sections()->orderBy('name')->get(['id', 'name']);
        $inLibrary = request()->routeIs('teacher.content.*');
    @endphp
    <div class="shell">
        <aside class="side">
            <a class="brand" href="{{ route('teacher.home') }}">
                <img class="brand-mark" src="{{ asset('img/racoon.svg') }}" alt="" width="40" height="40">
                <span>Reading Racoon <span class="brand-tag">Teacher</span></span>
            </a>
            <nav class="side-nav" aria-label="Main">
                <p class="side-label" id="menu-classes">My sections</p>
                <ul aria-labelledby="menu-classes">
                    @foreach ($menuSections as $menuSection)
                        <li><a href="{{ route('teacher.sections.show', $menuSection) }}" @if ($currentSection === $menuSection->id) aria-current="page" @endif>
                            <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 20v-1a5 5 0 0 1 5-5h0a5 5 0 0 1 5 5v1M9 11a3 3 0 1 0 0-6 3 3 0 0 0 0 6zM15 5.5a3 3 0 0 1 0 5.5M17 14a5 5 0 0 1 3 4.6V20"/></svg>
                            <span>{{ $menuSection->name }}</span>
                        </a></li>
                    @endforeach
                    <li><a href="{{ route('teacher.home', ['all' => 1]) }}" @if (request()->routeIs('teacher.home')) aria-current="page" @endif>
                        <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 5h16M4 12h16M4 19h16"/></svg>
                        <span>All sections</span>
                    </a></li>
                </ul>
                <p class="side-label" id="menu-children">For the children</p>
                <ul aria-labelledby="menu-children">
                    <li><a href="{{ route('teacher.content.index') }}" @if ($inLibrary) aria-current="page" @endif>
                        <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 6.5C10 5 7 4.5 4 5v13c3-.5 6 0 8 1.5 2-1.5 5-2 8-1.5V5c-3-.5-6 0-8 1.5zM12 6.5v13"/></svg>
                        <span>Library &amp; Videos</span>
                    </a></li>
                </ul>
            </nav>
            <div class="side-foot">
                <span class="who">{{ auth()->user()->name }}</span>
                <form method="POST" action="{{ route('logout') }}" class="account">
                    @csrf
                    <button type="submit" class="side-out">
                        <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M15 4h3a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2h-3M10 16l-4-4 4-4M6 12h10"/></svg>
                        <span>Sign out</span>
                    </button>
                </form>
            </div>
        </aside>
        {{-- Phones: the same places as a bar at the bottom of the screen. --}}
        <nav class="tabbar" aria-label="Main (phone)">
            <a href="{{ route('teacher.home') }}" @if (! $inLibrary) aria-current="page" @endif>
                <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 20v-1a5 5 0 0 1 5-5h0a5 5 0 0 1 5 5v1M9 11a3 3 0 1 0 0-6 3 3 0 0 0 0 6zM15 5.5a3 3 0 0 1 0 5.5M17 14a5 5 0 0 1 3 4.6V20"/></svg>
                <span>{{ $menuSections->count() > 1 ? 'Sections' : 'My section' }}</span>
            </a>
            <a href="{{ route('teacher.content.index') }}" @if ($inLibrary) aria-current="page" @endif>
                <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 6.5C10 5 7 4.5 4 5v13c3-.5 6 0 8 1.5 2-1.5 5-2 8-1.5V5c-3-.5-6 0-8 1.5zM12 6.5v13"/></svg>
                <span>Library</span>
            </a>
            <form method="POST" action="{{ route('logout') }}" class="account">
                @csrf
                <button type="submit">
                    <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M15 4h3a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2h-3M10 16l-4-4 4-4M6 12h10"/></svg>
                    <span>Sign out</span>
                </button>
            </form>
        </nav>
        <main id="main" tabindex="-1">
            @include('partials.flash')
            @yield('content')
        </main>
    </div>
@else
    <div class="auth">
        <div class="auth-hero">
            <a class="brand" href="{{ route('login') }}">
                <img class="brand-mark" src="{{ asset('img/racoon.svg') }}" alt="" width="40" height="40">
                <span>Reading Racoon <span class="brand-tag">Teacher</span></span>
            </a>
            <img class="auth-racoon" src="{{ asset('img/racoon.svg') }}" alt="" width="220" height="220">
            <p class="auth-pitch">Grade 1 reading, one game at a time.</p>
            <ul class="auth-points">
                <li>See who needs help with reading today</li>
                <li>Follow your class on the reading map</li>
                <li>Share books and videos with their tablets</li>
            </ul>
        </div>
        <main id="main" tabindex="-1">
            @include('partials.flash')
            @yield('content')
        </main>
    </div>
@endauth
@stack('scripts')
</body>
</html>
