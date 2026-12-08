/*
 * Small extras for the teacher dashboard and admin portal. Every page works without
 * this file; it adds confirmations, busy states, in-place actions with Undo, printing,
 * the sign-out warning, the learner-list filters, the phone menu and the sticky in-page
 * navigation (CSP: 'self' only).
 */
(function () {
    'use strict';

    var $$ = function (selector, root) { return Array.prototype.slice.call((root || document).querySelectorAll(selector)); };

    // ---- Login cards are shown once: warn before leaving until they're copied.
    var guarded = !!document.querySelector('[data-guard-unload]');
    function onBeforeUnload(event) {
        event.preventDefault();
        event.returnValue = '';
    }
    function guardOff() {
        if (guarded) {
            guarded = false;
            window.removeEventListener('beforeunload', onBeforeUnload);
        }
    }
    if (guarded) window.addEventListener('beforeunload', onBeforeUnload);

    // ---- Idle sessions: the server ends one after body[data-idle-minutes]. A phone may sleep
    // through the timers below, so the elapsed time is also checked on return and before a submit.
    var idleMinutes = parseInt(document.body.dataset.idleMinutes || '0', 10);
    var idleOn = idleMinutes > 2;
    var lastActive = Date.now();
    var banner = null;
    var warnTimer = null;
    var endTimer = null;

    function showBanner(text, label, run) {
        if (!banner) {
            banner = document.createElement('div');
            banner.className = 'session-banner';
            banner.setAttribute('role', 'alert');
            document.body.appendChild(banner);
            document.body.classList.add('has-banner');
        }
        banner.innerHTML = '';
        var p = document.createElement('p');
        p.textContent = text;
        banner.appendChild(p);
        var button = document.createElement('button');
        button.type = 'button';
        button.className = 'btn btn-sm';
        button.textContent = label;
        button.addEventListener('click', run);
        banner.appendChild(button);
    }
    function hideBanner() {
        if (!banner) return;
        banner.remove();
        banner = null;
        document.body.classList.remove('has-banner');
    }
    function sessionEnded() {
        return idleOn && Date.now() - lastActive >= idleMinutes * 60000;
    }
    function showEnded() {
        showBanner('This page timed out for safety. Copy anything you typed, then reload it. You may need to sign in again.',
            'Reload page', function () { window.location.reload(); });
    }
    function startIdle() {
        if (!idleOn) return;
        window.clearTimeout(warnTimer);
        window.clearTimeout(endTimer);
        warnTimer = window.setTimeout(function () {
            showBanner('For safety you will be signed out in 2 minutes. Anything you typed on this page will be lost.', 'Stay signed in', function () {
                fetch(window.location.href, {credentials: 'same-origin', cache: 'no-store'}).then(function (res) {
                    if (res.ok) touchSession();
                });
            });
        }, (idleMinutes - 2) * 60000);
        endTimer = window.setTimeout(showEnded, idleMinutes * 60000);
    }
    // A request reached the server: its idle clock starts again.
    function touchSession() {
        lastActive = Date.now();
        hideBanner();
        startIdle();
    }
    document.addEventListener('visibilitychange', function () {
        if (document.visibilityState === 'visible' && sessionEnded()) showEnded();
    });
    startIdle();

    // ---- Busy state: show a form is working and block a second submit.
    function setBusy(form, submitter) {
        form.dataset.busy = '1';
        form.setAttribute('aria-busy', 'true');
        var uploading = hasFile(form);
        // After the browser has taken the form data (disabling first would drop the button).
        window.setTimeout(function () {
            $$('button[type=submit], button:not([type])', form).forEach(function (button) { button.disabled = true; });
            if (submitter && submitter.tagName === 'BUTTON') {
                submitter.dataset.label = submitter.innerHTML;
                submitter.textContent = uploading ? 'Uploading… keep this page open' : (submitter.dataset.busyLabel || 'Working…');
            }
        }, 0);
    }
    function clearBusy(form) {
        form.dataset.busy = '';
        form.removeAttribute('aria-busy');
        $$('button', form).forEach(function (button) {
            if (button.hasAttribute('hidden')) return;
            button.disabled = false;
            if (button.dataset.label) {
                button.innerHTML = button.dataset.label;
                delete button.dataset.label;
            }
        });
    }

    // ---- Forms: confirm risky actions, then submit (in place where the form allows it).
    var canInline = !!(window.fetch && window.DOMParser && window.FormData && window.WeakMap);
    document.addEventListener('submit', function (event) {
        var form = event.target;
        var submitter = event.submitter;
        if (form.dataset.busy === '1') {
            event.preventDefault();
            return;
        }
        // The server has already ended this session: say so instead of losing the tap to "page expired".
        if (sessionEnded()) {
            event.preventDefault();
            showEnded();
            return;
        }
        var text = (submitter && submitter.dataset.confirm) || form.dataset.confirm;
        if (text && !window.confirm(text)) {
            event.preventDefault();
            return;
        }
        guardOff();
        if (canInline && (form.hasAttribute('data-inline') || form.hasAttribute('data-inline-undo'))) {
            event.preventDefault();
            submitInPlace(form, submitter);
            return;
        }
        var bar = form.querySelector('[data-upload-progress]');
        if (bar && !event.defaultPrevented && window.FormData && hasFile(form)) {
            event.preventDefault();
            uploadWithProgress(form, submitter, bar);
            return;
        }
        setBusy(form, submitter);
    });

    function hasFile(form) {
        return $$('input[type=file]', form).some(function (input) { return input.files && input.files.length; });
    }

    // ---- Upload with a progress bar (Add a book, Upload a video). The server answers the
    // redirect as JSON (UploadRedirectAsJson) and this opens that page, messages and errors
    // included. Debug: Network tab, the POST should end in {"redirect": ...}.
    function uploadWithProgress(form, submitter, box) {
        var data = new FormData(form);
        if (submitter && submitter.name) data.append(submitter.name, submitter.value);
        var bar = box.querySelector('progress');
        var text = box.querySelector('[data-upload-text]');
        var mb = function (bytes) { return (bytes / 1048576).toFixed(1); };
        // Right away, in the bar's place: what stopped and what to do. Save works again.
        var failed = function (message) {
            clearBusy(form);
            bar.hidden = true;
            text.classList.add('field-error');
            text.textContent = message;
        };
        var xhr = new XMLHttpRequest();
        setBusy(form, submitter);
        bar.hidden = false;
        bar.value = 0;
        text.classList.remove('field-error');
        text.textContent = 'Starting the upload…';
        box.hidden = false;
        xhr.upload.onprogress = function (e) {
            if (!e.lengthComputable) return;
            var pct = Math.floor(e.loaded / e.total * 100);
            bar.value = pct;
            text.textContent = 'Uploading ' + pct + '% (' + mb(e.loaded) + ' of ' + mb(e.total) + ' MB). Keep this page open.';
        };
        xhr.upload.onload = function () {
            bar.removeAttribute('value');   // no value: the bar moves on its own while the server saves
            text.textContent = 'Uploaded. Saving and checking the file…';
        };
        xhr.onload = function () {
            var url = null;
            try { url = JSON.parse(xhr.responseText).redirect; } catch (e) { /* not JSON: an error page */ }
            if (xhr.status === 200 && url) {
                touchSession();
                window.location.assign(url);
                return;
            }
            failed(xhr.status === 413 ? 'This file is too big for the server. Choose a smaller one.'
                : xhr.status === 419 ? 'Your session ended. Sign in again, then save.'
                : 'The upload stopped (error ' + xhr.status + '). Try saving again.');
        };
        xhr.onerror = function () { failed('The upload stopped. Check the internet connection and try saving again.'); };
        xhr.open('POST', form.action);
        xhr.setRequestHeader('X-Upload-Progress', '1');
        xhr.setRequestHeader('Accept', 'text/html');
        xhr.send(data);
    }
    // Coming back with the browser's Back button: undo the busy state.
    window.addEventListener('pageshow', function (event) {
        if (!event.persisted) return;
        $$('form[data-busy="1"]').forEach(clearBusy);
    });

    // ---- In-place actions: Mark resolved, Close all and Record consent change only their own
    // row, with the confirmation and Undo right there, so the teacher keeps their place.
    // The server stays the source of truth: the page it redirects to is fetched, its message is
    // shown in place and its counts are copied in ([data-sync]). If anything fails, the form
    // posts the normal way; these actions are safe to repeat.
    var saved = canInline ? new WeakMap() : null;
    var live = null;

    function announce(text) {
        if (!live) {
            live = document.createElement('div');
            live.className = 'sr-only';
            live.setAttribute('aria-live', 'polite');
            document.body.appendChild(live);
        }
        live.textContent = '';
        window.setTimeout(function () { live.textContent = text; }, 50);
    }

    function submitInPlace(form, submitter) {
        var data = new FormData(form);
        setBusy(form, submitter);
        fetch(form.action, {method: 'POST', body: data, credentials: 'same-origin', headers: {Accept: 'text/html'}})
            .then(function (res) {
                if (!res.ok) throw new Error('HTTP ' + res.status);
                return res.text();
            })
            .then(function (html) {
                var doc = new DOMParser().parseFromString(html, 'text/html');
                var alert = doc.querySelector('main .alert-ok');
                if (!alert) throw new Error('No confirmation on the page');
                touchSession();
                if (form.hasAttribute('data-inline-undo')) undoInPlace(form, doc, alert);
                else doneInPlace(form, doc, alert);
            })
            .catch(function () {
                clearBusy(form);
                form.submit();
            });
    }

    function doneInPlace(form, doc, alert) {
        var scope = form.closest('[data-inline-scope]');
        var message = (alert.querySelector('p') || alert).textContent.trim();
        if (!scope) {
            window.location.reload();
            return;
        }
        var note = document.createElement(scope.tagName === 'LI' ? 'li' : 'div');
        note.className = 'done-note';
        note.tabIndex = -1;
        var text = document.createElement('span');
        text.className = 'done-text';
        if (form.dataset.doneLabel) {
            text.textContent = form.dataset.doneLabel;
            var full = document.createElement('span');
            full.className = 'sr-only';
            full.textContent = '. ' + message;
            text.appendChild(full);
        } else {
            text.textContent = message;
        }
        note.appendChild(text);
        var undo = alert.querySelector('form');
        if (undo) {
            undo = document.importNode(undo, true);
            undo.setAttribute('data-inline-undo', '');
            note.appendChild(undo);
        }
        saved.set(note, {scope: scope, form: form});
        scope.parentNode.replaceChild(note, scope);
        sync(doc, note);
        note.focus({preventScroll: true});
    }

    function undoInPlace(form, doc, alert) {
        var note = form.closest('.done-note');
        var was = note && saved.get(note);
        if (!was) {
            window.location.reload();
            return;
        }
        note.parentNode.replaceChild(was.scope, note);
        clearBusy(was.form);
        sync(doc, was.scope);
        var button = was.form.querySelector('button[type=submit]:not([hidden])');
        if (button) button.focus({preventScroll: true});
        announce((alert.querySelector('p') || alert).textContent.trim());
    }

    // Copies the fresh page's counts and rows into this one. A part that holds the row just
    // acted on (or an Undo still on offer) keeps its content and takes only the new data-*.
    function sync(doc, keep) {
        $$('[data-sync]').forEach(function (el) {
            if (keep === el || keep.contains(el)) return;
            var fresh = doc.querySelector('[data-sync="' + el.getAttribute('data-sync') + '"]');
            if (el.contains(keep) || el.querySelector('.done-note')) {
                if (fresh) {
                    Array.prototype.forEach.call(fresh.attributes, function (a) {
                        if (a.name.indexOf('data-') === 0) el.setAttribute(a.name, a.value);
                    });
                }
                return;
            }
            if (!fresh) {
                el.hidden = true;
                return;
            }
            if (el.tagName === 'SELECT') {
                $$('option', el).forEach(function (option) {
                    var match = $$('option', fresh).filter(function (o) { return o.value === option.value; })[0];
                    if (match) option.textContent = match.textContent;
                });
                return;
            }
            el.parentNode.replaceChild(document.importNode(fresh, true), el);
        });
        document.dispatchEvent(new CustomEvent('portal:synced'));
    }

    // Links that download or leave with consequences ask first too.
    document.addEventListener('click', function (event) {
        var link = event.target.closest && event.target.closest('a[data-confirm]');
        if (link && !window.confirm(link.dataset.confirm)) event.preventDefault();
    });

    // ---- Printing: login cards only, or the whole page with every section open.
    $$('[data-print]').forEach(function (button) {
        button.addEventListener('click', function () {
            document.body.classList.add('printing-cards');
            window.print();
            document.body.classList.remove('printing-cards');
            // Cancelling the print dialog must not switch the leave-page warning off.
        });
    });
    $$('[data-print-page]').forEach(function (button) {
        button.addEventListener('click', function () { window.print(); });
    });
    $$('[data-guard-done]').forEach(function (button) {
        button.addEventListener('click', function () {
            guardOff();
            button.textContent = 'Done';
            button.disabled = true;
        });
    });
    var openedForPrint = [];
    window.addEventListener('beforeprint', function () {
        openedForPrint = $$('details:not([open])');
        openedForPrint.forEach(function (d) { d.open = true; });
    });
    window.addEventListener('afterprint', function () {
        openedForPrint.forEach(function (d) { d.open = false; });
        openedForPrint = [];
    });

    // ---- Tabs (the class page): one section shows at a time. Any link to something inside a
    // hidden section ("3 need help", "Add learners", a map world) switches to that section first.
    // Without the script all sections show, one under the other.
    var tabNav = document.querySelector('.local-nav[data-tabs]');
    if (tabNav) {
        var tabLinks = $$('a[href^="#"]', tabNav);
        var panels = tabLinks.map(function (link) { return document.getElementById(link.getAttribute('href').slice(1)); });
        var panelFor = function (id) {
            var el = id && document.getElementById(id);
            if (!el) return -1;
            for (var i = 0; i < panels.length; i++) if (panels[i] && panels[i].contains(el)) return i;
            return -1;
        };
        var showTab = function (index) {
            panels.forEach(function (panel, i) { if (panel) panel.classList.toggle('is-inactive', i !== index); });
            tabLinks.forEach(function (link, i) {
                link.classList.toggle('is-current', i === index);
                if (i === index) link.setAttribute('aria-current', 'true'); else link.removeAttribute('aria-current');
            });
        };
        tabNav.classList.add('is-tabs');
        // Capture phase: switch before other click handlers scroll to the target.
        document.addEventListener('click', function (event) {
            var link = event.target.closest && event.target.closest('a[href^="#"], [data-open]');
            if (!link) return;
            var id = link.dataset.open || link.getAttribute('href').slice(1);
            var index = panelFor(id);
            if (index < 0) return;
            showTab(index);
            if (tabNav.contains(link)) {
                event.preventDefault();
                if (window.history.replaceState) window.history.replaceState(null, '', window.location.pathname + window.location.search + '#' + id);
                if (tabNav.getBoundingClientRect().top < 0) tabNav.scrollIntoView({block: 'start'});
            }
        }, true);
        window.addEventListener('hashchange', function () {
            var index = panelFor(window.location.hash.slice(1));
            if (index >= 0) showTab(index);
        });
        var startTab = panelFor(window.location.hash.slice(1));
        showTab(startTab >= 0 ? startTab : 0);
    }

    // ---- A link to a collapsed <details> ("Add learners") opens it and moves focus in.
    function openDetails(id) {
        var target = id && document.getElementById(id);
        if (!target || target.tagName !== 'DETAILS') return false;
        target.open = true;
        var field = target.querySelector('textarea, input:not([type=hidden]), select');
        target.scrollIntoView({block: 'start'});
        if (field) field.focus({preventScroll: true});
        return true;
    }
    $$('[data-open]').forEach(function (link) {
        link.addEventListener('click', function (event) {
            if (openDetails(link.dataset.open)) event.preventDefault();
        });
    });
    if (window.location.hash) openDetails(window.location.hash.slice(1));

    // "Show all" for long lists that render their first rows only.
    $$('[data-show-more]').forEach(function (button) {
        button.addEventListener('click', function () {
            var scope = button.closest('section') || document;
            $$('[data-more][hidden]', scope).forEach(function (row) { row.hidden = false; });
            button.parentNode.removeChild(button);
        });
    });

    // ---- Dropdown menus close on a click outside, Escape, or when focus leaves them.
    function closeMenu(menu, focusSummary) {
        menu.removeAttribute('open');
        if (focusSummary) {
            var summary = menu.querySelector('summary');
            if (summary) summary.focus();
        }
    }
    document.addEventListener('click', function (event) {
        $$('details.menu[open]').forEach(function (menu) {
            if (!menu.contains(event.target)) closeMenu(menu, false);
        });
    });
    document.addEventListener('keydown', function (event) {
        if (event.key !== 'Escape') return;
        $$('details.menu[open]').forEach(function (menu) { closeMenu(menu, true); });
    });
    $$('details.menu').forEach(function (menu) {
        menu.addEventListener('focusout', function (event) {
            if (menu.open && event.relatedTarget && !menu.contains(event.relatedTarget)) closeMenu(menu, false);
        });
    });

    // ---- Sticky in-page navigation: mark the section in view (the last one at the bottom).
    var localLinks = $$('.local-nav:not([data-tabs]) a[href^="#"]');
    if (localLinks.length) {
        var sections = localLinks.map(function (link) { return document.getElementById(link.getAttribute('href').slice(1)); });
        var mark = function () {
            var current = 0;
            sections.forEach(function (section, i) {
                if (section && section.getBoundingClientRect().top <= window.innerHeight * 0.3) current = i;
            });
            if (window.innerHeight + window.scrollY >= document.documentElement.scrollHeight - 4) current = sections.length - 1;
            localLinks.forEach(function (link, i) {
                link.classList.toggle('is-current', i === current);
                if (i === current) link.setAttribute('aria-current', 'location');
                else link.removeAttribute('aria-current');
            });
        };
        var ticking = false;
        window.addEventListener('scroll', function () {
            if (ticking) return;
            ticking = true;
            window.requestAnimationFrame(function () { ticking = false; mark(); });
        }, {passive: true});
        mark();
    }

    // ---- The play schedule's day strip follows the time fields as they change.
    var day = document.querySelector('[data-day-strip]');
    if (day) {
        var minutes = function (id) {
            var input = document.getElementById(id);
            if (!input || !/^\d{2}:\d{2}/.test(input.value)) return null;
            return parseInt(input.value.slice(0, 2), 10) * 60 + parseInt(input.value.slice(3, 5), 10);
        };
        var place = function (selector, from, to) {
            var span = day.querySelector(selector);
            var a = minutes(from);
            var b = minutes(to);
            if (!span) return;
            if (a === null || b === null || b <= a) {
                span.hidden = true;
                return;
            }
            span.hidden = false;
            span.style.left = (100 * a / 1440) + '%';
            span.style.width = (100 * (b - a) / 1440) + '%';
        };
        var redraw = function () {
            place('.awake', 'day_start', 'day_end');
            place('.after', 'after_school_start', 'after_school_end');
            place('.class', 'class_start', 'class_end');
        };
        $$('input[type=time]').forEach(function (input) { input.addEventListener('input', redraw); });
    }

    // ---- Phones: the admin links fold behind Menu.
    var toggle = document.querySelector('[data-nav-toggle]');
    var folded = toggle && document.getElementById(toggle.getAttribute('aria-controls'));
    if (folded) {
        document.documentElement.classList.add('has-nav-toggle');
        toggle.hidden = false;
        var setOpen = function (open) {
            toggle.setAttribute('aria-expanded', open ? 'true' : 'false');
            folded.classList.toggle('is-open', open);
        };
        toggle.addEventListener('click', function () { setOpen(toggle.getAttribute('aria-expanded') !== 'true'); });
        folded.addEventListener('keydown', function (event) {
            if (event.key === 'Escape' && toggle.getAttribute('aria-expanded') === 'true') {
                setOpen(false);
                toggle.focus();
            }
        });
    }

    // ---- Step-by-step forms (Add a book, Upload a video): one step at a time, Next checks the
    // step's fields first. After a server error it opens the first step with an error.
    // It's all one form: every step is sent on Save, hidden or not.
    $$('form[data-wizard]').forEach(function (form) {
        var steps = $$('.step', form);
        var buttons = $$('[data-step-go]', form);
        var list = form.querySelector('[data-steps]');
        if (!steps.length || !list) return;
        var current = 0;
        var fieldsOf = function (step) { return $$('input, select, textarea', step).filter(function (f) { return !f.closest('.is-spare'); }); };
        var go = function (index, focus) {
            current = Math.max(0, Math.min(steps.length - 1, index));
            steps.forEach(function (step, i) { step.classList.toggle('is-inactive', i !== current); });
            buttons.forEach(function (button, i) {
                if (i === current) button.setAttribute('aria-current', 'step'); else button.removeAttribute('aria-current');
            });
            form.classList.toggle('is-first', current === 0);
            form.classList.toggle('is-last', current === steps.length - 1);
            if (focus) {
                var heading = steps[current].querySelector('h2');
                list.scrollIntoView({block: 'start'});
                if (heading) heading.focus({preventScroll: true});
            }
        };
        var stepOf = function (el) {
            for (var i = 0; i < steps.length; i++) if (steps[i].contains(el)) return i;
            return -1;
        };
        var stepOk = function (index) {
            // A page script can refuse the step too (Add a book: no pages yet).
            var check = new CustomEvent('wizard:check', {bubbles: true, cancelable: true});
            if (!steps[index].dispatchEvent(check)) return false;
            var bad = fieldsOf(steps[index]).filter(function (f) { return f.willValidate && !f.checkValidity(); })[0];
            if (bad) { bad.reportValidity(); return false; }
            return true;
        };
        form.classList.add('is-stepped');
        list.hidden = false;
        buttons.forEach(function (button, i) {
            button.addEventListener('click', function () {
                if (i > current && !stepOk(current)) return;
                if (i > current) buttons[current].classList.add('is-done');
                go(i, true);
            });
        });
        form.querySelector('[data-step-next]').addEventListener('click', function () {
            if (!stepOk(current)) return;
            buttons[current].classList.add('is-done');
            buttons[current].classList.remove('has-error');
            go(current + 1, true);
        });
        form.querySelector('[data-step-back]').addEventListener('click', function () { go(current - 1, true); });
        // Save with a missing field in another step: show that step so the browser can point at it.
        form.addEventListener('invalid', function (event) {
            var index = stepOf(event.target);
            if (index >= 0 && index !== current) go(index, false);
        }, true);

        // Book pages: spare pages wait behind "Add a page".
        var add = form.querySelector('[data-add-page]');
        if (add) {
            var spare = function () { return $$('.page-box.is-spare', form); };
            add.hidden = spare().length === 0;
            add.addEventListener('click', function () {
                var next = spare()[0];
                if (!next) return;
                next.classList.remove('is-spare');
                add.hidden = spare().length === 0;
                var text = next.querySelector('textarea');
                if (text) text.focus();
            });
        }

        // The small tablet preview beside each book page.
        $$('[data-page]', form).forEach(function (page) {
            var box = page.querySelector('[data-preview]');
            if (!box) return;
            var text = page.querySelector('[data-preview-text]');
            var scene = page.querySelector('[data-preview-scene]');
            var image = page.querySelector('[data-preview-image]');
            var objectUrl = null;
            if (box.dataset.image) box.style.backgroundImage = 'url("' + box.dataset.image + '")';
            if (text) text.addEventListener('input', function () { box.querySelector('p').textContent = text.value; });
            if (scene) scene.addEventListener('change', function () { box.querySelector('.scene').textContent = scene.options[scene.selectedIndex].text; });
            if (image) image.addEventListener('change', function () {
                if (objectUrl) URL.revokeObjectURL(objectUrl);
                objectUrl = image.files && image.files[0] ? URL.createObjectURL(image.files[0]) : null;
                box.style.backgroundImage = objectUrl ? 'url("' + objectUrl + '")' : (box.dataset.image ? 'url("' + box.dataset.image + '")' : '');
            });
        });

        // Start on the first step that has a server error, and mark every step that has one.
        var first = -1;
        steps.forEach(function (step, i) {
            if (step.querySelector('.field-error, [aria-invalid="true"]')) {
                buttons[i].classList.add('has-error');
                if (first < 0) first = i;
            }
        });
        go(first >= 0 ? first : 0, false);
    });

    // ---- Sign-in: focus the first field with a mouse; on a phone the keyboard would cover the page.
    var first = document.querySelector('[data-autofocus]');
    if (first && window.matchMedia && window.matchMedia('(pointer: fine)').matches) first.focus();

    // ---- Learner list: search, show and sort without a page load.
    var roster = document.querySelector('table[data-roster]');
    if (!roster) return;
    var body = roster.tBodies[0];
    var rows = Array.prototype.slice.call(body.rows);
    var toolbar = document.querySelector('[data-roster-toolbar]');
    var search = document.querySelector('[data-roster-search]');
    var show = document.querySelector('[data-roster-show]');
    var sort = document.querySelector('[data-roster-sort]');
    var count = document.querySelector('[data-roster-count]');
    var empty = document.querySelector('[data-roster-empty]');
    var clears = $$('[data-roster-clear]');
    var navCount = document.querySelector('[data-roster-navcount]');
    if (toolbar) toolbar.hidden = false;

    function matches(row, filter) {
        var d = row.dataset;
        if (filter === 'help') return d.help === '1';
        if (filter === 'unplayed') return d.played === '0';
        if (filter === 'noconsent') return d.consent === '0';
        if (filter.indexOf('level:') === 0) return d.level === filter.slice(6);
        if (filter.indexOf('skill:') === 0) return (' ' + d.helpSkills + ' ').indexOf(' ' + filter.slice(6) + ' ') !== -1;
        return true;
    }

    var sorters = {
        name: function (a, b) { return a.dataset.name.localeCompare(b.dataset.name); },
        need: function (a, b) { return (b.dataset.severity - a.dataset.severity) || sorters.name(a, b); },
        level: function (a, b) { return (a.dataset.level - b.dataset.level) || sorters.name(a, b); },
        // Playing now first, then the most recent; never played last.
        last: function (a, b) { return (b.dataset.last - a.dataset.last) || sorters.name(a, b); },
    };

    function apply(updateUrl) {
        var q = (search && search.value || '').trim().toLowerCase();
        var filter = show ? show.value : 'all';
        var order = sort ? sort.value : 'name';
        var visible = 0;
        rows.sort(sorters[order] || sorters.name).forEach(function (row) {
            var ok = matches(row, filter) && (!q || row.dataset.name.indexOf(q) !== -1);
            row.classList.toggle('is-hidden', !ok);
            if (ok) visible++;
            body.appendChild(row);
        });
        var filtered = filter !== 'all' || q !== '';
        if (count) count.textContent = !filtered ? 'Showing all ' + rows.length : 'Showing ' + visible + ' of ' + rows.length;
        if (navCount) navCount.textContent = !filtered ? rows.length : visible + '/' + rows.length;
        if (empty) empty.hidden = visible !== 0;
        roster.hidden = visible === 0;
        clears.forEach(function (button) { button.hidden = !filtered; });
        if (updateUrl && window.history.replaceState) {
            var params = new URLSearchParams(window.location.search);
            if (filter !== 'all') params.set('show', filter); else params.delete('show');
            if (order !== 'name') params.set('sort', order); else params.delete('sort');
            if (q) params.set('q', q); else params.delete('q');
            var query = params.toString();
            window.history.replaceState(null, '', window.location.pathname + (query ? '?' + query : '') + window.location.hash);
        }
    }

    function hasOption(select, value) {
        return Array.prototype.some.call(select.options, function (o) { return o.value === value; });
    }

    var params = new URLSearchParams(window.location.search);
    if (show && params.get('show') && hasOption(show, params.get('show'))) show.value = params.get('show');
    if (sort && params.get('sort') && hasOption(sort, params.get('sort'))) sort.value = params.get('sort');
    if (search && params.get('q')) search.value = params.get('q');

    [search, show, sort].forEach(function (control) {
        if (!control) return;
        control.addEventListener(control === search ? 'input' : 'change', function () { apply(true); });
    });
    clears.forEach(function (button) {
        button.addEventListener('click', function () {
            if (search) search.value = '';
            if (show) show.value = 'all';
            apply(true);
            if (search) search.focus();
        });
    });

    // Links elsewhere on the page ("3 need help", a map world) filter the list. Delegated,
    // because an in-place action can replace the summary that holds some of them.
    document.addEventListener('click', function (event) {
        var link = event.target.closest && event.target.closest('[data-roster-filter]');
        if (!link || !show || !hasOption(show, link.dataset.rosterFilter)) return;
        event.preventDefault();
        show.value = link.dataset.rosterFilter;
        if (search) search.value = '';
        apply(true);
        var target = document.getElementById('learners');
        if (target) {
            target.scrollIntoView({block: 'start'});
            show.focus({preventScroll: true});
        }
    });

    // An in-place action replaced some rows: filter and sort the new ones.
    document.addEventListener('portal:synced', function () {
        rows = Array.prototype.slice.call(body.rows);
        apply(false);
    });

    apply(false);
})();
