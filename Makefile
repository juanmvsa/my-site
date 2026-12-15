.PHONY: all clean serve deploy pdfs

# cv pages are served as web pages at /cv/, /cv/es/, /cv/academic/ and /cv/academic/es/.
# each one's pdf is printed from the same html (its print stylesheet), so the two cannot drift.
CV_PAGES := build/cv/index.html build/cv/es/index.html build/cv/academic/index.html build/cv/academic/es/index.html
CV_PDFS := files/cv/juan_vasquez_resume_en.pdf files/cv/juan_vasquez_resume_es.pdf files/cv/juan_vasquez_academic_cv.pdf files/cv/juan_vasquez_academic_cv_es.pdf
CV_STYLE := assets/styles/cv.css $(wildcard assets/styles/fonts/*.woff2)

# any chromium browser prints the pdfs; override with `make CHROME=/path/to/chrome`.
CHROME ?= /Applications/Brave Browser.app/Contents/MacOS/Brave Browser

all: build/index.html build/404.html build/robots.txt build/_redirects build/admin build/styles build/scripts build/images $(CV_PAGES) build/files

pdfs: $(CV_PDFS)

clean:
	rm -rf build/

build/index.html: content/index.html Makefile
	@mkdir -p build
	sed 's|href="reset.css"|href="styles/reset.css"|g' content/index.html | \
	sed 's|href="index.css"|href="styles/index.css"|g' | \
	sed 's|src="translations.js"|src="scripts/translations.js"|g' | \
	sed 's|src="analytics.js"|src="scripts/analytics.js"|g' | \
	sed 's|src="index.js"|src="scripts/index.js"|g' > build/index.html

# cloudflare pages serves this with a real 404 status for unmatched paths.
# without it, pages falls back to index.html with a 200 (a soft 404).
build/404.html: content/404.html Makefile
	@mkdir -p build
	sed 's|href="reset.css"|href="styles/reset.css"|g' content/404.html | \
	sed 's|href="index.css"|href="styles/index.css"|g' | \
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

# cv pages use paths relative to themselves, so they work from file:// for printing as well as when served.
build/cv/%: content/cv/%
	@mkdir -p $(dir $@)
	cp $< $@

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

build/scripts: assets/scripts/*.js content/translations.js
	@mkdir -p build/scripts
	cp assets/scripts/*.js build/scripts/
	cp content/translations.js build/scripts/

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
