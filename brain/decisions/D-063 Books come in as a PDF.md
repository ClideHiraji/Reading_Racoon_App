---
type: decision
status: accepted
date: 2026-12-01
issue: 52
graphify: submitted
tags: [decision, library, teacher-dashboard, game]
---

# D-063 Books come in as a PDF

**Decision:** Teachers add a Library book by uploading its PDF or pasting a link to the PDF. Typing it page by page stays as the third choice. Questions after the story are optional. In the game, a PDF book reads like a printed book. The user approved this from a clickable preview.
- **Teacher site (Add a book, 4 steps):**
  - Step 1, the book: the teacher's browser reads the PDF with PDF.js (self-hosted in `public/js/vendor/pdfjs/`) and turns each page into a 1000 px JPEG plus its words, then shows thumbnails with ✕ to drop a page.
  - Step 2, about the book: the title, credit, licence, source link and language are filled in from the PDF where they can be.
  - Step 3, questions: an on/off switch, off by default.
  - Step 4, sections: "Save as draft" or "Save and publish".
- **Links:** `POST /teacher/content/books/fetch-pdf` downloads the PDF on the server (`App\Support\PdfFetch`) and hands it to the browser. It only reaches public addresses, follows at most 3 redirects (each checked the same way) and stops at 30 MB. A book's web page (not its PDF) gets a message saying to download the PDF.
- **Server:** each page picture arrives as a data URL (`pages[i][image_data]`) and is checked to be a real JPEG or PNG within 2 MB. The book body gets `full_pages: true`, and up to 40 pages are allowed (it was 12). The manifest passes `full_pages` on to the game.
- **Game:** `scenes/library/book_pages.gd` (BookPages) shows one page at a time on a phone, and on a laptop the cover first, then two pages side by side with the arrows beside the book. Children zoom with a pinch, the mouse wheel, a double tap or the − / + buttons, drag a zoomed page around, and swipe to turn. With no questions, the book ends with its reward.

**Why**
- Copying a book page by page was too much work for teachers, and openly licensed books already come as PDFs (StoryWeaver, Let's Read).
- Reading the PDF in the browser means the server needs no PDF software (there's no GD, Poppler or Ghostscript on the laptop, and the host is unknown). Sending the pictures as text dodges PHP's 20-file upload limit.

**Consequences**
- The PDF's words are baked into its pictures, so Racoon can't read a PDF book aloud. The text pulled out of the PDF is saved with each page for later.
- StoryWeaver and Let's Read web page links don't work; the teacher downloads the PDF from those sites first.
- The upload is about 150–400 KB per page (up to roughly 16 MB for 40 pages), which fits `post_max_size` 64M here. Check the live server's `post_max_size` too.

**Rejected:**
- Turning the PDF into pages on the server, because the host needs Poppler or Ghostscript.
- Uploading each page as a separate file, because of PHP's `max_file_uploads` limit of 20.
- Reading a book's web page by scraping it, because that's unreliable and might break the sites' terms.

Details: [[10-open-issues]] (issue 52), [[D-062 Teacher site redesign]]
