# Juan Vásquez - Personal Website

Personal academic website built with a monospace design aesthetic, deployed by hand to Cloudflare Pages.

**Live Site:** https://juan-vasquez.com (`www` 301-redirects here)

## Project Structure

This repository uses a content-first organization that separates editable source files from infrastructure and generated output:

```
my_site/
├── data/                # every word on the generated pages — edit these
│   ├── cv.yaml          # facts: jobs, education, publications, teaching, talks, skills, and both cvs' layout
│   ├── home.yaml        # the homepage's own prose: intro, contact, researchers, software
│   └── site.yaml        # contact details, paths, labels, link previews, the privacy note
├── templates/           # jinja templates: home.html, cv.html, social.html (link-preview tags)
├── scripts/
│   └── build_pages.py   # renders data/ through templates/ into build/
│
├── content/             # hand-written files copied as they are
│   ├── 404.html
│   ├── robots.txt
│   ├── _redirects       # 301s from old dated CV PDF URLs to the current PDFs
│   └── admin/           # the analytics dashboard
│
├── assets/
│   ├── styles/          # reset.css, index.css (homepage), cv.css (cvs), fonts/
│   ├── scripts/         # analytics.js, cv.js, admin.js
│   └── images/          # og.png, the 1200×630 link-preview image
│
├── files/               # static files (PDFs, certificates)
│   ├── cv/              # CV PDFs, printed by `make` from the cv pages — do not edit by hand
│   └── certificates/
│
├── build/               # generated output (excluded from git)
├── functions/           # pages functions: visit analytics, /geo, admin
├── Makefile             # build configuration
├── pyproject.toml       # python dependencies of the generator (run through uv)
├── wrangler.toml        # cloudflare pages project + output dir
└── flake.nix            # nix development environment
```

## Quick Start

### Prerequisites

- **Nix** (recommended): For consistent build environment
  ```bash
  # Install Nix
  curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
  ```

- **Or manually install**:
  - Make (usually pre-installed on Unix systems)
  - [uv](https://docs.astral.sh/uv/), which runs the page generator and installs its Python dependencies on first use
  - A Chromium browser to print the CV PDFs (Brave by default; `make CHROME=/path/to/chrome`)

### Local Development

1. **Clone the repository**
   ```bash
   git clone https://github.com/juanmvsa/my-site.git
   cd my-site
   ```

2. **Build the site**
   ```bash
   # Using Nix (recommended)
   nix develop --command make

   # Or directly with Make
   make
   ```

3. **Preview locally**
   ```bash
   # Open in browser
   open build/index.html

   # Or serve with local server
   make serve
   # Visit http://127.0.0.1:8000
   ```

4. **Clean build artifacts**
   ```bash
   make clean
   ```

## Editing Content

Every page except `404.html` and the admin dashboard is generated: `scripts/build_pages.py`
renders `data/*.yaml` through `templates/` into six pages, each in English and Spanish:

| Page | Template | PDF |
| ---- | -------- | --- |
| `/`, `/es/` | `templates/home.html` | |
| `/cv/`, `/cv/es/` | `templates/cv.html` | `files/cv/juan_vasquez_resume_en.pdf`, `…_es.pdf` |
| `/cv/academic/`, `/cv/academic/es/` | `templates/cv.html` | `files/cv/juan_vasquez_academic_cv.pdf`, `…_es.pdf` |

Text in the data files is either one string, used in both languages, or an `{en, es}` pair.
Values may contain HTML (links, `<i>`, `<b>`).

### Where things live

- **A fact appears once.** A job, degree, publication, course, talk or skill row is one entry in
  `data/cv.yaml`, and every page that shows it reads that entry: the PhD dates, for instance, feed
  the academic CV's education and employment, the résumé's experience and its education (whose
  month names the generator shortens). The homepage's publications, teaching table and
  "other work" come from the same entries.
- **The two CVs are written for different readers.** The résumé (industry hiring, 2 pages, sans,
  two columns) and the academic CV (research positions, about 6 pages, serif, dates in the left
  margin) share titles, dates, places and publications, but a job describes itself per audience:
  `industry:` holds the résumé's bullets, `research:` the academic CV's research projects
  (question, method, finding) and `summary:` its one-line entry under "Industry experience".
  A section's `detail:` picks which one its jobs show.
- **When the résumé words a shared field differently,** the entry carries a `resume:` block with
  just the fields that differ (for example the PhD job's title and place).
- **Each CV's layout** is `documents.resume` / `documents.academic` in `data/cv.yaml`: the head,
  the section menu, and the sections with the entries they list, in order.
- **The homepage's "other work"** is the list `other_work` in `data/home.yaml`, newest first;
  conferences attended, which only the homepage lists, are the `home.*` entries in `data/cv.yaml`.
- **Contact details** (email, phone) are in `data/site.yaml`; the CVs reference them as `@email`
  and `@phone`.

### Dates

Nothing is dated by hand. The homepage's "Updated", the date beside each CV link and each CV's
"Last updated" (on the page and in the academic PDF's footer) are the date of the last commit that
changed the page's inputs, or today while those inputs have uncommitted changes.

### After editing

1. Run `make` (or `make serve`). It regenerates the pages, rewrites only those whose HTML
   changed, and reprints a PDF only when its page or `assets/styles/cv.css` changed, using headless
   Brave. Check the page count did not grow:
   `pdfinfo files/cv/*.pdf | grep Pages` (academic 6 in both languages, résumés 2 each).
2. Commit the data and the reprinted PDFs, then `make deploy`.

All four CV pages share `assets/styles/cv.css`; its last part sets the academic CV apart
(Charter or the system's book serif, one column, spaced capitals over a rule). Black and white, dark on screen
and black on white in print. It has two halves: screen rules for the web page and
print rules that set the PDF's letter-size layout. A change meant for one should
not touch the other. In print, `.cv-resume` rules (and the `resume` named page)
tighten the résumés so they stay at 2 pages. The fonts (Geist and Geist Mono, with
their license) are served from `/styles/fonts/` so the pages make no third-party
requests and print the same offline. Old dated PDF URLs that were shared before the CVs became pages are
301-redirected to the current PDFs by `content/_redirects`.

### Languages

English and Spanish are separate pages, linked to each other with `hreflang`, so search engines
and link previews see both. Old links with `?lang=es` (or `?lang=en`) are sent to the right page
by a short script in the homepage's `<head>`, which also sends a visitor arriving from elsewhere
to the Spanish homepage if they chose Spanish before. The EN/ES links remember the choice.

## Build Process

`make` (the `all` target):

1. **Generates the pages** (`build/.pages`): `uv run python scripts/build_pages.py`. It reruns
   when the data, templates or generator change, or after a commit (the git index changes),
   because the pages' dates come from git.
2. **Prints the CV PDFs** whose pages changed, into `files/cv/`.
3. **Copies** `content/404.html`, `robots.txt`, `_redirects` and the admin pages, the CSS, scripts,
   images and `files/` into `build/`.

The result is a self-contained site in `build/`.

## Deployment

The site is hosted on **Cloudflare Pages** (project `my-site`) and every deploy
is run **by hand from a local checkout**. There is no CI: pushing to `main`
publishes nothing, so a commit that is not followed by a deploy leaves the live
site stale.

```bash
# make your changes
vim data/cv.yaml

# build and check locally
make clean && make
make serve            # http://127.0.0.1:8000

# publish (build/ is rebuilt first)
make deploy

# then commit — the repo is the source of truth, not the trigger
git add data/ files/cv/
git commit -m "Update content"
git push origin main
```

`make deploy` runs `wrangler pages deploy --branch main`, which reads
`wrangler.toml` for the project name and output directory. `--branch main` makes
every deploy a production deploy: without it wrangler names the branch from git,
so deploying from a worktree, a detached HEAD or a feature branch silently
creates a preview deployment instead of updating the live site. Deploy only
what is on main. Routine deploys need no API token — the
`wrangler login` OAuth session on the machine already carries `pages:write`.

**Do not add a GitHub Actions workflow that deploys.** A workflow may build,
lint, or test, but the deploy stays manual and the deploy credentials stay on
the local machine rather than in repository secrets.

### Analytics

Visit analytics are first-party: no third-party service is involved.
`assets/scripts/analytics.js` (loaded on every page except the admin dashboard) sends
each page view, its exit (visible time, max scroll depth, load time) and three
events — `file_downloaded`, `outbound_link_clicked`, `language_toggled` — to
`functions/api/visits.js`, which stores them in the D1 database
`my-site-visits` (binding `VISITS`, schema in `db/visits.sql`).

- **Everyone is counted anonymously.** The server keys each visit to a daily
  salted hash of IP + user agent. The salt is deleted the next day and the IP
  is never stored, so these hashes cannot link days.
- **Returning visitors** are recognised by a random id in `localStorage`. It is
  set straight away outside the EU/EEA, UK and Switzerland; inside them a
  banner asks first, and visitors who decline are still counted anonymously.
  `functions/geo.js` (served at `/geo`) decides this from Cloudflare's country
  lookup; the choice can be changed with the "cookie preferences" footer link.
- **Without consent less is stored.** Undecided and declining visitors keep only
  country, browser and device type, referrer host, the page and on-page activity:
  no city, network, raw user agent, screen size or full referrer. Declining also
  clears the id and those details from every view stored under it.
- **Limits:** views and events are deleted after 395 days, by the first view of
  each UTC day. The collector requires a same-site `Origin`, and caps each daily
  visitor at 500 views and each view at 50 events.
- **Visitors are told.** A short privacy note in every page's footer (`ui.privacy` in
  `data/site.yaml`) says what is kept; change it whenever this section changes.
- **Not counted:** bots (flagged by user agent and stored with `is_bot = 1`),
  visitors with Do Not Track or Global Privacy Control, local `make serve`
  sessions (unless the URL has `?track-local`), and any browser that opened
  `/admin/` or the site with `?no-count` (undo with `?count`).

Create the tables once per database:

```bash
CLOUDFLARE_ACCOUNT_ID=<account id> wrangler d1 execute my-site-visits --remote --file db/visits.sql
wrangler d1 execute my-site-visits --local --file db/visits.sql   # for wrangler pages dev
```

### Admin dashboard

`/admin` shows the visit metrics. It is a static page (`content/admin/`) behind
`functions/admin/_middleware.js`, which redirects to `/admin/login` without a
valid session. `functions/admin/api/metrics.js` reads the `VISITS` database
directly. It needs two Pages secrets, set from this machine (never in the repo):

```bash
wrangler pages secret put ADMIN_PASSWORD --project-name my-site
openssl rand -hex 32 | wrangler pages secret put SESSION_SECRET --project-name my-site
```

Changing `ADMIN_PASSWORD` or `SESSION_SECRET` signs every session out. For
local testing run `wrangler pages dev build --ip 127.0.0.1` (it uses the local
D1 copy) with those two keys in `.dev.vars` (gitignored).

### Verifying a deploy

```bash
# should be 200, and Last-Modified should match the deploy you just ran
curl -sI "https://juan-vasquez.com/?cb=$(date +%s)" | head -1

# list recent deployments
wrangler pages deployment list --project-name=my-site
```

## Development Workflow

### Making Content Changes

1. **Edit**: `data/cv.yaml`, `data/home.yaml` or `data/site.yaml`
2. **Test**: `make serve`, then open http://127.0.0.1:8000
3. **Commit and deploy**: commit the data and any reprinted PDFs, then `make deploy`

### Updating Styles or Scripts

1. Edit files in `assets/styles/`, `assets/scripts/` or `templates/`
2. Test build: `make serve`
3. Commit, then `make deploy`

### Troubleshooting

**Build fails:**
```bash
# Check you're in the right directory
pwd  # Should be .../my_site

# Try clean build
make clean && make
```

**Site doesn't update after push:**
- Pushing does not deploy. Run `make deploy` — see [Deployment](#deployment).
- Confirm the upload landed: `wrangler pages deployment list --project-name=my-site`

**A page did not change after editing the data:**
- `make` reruns the generator only when `data/`, `templates/` or the generator are newer than
  `build/.pages`; `rm build/.pages && make` forces it.

## Domain and TLS

`juan-vasquez.com` lives in the `juan-vasquez.com` zone on Cloudflare and is
served by the Pages project. Both hostnames are **proxied** (orange cloud), and
both are attached to the project as custom domains:

| Type  | Name  | Content                 | Proxy    |
| ----- | ----- | ----------------------- | -------- |
| CNAME | `@`   | `my-site-3rd.pages.dev` | Proxied  |
| CNAME | `www` | `my-site-3rd.pages.dev` | Proxied  |

The `pages.dev` hostname is `my-site-3rd`, not `my-site` — the shorter
subdomain was already taken globally when the project was created. It is only
the internal origin; visitors never see it.

`https://juan-vasquez.com/` is the one canonical URL. Two things enforce it,
and both must stay in place:

- A **Redirect Rule** named "Redirect www to apex" in the zone's Rules →
  Redirect Rules, matching the wildcard `https://www.*` and sending a **301**
  to `https://${1}` with *Preserve query string* on. It lives in the Cloudflare
  dashboard, not in this repo, so it is invisible here — check there first if
  `www` ever stops redirecting. Note the dashboard warns that `www` "may not be
  proxied" when saving this rule; that warning is wrong, and choosing "create a
  new proxied DNS record" would add a second `www` record that collides with
  the existing one.
- A `<link rel="canonical">` in every generated page (`templates/`) pointing at the apex.
  Cloudflare Pages `_redirects` **cannot** do this job — it matches on path
  only, never on hostname, so a `www`-to-apex rule written there silently does
  nothing while breaking any path it happens to match.

Because the origin is Cloudflare itself, there is no origin certificate to
provision and nothing for the zone's **Full (strict)** SSL mode to reject. Keep
the records proxied: it is what keeps the apex in the zone's analytics, and it
coexists with `demos.juan-vasquez.com` (a *different* proxied record pointing
at Fly) without either interfering with the other.

### Edge path allowlist and bot settings

Three things in the Cloudflare dashboard, invisible from this repo, shape what
reaches the site:

- A **WAF custom rule** named "personal site: block paths the site does not
  serve" (added 28 Nov 2026) answers **403 at the edge** for any path on
  `juan-vasquez.com` that is not `/`, `/index.html`, `/404.html`, `/robots.txt`,
  `/sitemap.xml`, `/favicon.ico`, `/geo`, `/api/visits`, `/admin`, `/cv`, `/es`, or under
  `/admin/`, `/cv/`, `/es/`, `/styles/`, `/scripts/`, `/images/`, `/files/` or `/cdn-cgi/`. In
  the week before it was added the apex took about 6,200 probe 404s against
  about 1,400 successful responses. **A new top-level path — a new page, folder
  or Pages Function route — returns 403 on the live domain until it is added to
  that rule** (Security → WAF → Custom rules). It works under
  `wrangler pages dev` and on `my-site-3rd.pages.dev`, so a 403 only on the
  custom domain means the rule, not the deploy. A mistyped top-level URL now
  gets Cloudflare's block page instead of `404.html`; unknown paths inside the
  allowed folders still get `404.html`.
- **Bot Fight Mode** and **Block AI bots** are on for the whole zone.
- `content/robots.txt` disallows AI-training crawlers and `/admin/`. Without a
  file at the origin, Cloudflare serves its own comment-only policy file at
  `/robots.txt`, which disallows nothing.

The same zone carries a matching rule for `demos.juan-vasquez.com`; each rule is
scoped to its own hostname.

**Do not point this domain back at GitHub Pages.** That was the previous setup
and it broke: GitHub issues its custom-domain certificate over an HTTP-01
challenge that Cloudflare's proxy intercepts, so no certificate was ever
issued, the origin presented only its `*.github.io` wildcard, and Full (strict)
answered every HTTPS request with **526 (invalid SSL certificate)** while plain
HTTP kept working — an outage that reads like a build failure but isn't.

**Diagnosing a TLS or routing error:**

```bash
# should be 200, served by cloudflare, with no x-github-* headers
curl -sSI https://juan-vasquez.com/ | head -1
curl -sSI https://juan-vasquez.com/ | grep -iE '^(server|x-github)'

# should be CN=juan-vasquez.com — a *.github.io subject means the DNS regressed
echo | openssl s_client -connect juan-vasquez.com:443 \
  -servername juan-vasquez.com 2>/dev/null | openssl x509 -noout -subject

# both hostnames should resolve to Cloudflare IPs (104.21.x / 172.67.x)
dig +short juan-vasquez.com A
dig +short www.juan-vasquez.com A
```

## Technology Stack

- **HTML/CSS/JavaScript**: Core web technologies
- **Make**: Build automation
- **Nix**: Reproducible development environment
- **Cloudflare Pages**: Static site hosting, deployed manually with `wrangler`

## Design Philosophy

This site uses an all-monospace design aesthetic inspired by [The Monospace Web](https://owickstrom.github.io/the-monospace-web/) by Oskar Wickström.

### Key Features

- **Monospace typography**: All text uses monospace fonts for consistency
- **Minimalist design**: Focus on content over decoration
- **Bilingual support**: English/Spanish translations via JavaScript
- **Responsive**: Works on desktop and mobile
- **Fast**: Static HTML, minimal JavaScript, no external dependencies

## Repository Organization

This repository was reorganized in April 2026 to implement a content-first structure:

- **Before**: All files scattered in root directory, unclear what to edit
- **After**: Clear separation between content (what you edit), infrastructure (rarely touch), and build output (generated)

This makes it immediately obvious which files need editing to update the website.

## License

[MIT](LICENSE.md)

## Acknowledgments

- Design inspired by [The Monospace Web](https://github.com/owickstrom/the-monospace-web) by Oskar Wickström
- Icons and graphics from [U.S. Graphics Company](https://x.com/usgraphics)

---

**Maintained by**: Juan Vásquez
**Contact**: juanmvs[at]proton.me
**Last Updated**: April 2026
