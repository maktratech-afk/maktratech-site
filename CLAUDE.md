# Maktra Tech (maktratech.com) - project guide for Claude

Learning site for Microsoft Fabric, Power BI and interview practice. Owner: Anil (Senior Data Engineer, Singapore). Brand line in header: "Maktra Tech by MAK". Do not put the owner's employers or schools on the site; countries worked in are fine.

## Hosting
- GitHub Pages, repo maktratech-afk/maktratech-site, branch main, root. Custom domain maktratech.com, HTTPS enforced.
- Static site, no build step. Every commit to main deploys in about 1 to 2 minutes (sometimes slower).
- DNS is at Hostinger: A records to GitHub Pages, www CNAME, and a Google TXT record for Search Console. Do not remove the TXT record.
- Search Console property: sc-domain:maktratech.com. Sitemap: /sitemap.xml (homepage only, because routes use #).

## Files
- index.html: thin shell (SEO tags, header, footer, loads style.css, data.js, app.js). Script and CSS links carry a ?v=N cache-buster. **Bump N whenever you change style.css, data.js or app.js**, otherwise visitors see stale files.
- style.css: all styling. Tokens: --accent #0B00E4, Inter font, JetBrains Mono, Caveat accent word.
- data.js: window.MT_TRACKS = tracks > sections > lessons. A lesson is [title, legacyId?]. Lesson id = legacyId or slug(title). Section keys: t (title), lv (level), c (cert tag, optional), d (description), l (lessons).
- app.js: hash router (#/, #/fabric, #/powerbi, #/interview, #/notes, #/about, #/post/<id>), markdown renderer, lesson page, progress (localStorage key mt-done).
- lessons/<slug>.md: one file per lesson. If the file loads, the lesson is "published"; a 404 shows "Coming soon".
- posts.html: the 6 legacy posts as JSON (noindex).
- img/: images (about photo expected at img/anil.jpg).

## Lesson file format
Front matter then markdown:

    ---
    title: Lesson title
    tag: Fabric
    date: 2026-12-07
    summary: One sentence.
    ---

Supported markdown: ## and ### headings (build the TOC), lists, **bold**, inline code, links (https or #/ only), tables, fenced code with language label (gets a Copy button), ![alt](img/file.png) figures, callouts written as "> Note: ...", "> Tip: ...", "> Warning: ...", "> Important: ...", "> Interview: ...", and collapsible Q&A:

    ??? Question text
    Answer text
    ???

Slug = lowercase title, non-alphanumerics to hyphens. The file name must match the slug of the title in data.js.

## Roadmap
1. Write Fabric lessons for all 12 Fabric sections (about 70 lessons), with screenshots/diagrams. Real Fabric screenshots must come from the owner's own workspace (Microsoft images are copyrighted); otherwise build diagrams or SVG illustrations.
2. Then Power BI lessons, then interview practice scenarios (use ??? blocks).
3. Ideas: real per-lesson URLs for SEO, contact link, About photo.
- The 6 starter posts are drafts and need fact-checking.

## Editing gotchas
- gh CLI is not authenticated; edits were made through the GitHub web editor in a browser. In that editor use document.execCommand('insertText') on .cm-content, then click "Commit changes".
- raw.githubusercontent.com is cached for several minutes. Do not rebuild a file from a raw copy you just changed; read from the editor itself or wait.
- After committing, wait for the deploy, then reload with a ?v=N query before checking.
- The claude.ai artifact "Data Engineering Notes" is an old copy, not the live site.
