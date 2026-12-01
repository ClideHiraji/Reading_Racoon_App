// Add a book: turns a PDF (a file, or a link the server downloads for us) into page pictures
// in the teacher's browser with PDF.js, so the server needs no PDF software.
// Each page becomes pages[i][image_data] (a JPEG data URL) and pages[i][text] (its words, if
// the PDF has a text layer). Debug: open the console; a failed page logs its number.
import * as pdfjs from './vendor/pdfjs/pdf.min.js';

pdfjs.GlobalWorkerOptions.workerSrc = new URL('./vendor/pdfjs/pdf.worker.min.js', import.meta.url).href;

const form = document.querySelector('form[data-book-form]');
if (form) {
    const $ = (s) => form.querySelector(s);
    const $$ = (s) => Array.from(form.querySelectorAll(s));
    const maxPages = parseInt(form.dataset.maxPages, 10) || 40;
    const maxBytes = (parseInt(form.dataset.maxImageKb, 10) || 2048) * 1024;
    const PAGE_WIDTH = 1000;   // pixels wide: sharp on a tablet, small enough to sync

    const picture = $('[data-pages="picture"]');
    const typed = $('[data-pages="typed"]');
    const thumbs = $('[data-thumbs]');
    const status = $('[data-import-status]');
    const errorBox = $('[data-import-error]');
    let way = ($$('[data-way][aria-pressed="true"]')[0] || {dataset: {way: 'pdf'}}).dataset.way;

    // ---- How the book comes in: PDF, link or typed. Only one set of page fields is sent.
    function setWay(next) {
        way = next;
        $$('[data-way]').forEach((b) => b.setAttribute('aria-pressed', b.dataset.way === way ? 'true' : 'false'));
        $$('[data-way-panel]').forEach((p) => { p.hidden = p.dataset.wayPanel !== way; });
        usePictures(way !== 'type');
        errorBox.hidden = true;
    }
    function usePictures(on) {
        picture.hidden = !on;
        typed.hidden = on;
        picture.querySelectorAll('input').forEach((i) => { i.disabled = !on; });
        $$('fieldset[data-page]').forEach((f) => { f.disabled = on; });
        $('[data-full-pages]').value = on ? '1' : '0';
        $$('[data-typed-only]').forEach((el) => { el.hidden = on; });
    }
    $('[data-ways]').hidden = false;
    $$('[data-way]').forEach((b) => b.addEventListener('click', () => setWay(b.dataset.way)));
    setWay(way);

    // ---- A PDF from the computer: the button or a drop.
    const fileInput = $('[data-pdf-file]');
    fileInput.addEventListener('change', () => {
        if (fileInput.files[0]) readFile(fileInput.files[0]);
    });
    const drop = $('[data-drop]');
    ['dragenter', 'dragover'].forEach((t) => drop.addEventListener(t, (e) => { e.preventDefault(); drop.classList.add('is-over'); }));
    ['dragleave', 'drop'].forEach((t) => drop.addEventListener(t, () => drop.classList.remove('is-over')));
    drop.addEventListener('drop', (e) => {
        e.preventDefault();
        const file = e.dataTransfer.files[0];
        if (file) readFile(file);
    });
    async function readFile(file) {
        if (!/\.pdf$/i.test(file.name) && file.type !== 'application/pdf') {
            return fail('That file is not a PDF.');
        }
        if (file.size > 30 * 1024 * 1024) return fail('That PDF is bigger than 30 MB.');
        await importPdf(await file.arrayBuffer(), {from: file.name});
    }

    // ---- A link: the server downloads it (browsers can't fetch other sites' files).
    const linkInput = $('[data-pdf-link]');
    $('[data-pdf-fetch]').addEventListener('click', getLink);
    linkInput.addEventListener('keydown', (e) => { if (e.key === 'Enter') { e.preventDefault(); getLink(); } });
    async function getLink() {
        const url = linkInput.value.trim();
        if (!/^https?:\/\//i.test(url)) return fail('Paste a full link that starts with https://');
        showStatus('Downloading the book…', 'From ' + url, 0.05);
        const body = new FormData();
        body.append('url', url);
        body.append('_token', form.querySelector('input[name="_token"]').value);
        let res;
        try {
            res = await fetch(form.dataset.fetchUrl, {method: 'POST', body, credentials: 'same-origin', headers: {Accept: 'application/json'}});
        } catch (e) {
            return fail("We couldn't reach the server. Check the internet and try again.");
        }
        if (!res.ok) {
            const data = await res.json().catch(() => ({}));
            return fail(data.message || "We couldn't download that link. Download the PDF and upload it instead.");
        }
        await importPdf(await res.arrayBuffer(), {from: url, url});
    }

    // ---- Turn every page into a picture, and read its words and the book's details.
    async function importPdf(data, source) {
        errorBox.hidden = true;
        showStatus('Reading the book…', 'Opening the file', 0.05);
        let doc;
        try {
            doc = await pdfjs.getDocument({data, isEvalSupported: false}).promise;
        } catch (e) {
            return fail("That PDF couldn't be opened. It may be damaged or locked with a password.");
        }
        const count = Math.min(doc.numPages, maxPages);
        const pages = [];
        let allText = '';
        for (let n = 1; n <= count; n++) {
            showStatus('Reading the book…', `Turning page ${n} of ${count} into a picture`, n / (count + 1));
            try {
                const page = await doc.getPage(n);
                const base = page.getViewport({scale: 1});
                const viewport = page.getViewport({scale: PAGE_WIDTH / base.width});
                const canvas = document.createElement('canvas');
                canvas.width = Math.round(viewport.width);
                canvas.height = Math.round(viewport.height);
                const ctx = canvas.getContext('2d');
                ctx.fillStyle = '#fff';
                ctx.fillRect(0, 0, canvas.width, canvas.height);
                await page.render({canvasContext: ctx, viewport}).promise;
                const text = (await page.getTextContent()).items.map((i) => i.str).join(' ').replace(/\s+/g, ' ').trim();
                allText += ' ' + text;
                pages.push({image: jpeg(canvas), text: text.slice(0, 400)});
                page.cleanup();
            } catch (e) {
                console.warn('Page', n, 'failed', e);
            }
        }
        if (!pages.length) return fail('No pages could be read from that PDF.');
        const info = (await doc.getMetadata().catch(() => ({}))).info || {};
        showThumbs(pages, doc.numPages > count ? doc.numPages : 0);
        fillDetails(info, allText, source, pages);
        status.hidden = true;
    }

    // A JPEG under the page size limit (quality steps down for very busy pages).
    function jpeg(canvas) {
        let url = '';
        for (const q of [0.82, 0.7, 0.58, 0.45]) {
            url = canvas.toDataURL('image/jpeg', q);
            if (url.length * 0.75 < maxBytes) break;
        }
        return url;
    }

    function showThumbs(pages, skipped) {
        thumbs.innerHTML = '';
        pages.forEach((p, i) => {
            const li = document.createElement('li');
            li.className = 'thumb';
            li.dataset.thumb = '';
            const img = document.createElement('img');
            img.src = p.image;
            img.alt = 'Page ' + (i + 1);
            li.append(img, hidden(`pages[${i}][image_data]`, p.image), hidden(`pages[${i}][text]`, p.text));
            const n = document.createElement('span');
            n.className = 'thumb-n';
            n.textContent = i === 0 ? 'Cover' : 'Page ' + (i + 1);
            const x = document.createElement('button');
            x.type = 'button';
            x.className = 'thumb-x';
            x.dataset.thumbDrop = '';
            x.setAttribute('aria-label', 'Drop page ' + (i + 1));
            x.textContent = '✕';
            li.append(n, x);
            thumbs.appendChild(li);
        });
        usePictures(true);
        const found = $('[data-found]');
        found.hidden = false;
        $('[data-found-text]').textContent = `We found ${pages.length} ${pages.length === 1 ? 'page' : 'pages'}. Tap ✕ to drop one (the publisher's back page, for example).`
            + (skipped ? ` The PDF has ${skipped} pages; only the first ${maxPages} fit.` : '');
    }
    function hidden(name, value) {
        const i = document.createElement('input');
        i.type = 'hidden';
        i.name = name;
        i.value = value;
        return i;
    }
    thumbs.addEventListener('click', (e) => {
        const x = e.target.closest('[data-thumb-drop]');
        if (!x) return;
        x.closest('[data-thumb]').remove();
        const left = thumbs.children.length;
        $('[data-found-text]').textContent = `${left} ${left === 1 ? 'page' : 'pages'} left.`;
    });

    // ---- The book's details, read from the PDF. Only empty fields are filled.
    function fillDetails(info, text, source, pages) {
        const set = (name, value) => {
            const el = form.querySelector(`[name="${name}"]`);
            if (el && value && !el.value.trim()) el.value = value;
        };
        const firstLine = (pages[0].text || '').split(/\s{2,}|\. /)[0].slice(0, 80);
        const title = clean(info.Title) || firstLine || (source.from || '').replace(/\.pdf$/i, '').replace(/[-_]+/g, ' ');
        const author = clean(info.Author);
        const licence = findLicence(text);
        const publisher = /pratham|storyweaver/i.test(text) ? 'Pratham Books, StoryWeaver'
            : /let'?s read/i.test(text) ? "Let's Read Asia" : '';
        set('title', title);
        if (licence) {
            const select = form.querySelector('[name="licence"]');
            if (!select.value && Array.from(select.options).some((o) => o.value === licence)) select.value = licence;
        }
        set('credit', [title + (author ? ' by ' + author : ''), publisher, licence].filter(Boolean).join(', '));
        const found = (text.match(/(https?:\/\/)?(www\.)?(storyweaver\.org\.in|letsreadasia\.org|reader\.letsreadasia\.org)[^\s)]*/i) || [])[0];
        set('source_url', source.url || (found ? (/^https?:/i.test(found) ? found : 'https://' + found) : ''));
        // The story's own pages, not the publisher's page at the end (often English).
        const language = guessLanguage(pages.slice(0, Math.max(1, pages.length - 2)).map((p) => p.text).join(' '));
        if (language) form.querySelector('[name="language"]').value = language;
        const hint = form.querySelector('[data-about-hint]');
        if (hint) hint.textContent = 'Filled in from the book where we could. Check it: the children see the credit line.';
    }
    function clean(s) {
        s = (s || '').trim();
        return /^(untitled|microsoft word|document\d*)/i.test(s) ? '' : s;
    }
    function findLicence(text) {
        const t = text.replace(/\s+/g, ' ');
        const version = /4\.0/.test(t) ? '4.0' : (/3\.0/.test(t) ? '3.0' : '4.0');
        if (/CC0|public domain dedication/i.test(t)) return 'CC0 1.0';
        if (/BY[- ]NC[- ]SA|NonCommercial-ShareAlike/i.test(t)) return 'CC BY-NC-SA 4.0';
        if (/BY[- ]NC\b|Attribution-NonCommercial/i.test(t)) return 'CC BY-NC 4.0';
        if (/BY[- ]SA\b|Attribution-ShareAlike/i.test(t)) return 'CC BY-SA 4.0';
        if (/CC[- ]BY\b|Creative Commons Attribution/i.test(t)) return 'CC BY ' + version;
        return '';
    }
    // Rough: counts a few common words. Words Filipino and Bisaya share count for both;
    // a tie between them stays Filipino.
    function guessLanguage(text) {
        const words = text.toLowerCase().match(/[a-zñ']+/g) || [];
        const score = {en: 0, fil: 0, bis: 0};
        const marks = {
            en: ['the', 'and', 'is', 'was', 'he', 'she', 'it', 'to', 'of'],
            fil: ['ng', 'ay', 'at', 'hindi', 'dito', 'kami', 'masaya', 'ako'],
            bis: ['ug', 'nga', 'kay', 'dili', 'kini', 'didto', 'ako', 'lipay'],
            both: ['ang', 'sa', 'si', 'ni', 'mga', 'siya', 'may'],
        };
        for (const w of words) {
            for (const k of ['en', 'fil', 'bis']) if (marks[k].includes(w)) score[k]++;
            if (marks.both.includes(w)) { score.fil++; score.bis++; }
        }
        const best = ['fil', 'bis', 'en'].sort((a, b) => score[b] - score[a])[0];
        return score[best] >= 3 ? best : '';
    }

    function showStatus(title, step, part) {
        status.hidden = false;
        status.querySelector('[data-import-title]').textContent = title;
        status.querySelector('[data-import-step]').textContent = step;
        status.querySelector('[data-import-bar]').style.width = Math.round(part * 100) + '%';
    }
    function fail(message) {
        status.hidden = true;
        errorBox.textContent = message;
        errorBox.hidden = false;
    }

    // ---- Next on step 1 needs at least one page.
    form.addEventListener('wizard:check', (e) => {
        if (e.target.dataset.stepCheck !== 'pages') return;
        const hasPictures = !picture.hidden && thumbs.children.length > 0;
        const hasTyped = !typed.hidden && $$('fieldset[data-page] textarea').some((t) => t.value.trim())
            || !typed.hidden && $$('fieldset[data-page] input[type=file]').some((f) => f.files.length);
        if (!hasPictures && !hasTyped) {
            e.preventDefault();
            fail(way === 'type' ? 'Type the words of at least one page.' : 'Choose the PDF first (or paste its link).');
        }
    });

    // ---- Questions are optional: switched off, they are not sent.
    const toggle = $('[data-questions-toggle]');
    const questions = $('[data-questions]');
    const syncQuestions = () => {
        questions.hidden = !toggle.checked;
        questions.querySelectorAll('input').forEach((i) => { i.disabled = !toggle.checked; });
    };
    toggle.addEventListener('change', syncQuestions);
    syncQuestions();
}
