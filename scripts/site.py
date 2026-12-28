#!/usr/bin/env python3
"""Build the project page (GitHub Pages) from README.md and README.ko.md, the events page from EVENTS.md and EVENTS.ko.md, the guides from docs/guides/, and the drawing page from docs/site/draw.html.

    python3 scripts/site.py [out_dir]      # default _site

The README is rendered by GitHub's own Markdown API, so the page reads like the repo front page. On the home page its top
(the bold line, the first picture, the install command and the line after it) becomes the opening of the page.
Links to other files in the repo go to github.com; images in docs/media/ are copied next to the page.
The top bar, the closing band, the footer and the base styles are shared with the gallery and pipden's page: design/site/shell.py
and doc.py in dot-buddy/characters. CI checks that repo out into .characters; CHARACTERS_SRC points elsewhere, e.g. at a local checkout.
To see all the sites together: python3 design/site/preview.py in that repo.
The repo dot-buddy/dot-buddy.github.io looks for changes every hour and runs this, so the page never needs editing by hand.
A Google Search Console verification file (docs/site/google*.html) is copied to the site root. Standard library only; GITHUB_TOKEN or GH_TOKEN is used when set (otherwise anonymous).
"""
import html, os, re, shutil, sys
from datetime import date
from pathlib import Path

REPO = "dot-buddy/dot-buddy"
SITE = "https://dot-buddy.github.io/"                                                # published from the repo dot-buddy/dot-buddy.github.io (its workflow runs this script)
ROOT = Path(__file__).resolve().parent.parent
CHARACTERS = Path(os.environ.get("CHARACTERS_SRC") or ROOT / ".characters")
if not (CHARACTERS / "design/site/shell.py").exists():
    sys.exit(f"{CHARACTERS}/design/site/shell.py not found: check out dot-buddy/characters into .characters, or set CHARACTERS_SRC")
sys.path.insert(0, str(CHARACTERS / "design/site"))
import doc, shell  # noqa: E402

PAGES = [  # (source, output dir relative to the site, lang, title)
    ("README.md", "", "en", "Dot Buddy: a pixel desktop pet for your coding agents (macOS)"),
    ("README.ko.md", "ko/", "ko", "도트 친구 (Dot Buddy): 코딩 에이전트를 지켜보는 macOS 도트 데스크톱 펫"),
    ("EVENTS.md", "events/", "en", "Events · Dot Buddy"),
    ("EVENTS.ko.md", "ko/events/", "ko", "이벤트 · 도트 친구"),
    ("docs/guides/claude-code-notifications.md", "claude-code-notifications/", "en", "How to get Claude Code notifications on a Mac"),
    ("docs/guides/claude-code-notifications.ko.md", "ko/claude-code-notifications/", "ko", "Claude Code 알림 받는 법 (맥): 끝났을 때, 기다릴 때"),
]
DRAW = [  # docs/site/draw.html holds both languages; <html lang> picks one
    ("draw/", "en", "Draw a buddy · Dot Buddy", "Color a few squares, or start from a GitHub username, and watch your buddy walk. Free, no sign-up."),
    ("ko/draw/", "ko", "내 버디 그리기 · 도트 친구", "칸을 색칠하거나 GitHub 아이디를 넣으면 버디가 걸어 다녀요. 가입 없이 무료예요."),
]
SUB = {src: sub for src, sub, _, _ in PAGES}
# The same page in the other language: README.md ↔ README.ko.md, EVENTS.md ↔ EVENTS.ko.md
TWIN = {src: (src.replace(".ko.md", ".md") if src.endswith(".ko.md") else src[:-3] + ".ko.md") for src, _, _, _ in PAGES}
HERE = {"README": "dot-buddy", "EVENTS": "events", "docs/guides/claude-code-notifications": "notifications"}   # which page of the shell's a file is


def opening(md: str, src: str) -> tuple:
    """Take the README's top apart: (bold line, picture, install command, the rest). The rest starts with the line under the command."""
    lead = re.search(r'<p align="center"><b>(.*?)</b></p>', md, re.S)
    pic = re.search(r'<p align="center">\s*<img (src="docs/media/[^>]*)>\s*</p>', md, re.S)
    cmd = re.search(r"```bash\n(.*?)\n```\n+", md, re.S)
    if not (lead and pic and cmd):
        sys.exit(f"{src}: the home page needs a bold line, a picture and an install command at the top of the README")
    return lead[1], re.sub(r'\s+width="\d+"', "", pic[1]), cmd[1], md[cmd.end():]


def html_page(lang: str, head: str, header: str, main_: str, footer: str) -> str:
    return f'<!doctype html>\n<html lang="{lang}">\n<head>\n{head}\n</head>\n<body>\n{header}\n<main>\n{main_}\n</main>\n{shell.closing(lang)}\n{footer}\n</body>\n</html>\n'


def main():
    out = Path(sys.argv[1] if len(sys.argv) > 1 else ROOT / "_site").resolve()
    if out.exists():
        shutil.rmtree(out)
    out.mkdir(parents=True)
    preview = "/docs/media/social-preview.png"
    pages = {src: "/" + sub for src, sub in SUB.items()}
    for src, sub, lang, title in PAGES:
        md = (ROOT / src).read_text()
        md = re.sub(r"<!--.*?-->", "", md, flags=re.S)               # notes for maintainers stay out of the page
        md = re.sub(r"^(English \| \[한국어\]|\[English\])\([^)]*\)( \| 한국어)?\n", "", md, flags=re.M)      # the top bar switches languages
        ko = lang == "ko"
        top = ""
        if src.startswith("README"):
            line, pic, cmd, md = opening(md, src)
            need, body = re.match(r"\s*<p[^>]*>(.*?)</p>(.*)", doc.body(md, REPO, src, "/docs/media/", pages), re.S).groups()
            top = shell.hero(lang, "dot-buddy", line, cmd, need, pic.replace('src="', 'src="/'))
            desc = html.unescape(line)
        else:
            body = doc.body(md, REPO, src, "/docs/media/", pages)
            lead = re.search(r"<p[^>]*><(strong|b)>(.*?)</\1></p>", body, re.S)
            desc = html.unescape(re.sub(r"<[^>]+>", "", lead[2])).strip() if lead else title
        twin = SUB[TWIN[src]]
        paths = ("/" + (twin if ko else sub), "/" + (sub if ko else twin))
        note = f'이 페이지는 <a href="https://github.com/{REPO}/blob/main/{src}">{src}</a>에서 자동으로 만들어져요.' if ko else f'This page is built from <a href="https://github.com/{REPO}/blob/main/{src}">{src}</a> automatically.'
        (out / sub).mkdir(parents=True, exist_ok=True)
        (out / sub / "index.html").write_text(html_page(
            lang, shell.head(lang, title, desc, paths, preview, doc.CSS), shell.header(lang, HERE[src.replace(".ko", "").removesuffix(".md")], paths, f"https://github.com/{REPO}"),
            top + doc.article(body, lang), shell.footer(lang, REPO, note)))
    shutil.copytree(ROOT / "docs/media", out / "docs/media")
    draw = (ROOT / "docs/site/draw.html").read_text()
    css, main_ = re.search(r"<style>\n(.*?)</style>", draw, re.S)[1], re.search(r"<main>\n(.*?)\n</main>", draw, re.S)[1]
    script = draw[draw.index("<script>"):draw.rindex("</script>") + len("</script>")]
    paths = tuple("/" + d[0] for d in DRAW)
    for sub, lang, title, desc in DRAW:
        (out / sub).mkdir(parents=True, exist_ok=True)
        (out / sub / "index.html").write_text(html_page(                 # no Pip strolling along the bottom: the page has its own buddy walking
            lang, shell.head(lang, title, desc, paths, preview, css), shell.header(lang, "draw", paths, f"https://github.com/{REPO}"),
            main_, shell.footer(lang, REPO, walker=False) + "\n" + script))
    for f in (ROOT / "docs/site").glob("google*.html") if (ROOT / "docs/site").is_dir() else []:
        shutil.copy(f, out / f.name)
    today = date.today().isoformat()
    (out / "sitemap.xml").write_text('<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
                                     + "".join(f"  <url><loc>{SITE}{sub}</loc><lastmod>{today}</lastmod></url>\n" for sub in [p[1] for p in PAGES] + [d[0] for d in DRAW])
                                     + "</urlset>\n")
    print(f"site: {out}")


if __name__ == "__main__":
    main()
