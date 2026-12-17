.PHONY: all clean serve deploy pdfs

# every html page except 404 and admin is rendered by scripts/build_pages.py: the homepage at / and /es/,
# and the cvs at /cv/, /cv/es/, /cv/academic/ and /cv/academic/es/. facts live once in data/cv.yaml.
# each cv's pdf is printed from its html (its print stylesheet), so the two cannot drift.
CV_PAGES := build/cv/index.html build/cv/es/index.html build/cv/academic/index.html build/cv/academic/es/index.html
PAGES := build/index.html build/es/index.html $(CV_PAGES)
CV_PDFS := files/cv/juan_vasquez_resume_en.pdf files/cv/juan_vasquez_resume_es.pdf files/cv/juan_vasquez_academic_cv.pdf files/cv/juan_vasquez_academic_cv_es.pdf
CV_STYLE := assets/styles/cv.css $(wildcard assets/styles/fonts/*.woff2)
# a commit rewrites the git index; the pages show the date of the last commit that changed them, so it reruns the generator.
GIT_INDEX := $(shell git rev-parse --git-path index)

# any chromium browser prints the pdfs; override with `make CHROME=/path/to/chrome`.
CHROME ?= /Applications/Brave Browser.app/Contents/MacOS/Brave Browser

all: build/.pages build/404.html build/robots.txt build/_redirects build/admin build/styles build/scripts build/images build/files

pdfs: $(CV_PDFS)

clean:
	rm -rf build/

# the generator rewrites only pages whose html changed, so their timestamps (and the pdfs) stay put otherwise.
build/.pages: scripts/build_pages.py data/*.yaml templates/*.html $(GIT_INDEX)
	uv run --quiet python scripts/build_pages.py
	@touch $@

$(PAGES): build/.pages

# cloudflare pages serves this with a real 404 status for unmatched paths.
# without it, pages falls back to index.html with a 200 (a soft 404).
build/404.html: content/404.html Makefile
	@mkdir -p build
	sed 's|href="reset.css"|href="/styles/reset.css"|g' content/404.html | \
	sed 's|href="index.css"|href="/styles/index.css"|g' | \
	sed 's|src="analytics.js"|src="/scripts/analytics.js"|g' > build/404.html

# served verbatim at /robots.txt. without it cloudflare answers with its own
# comment-only policy file, which disallows nothing.
build/robots.txt: content/robots.txt
	@mkdir -p build
	cp content/robots.txt build/robots.txt

# admin pages use absolute asset paths, so they are copied as-is.
# access control lives in functions/admin/_middleware.js, not here.
build/admin: content/admin/*.html
	@mkdir -p build/admin
	cp content/admin/*.html build/admin/

# old pdf urls that may have been shared keep working: they 301 to the current files.
build/_redirects: content/_redirects
	@mkdir -p build
	cp content/_redirects build/_redirects

build/styles: assets/styles/*.css assets/styles/fonts/*
	@mkdir -p build/styles/fonts
	cp assets/styles/*.css build/styles/
	cp assets/styles/fonts/*.woff2 build/styles/fonts/

# cv pages use paths relative to themselves, so they print from file:// as well as being served.
define print_pdf
	@mkdir -p $(dir $@)
	"$(CHROME)" --headless=new --disable-gpu --no-pdf-header-footer --virtual-time-budget=10000 \
		--print-to-pdf="$(CURDIR)/$@" "file://$(CURDIR)/$<" 2>/dev/null
endef

files/cv/juan_vasquez_resume_en.pdf: build/cv/index.html $(CV_STYLE) | build/styles build/scripts
	$(print_pdf)

files/cv/juan_vasquez_resume_es.pdf: build/cv/es/index.html $(CV_STYLE) | build/styles build/scripts
	$(print_pdf)

files/cv/juan_vasquez_academic_cv.pdf: build/cv/academic/index.html $(CV_STYLE) | build/styles build/scripts
	$(print_pdf)

files/cv/juan_vasquez_academic_cv_es.pdf: build/cv/academic/es/index.html $(CV_STYLE) | build/styles build/scripts
	$(print_pdf)

build/scripts: assets/scripts/*.js
	@mkdir -p build/scripts
	cp assets/scripts/*.js build/scripts/

build/images: assets/images/*
	@mkdir -p build/images
	cp assets/images/* build/images/

# copied fresh each time, so a pdf removed from files/ stops being served.
build/files: files/* $(CV_PDFS)
	@mkdir -p build
	rm -rf build/files
	cp -r files build/

serve: all
	@echo "Serving site at http://127.0.0.1:8000"
	@cd build && uv run python -m http.server -b 127.0.0.1 8000

# manual deploy — never run from CI. see README "Deployment".
# --branch main always targets production; without it wrangler takes the branch from git,
# and a detached head or feature branch silently becomes a preview deployment.
deploy: all
	wrangler pages deploy --branch main
