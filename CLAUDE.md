# Maktra Tech (maktratech.com) - project guide for Claude

Learning site for Microsoft Fabric, Power BI and interview practice. Owner: Anil (Senior Data Engineer, Singapore). Brand line in header: "Maktra Tech by MAK". Do not put the owner's employers or schools on the site; countries worked in are fine.

## Hosting
- GitHub Pages, repo maktratech-afk/maktratech-site, branch main, root. Custom domain maktratech.com, HTTPS enforced. Domain is paid at Hostinger until 27 Sep 2027 (a reminder is scheduled for 27 Aug 2027).
- Static site, no build step. Every commit to main deploys in about 1 to 2 minutes.
- A .nojekyll file must stay in the repo root. Without it Jekyll breaks the build on {{ ... }} text inside the .md lessons.
- DNS is at Hostinger: A records to GitHub Pages, www CNAME, and a Google TXT record for Search Console. Do not remove the TXT record.
- Search Console property: sc-domain:maktratech.com. Sitemap: /sitemap.xml (homepage only, because routes use #).

## Files
- index.html: thin shell (SEO tags, header, footer, loads style.css, data.js, app.js). Script and CSS links carry a ?v=N cache-buster (now v=7). Bump N whenever you change style.css, data.js or app.js.
- style.css: all styling. Tokens: --accent #0B00E4, Inter font, JetBrains Mono, Caveat accent word.
- data.js: window.MT_TRACKS = tracks > sections > lessons. Section keys: t (title), lv (level), c (cert tag, optional), d (description), l (lessons). A lesson is [title, legacyId?]. Lesson id = legacyId or slug(title).
- app.js: hash router (#/, #/fabric, #/powerbi, #/interview, #/notes, #/about, #/post/<id>), markdown renderer, lesson page, progress (localStorage key mt-done).
- lessons/<id>.md: one file per lesson (about 150). If the file loads, the lesson is published; a 404 shows "Coming soon".
- img/: images. anil.jpg = About photo. b-*.png = diagrams drawn with Python/PIL. h-*.png = hero illustrations drawn with Python/PIL (a lesson shows a hero at the top; a missing image is hidden). Project diagrams are az-*.png etc.
- project/: downloadable project files (zip, sql, py). Lessons link to https://maktratech.com/project/<file>. banking_source_data.zip is on Google Drive (link is in proj-00-overview and proj-03-data-sources).
- posts.html: the 6 legacy posts as JSON (noindex). Drafts, not fact-checked.

## Tracks and content
- Fabric track (12 sections), Power BI track (7 sections), Interview track. All titles currently have a lesson file.
- Interview track also holds three projects: Retail Banking on Fabric (proj-00..15), Insurance Claims on Azure (az-00..21), Streaming and Orchestration with Kafka and Airflow (kf-00..08), then scenario questions (18 lessons, tag Interview).
- Beginner lessons (Fabric and Power BI) follow one layout: Before you start, idea in plain words, numbered steps, Words you will hear, Where you use this in the projects, Check yourself (??? Q&A). Very simple English, short sentences.
- Duplicate id on purpose: deployment-pipelines is used by both the Fabric and Power BI tracks (one file).
- Menu names in Fabric and Power BI change often. Lessons carry a short note about that. Code in lessons was not run in a live tenant.

## Lesson file format
Front matter then markdown:

    ---
    title: Lesson title
    tag: Fabric
    date: 2026-12-07
    summary: One sentence.
    ---

Supported markdown: ## and ### headings only (#### is NOT supported), lists, **bold**, inline code, links (https or #/ only), tables, fenced code with a language label (Copy button), ![alt](img/file.png) figures (lazy-loaded, hidden if missing), callouts "> Note:", "> Tip:", "> Warning:", "> Important:", "> Interview:", and collapsible Q&A:

    ??? Question text
    Answer text
    ???

Slug = lowercase title, non-alphanumerics to hyphens, trimmed. The file name must equal the slug of the title in data.js (or the legacy id).

## Uploading and editing (important)
- gh CLI is not authenticated. Claude cannot upload binary files. Workflow: Claude builds a zip with lessons/ and img/ folders; the owner unzips it and drags the FOLDERS (not the files inside) into the GitHub "Add file > Upload files" page, then clicks Commit changes. Dragging loose files puts them in the repo root by mistake.
- Small text edits: use the GitHub web editor in the browser. Use document.execCommand("selectAll") then execCommand("insertText") on .cm-content, then click "Commit changes" twice (second is the dialog; choose "Commit directly to the main branch").
- Deleting a file: open /delete/main/<file>, click Commit changes, choose "Commit directly to the main branch", confirm.
- raw.githubusercontent.com is cached for several minutes. After committing, wait for the deploy, then check with ?v=N or a cache-busting query.
- Verify after every upload: fetch every lesson id from MT_TRACKS and every img/ path used in the lessons; all must return 200.

## Roadmap / open items
- Real screenshots from the owner's own tenant (Microsoft images are copyrighted). Current pictures are diagrams and simple illustrations.
- Owner may send his own Fabric and Power BI section list; the current order is Claude's proposal.
- Per-lesson URLs for SEO (hash routes mean only the homepage is indexable). Contact link.
- Fact-check the 6 legacy posts. Re-check fast-changing facts (Direct Lake fallback, throttling stages, OneLake security, AI functions, exam outlines) against Microsoft Learn.
- The claude.ai artifact "Data Engineering Notes" is an old copy, not the live site.
