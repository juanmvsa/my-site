"""renders the homepage and the four cv pages, in english and spanish, from data/*.yaml.

usage: uv run python scripts/build_pages.py [--out build] [--date YYYY-MM-DD]

every fact (publications, jobs, teaching, talks, skills, dates) lives once in data/cv.yaml;
data/home.yaml holds the homepage's own prose and data/site.yaml the shared labels.
a page is written only when its html changed, so make does not reprint pdfs for nothing.
"""

import argparse
import datetime as dt
import re
import subprocess
from pathlib import Path

import yaml
from jinja2 import Environment, FileSystemLoader

ROOT = Path(__file__).resolve().parent.parent
LANGS = ("en", "es")
MONTHS = {
    "en": ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"],
    "es": ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"],
}
SHORT_MONTHS = {
    "en": ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"],
    "es": ["ENE", "FEB", "MAR", "ABR", "MAY", "JUN", "JUL", "AGO", "SEP", "OCT", "NOV", "DIC"],
}


def load(name):
    return yaml.safe_load((ROOT / "data" / name).read_text())


def last_changed(paths, override):
    """date of the last commit touching paths, or today while any of them has uncommitted changes."""
    if override:
        return override
    rel = [str(p) for p in paths]
    dirty = subprocess.run(["git", "status", "--porcelain", "--", *rel], cwd=ROOT, capture_output=True, text=True).stdout.strip()
    stamp = subprocess.run(["git", "log", "-1", "--format=%cs", "--", *rel], cwd=ROOT, capture_output=True, text=True).stdout.strip()
    if dirty or not stamp:
        return dt.date.today()
    return dt.date.fromisoformat(stamp)


def long_date(day, lang):
    month = MONTHS[lang][day.month - 1]
    return f"{month} {day.day}, {day.year}" if lang == "en" else f"{day.day} de {month} de {day.year}"


def stamp_date(day, lang):
    return f"{day.day:02d}.{SHORT_MONTHS[lang][day.month - 1]}.{day.year}"


def abbreviate_months(text):
    # the résumé shortens months of five letters or more to three ("August" -> "Aug"; "May" and "mayo" stay).
    return re.sub(r"\b([A-Za-zé]{5,})\b", lambda m: m.group(1)[:3] if m.group(1).lower() in LONG_MONTHS else m.group(1), text)


LONG_MONTHS = {m.lower() for lang in LANGS for m in MONTHS[lang] if len(m) >= 5}


def last_year(text):
    years = re.findall(r"(?:19|20)\d\d", text)
    return int(years[-1]) if years else None


def period(dates):
    """the homepage groups teaching by year, so a date range within one year loses its year."""
    years = re.findall(r"(?:19|20)\d\d", dates)
    if len(years) != 1:
        return dates
    return re.sub(r"(?: de)? (?:19|20)\d\d$", "", dates)


def by_year(keys, dates_of):
    """groups keys under the last year of each one's dates, newest year first, keeping their order."""
    groups = {}
    for key in keys:
        groups.setdefault(last_year(dates_of(key)), []).append(key)
    return sorted(groups.items(), key=lambda item: -item[0])


def write_if_changed(path, html):
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.exists() and path.read_text() == html:
        return False
    path.write_text(html)
    return True


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", default="build")
    parser.add_argument("--date", type=dt.date.fromisoformat, help="fixed date for every page, for comparisons")
    args = parser.parse_args()
    out = ROOT / args.out

    site = load("site.yaml")
    cv = load("cv.yaml")
    home = load("home.yaml")
    env = Environment(loader=FileSystemLoader(ROOT / "templates"), autoescape=False, keep_trailing_newline=True)

    cv_inputs = [Path("data/cv.yaml"), Path("data/site.yaml"), Path("templates/cv.html"), Path("templates/social.html")]
    home_inputs = [Path("data/cv.yaml"), Path("data/home.yaml"), Path("data/site.yaml"), Path("templates/home.html"), Path("templates/social.html")]
    updated = {
        "home": last_changed(home_inputs, args.date),
        "resume": last_changed(cv_inputs, args.date),
        "academic": last_changed(cv_inputs, args.date),
    }

    academic_sections = {sec["id"]: sec for sec in cv["documents"]["academic"]["sections"]}
    teaching_blocks = [b for b in academic_sections["teaching"]["blocks"] if b.get("entry", "").startswith("teaching.")]
    # work in preparation has no year yet and stays off the homepage's dated list.
    dated_publications = [k for k, p in cv["publications"].items() if p.get("type") != "in-preparation"]

    written = []
    for lang in LANGS:

        def t(value, lang=lang):
            if isinstance(value, dict) and set(value) <= set(LANGS):
                return value[lang]
            return value

        def reach(value, lang=lang):
            email = site["person"]["email"]
            if value == "@email":
                return f'<a href="mailto:{email}">{email}</a>'
            return t(value, lang)

        common = {
            "lang": lang,
            "t": t,
            "reach": reach,
            "site": site["url"],
            "person": site["person"],
            "ui": site["ui"],
            "paths": site["paths"],
            "pdfs": site["pdfs"],
            "skills": cv["skills"],
        }

        for name in ("resume", "academic"):

            def entry(key, name=name):
                base = dict(cv["entries"][key])
                over = base.pop("resume", None)
                if name == "resume" and over:
                    base.update(over)
                if name == "resume" and key.startswith("edu."):
                    base["dates"] = {k: abbreviate_months(v) for k, v in base["dates"].items()} if isinstance(base["dates"], dict) else abbreviate_months(base["dates"])
                return base

            path = site["paths"][name][lang]
            page = {
                **common,
                "name": name,
                "doc": cv["documents"][name],
                "root": "../" * path.count("/"),
                "page_path": path,
                "entry": entry,
                "pub": lambda key: cv["publications"][key],
                "updated_long": long_date(updated[name], lang),
                "og": {"title": cv["documents"][name]["title"], "description": cv["documents"][name]["description"]},
            }
            html = env.get_template("cv.html").render(page)
            if write_if_changed(out / path / "index.html", html):
                written.append(path or "/")

        path = site["paths"]["home"][lang]
        page = {
            **common,
            "name": "home",
            "home": home,
            "cv": cv,
            "root": "../" * path.count("/"),
            "page_path": path,
            "entry": lambda key: cv["entries"][key],
            "pub": lambda key: cv["publications"][key],
            "last_year": last_year,
            "updated_stamp": stamp_date(updated["home"], lang),
            "updated_iso": updated["home"].isoformat(),
            "period": period,
            "publications_by_year": by_year(dated_publications, lambda k: t(cv["publications"][k]["venue"], "en")),
            "teaching_by_year": by_year([b["entry"] for b in teaching_blocks], lambda k: t(cv["entries"][k]["dates"], "en")),
            "other_work_by_year": by_year(home["other_work"], lambda k: t(cv["entries"][k]["dates"], "en")),
            "cv_stamps": {name: stamp_date(updated[name], lang) for name in ("resume", "academic")},
            "og": site["social"]["home"],
        }
        html = env.get_template("home.html").render(page)
        if write_if_changed(out / path / "index.html", html):
            written.append(path or "/")

    print("pages written:", ", ".join(written) if written else "none (all up to date)")


if __name__ == "__main__":
    main()
