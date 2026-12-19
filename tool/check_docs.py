#!/usr/bin/env python3
"""Checks local links, images and anchors in Markdown and the website.

    python3 tool/check_docs.py

The website is assembled from site/ and docs/images/ by the Website workflow,
so href/src paths under site/ that start with images/ are resolved against
docs/images/. External URLs are checked for a valid scheme/host but are not
fetched, so the check is deterministic and does not fail on rate limits.
"""
import os
import re
import sys
import urllib.parse
import xml.etree.ElementTree as ET

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))

MD_FILES = [
    "README.md",
    "README.ru.md",
    "CONTRIBUTING.md",
    "PRIVACY.md",
    "CHANGELOG.md",
    "SECURITY.md",
    "THIRD_PARTY_NOTICES.md",
    "TRANSLATION_REVIEW.md",
]

HTML_FILES = ["site/index.html", "site/ru/index.html"]

INLINE_LINK = re.compile(r"!?\[[^\]]*\]\(([^)]+)\)")
HEADING = re.compile(r"^(#{1,6})\s+(.*?)\s*#*\s*$")
FENCE = re.compile(r"^```.*?^```", re.M | re.S)
INLINE_CODE = re.compile(r"`[^`]*`")
HTML_ATTR = re.compile(r'\b(?:href|src)\s*=\s*"([^"]*)"')
HTML_ID = re.compile(r'\bid\s*=\s*"([^"]*)"')


def slugify(text):
    text = re.sub(r"<[^>]+>", "", text)
    text = re.sub(r"!?\[([^\]]*)\]\([^)]*\)", r"\1", text)
    text = text.strip().lower()
    text = re.sub(r"[^\w\s-]", "", text, flags=re.UNICODE)
    text = re.sub(r"\s+", "-", text)
    return text


def markdown_anchors(path):
    text = open(path, encoding="utf-8").read()
    text = FENCE.sub("", text)
    counts = {}
    anchors = set()
    for line in text.splitlines():
        match = HEADING.match(line)
        if not match:
            continue
        slug = slugify(match.group(2))
        if slug in counts:
            counts[slug] += 1
            anchors.add(f"{slug}-{counts[slug]}")
        else:
            counts[slug] = 0
            anchors.add(slug)
    return anchors


def check_external(url, errors, where):
    parsed = urllib.parse.urlparse(url)
    if parsed.scheme not in ("http", "https"):
        errors.append(f"{where}: unsupported link scheme {url}")
        return
    if not parsed.netloc or "." not in parsed.netloc:
        errors.append(f"{where}: malformed URL {url}")


def check_markdown(errors):
    anchor_cache = {}

    def anchors_for(path):
        if path not in anchor_cache:
            anchor_cache[path] = markdown_anchors(path)
        return anchor_cache[path]

    for rel in MD_FILES:
        path = os.path.join(ROOT, rel)
        if not os.path.exists(path):
            errors.append(f"{rel}: missing file")
            continue
        text = open(path, encoding="utf-8").read()
        text = FENCE.sub("", text)
        text = INLINE_CODE.sub("", text)
        for lineno, line in enumerate(text.splitlines(), 1):
            for match in INLINE_LINK.finditer(line):
                target = match.group(1).strip()
                if target.startswith("<") and target.endswith(">"):
                    target = target[1:-1]
                target = target.split(" ", 1)[0].strip()
                where = f"{rel}:{lineno}"
                if target.startswith(("http://", "https://")):
                    check_external(target, errors, where)
                    continue
                if target.startswith("mailto:"):
                    continue
                if target.startswith("#"):
                    anchor = urllib.parse.unquote(target[1:])
                    if anchor not in anchors_for(path):
                        errors.append(f"{where}: missing anchor {target} in {rel}")
                    continue
                file_part, _, anchor = target.partition("#")
                file_part = urllib.parse.unquote(file_part)
                resolved = os.path.normpath(os.path.join(os.path.dirname(path), file_part))
                if not os.path.exists(resolved):
                    errors.append(f"{where}: missing link target {target}")
                    continue
                if anchor and resolved.endswith(".md"):
                    if urllib.parse.unquote(anchor) not in anchors_for(resolved):
                        errors.append(f"{where}: missing anchor {target}")
                if not os.path.exists(resolved):
                    errors.append(f"{where}: broken target {target}")


def site_target(rel_page, target):
    page_dir = os.path.dirname(os.path.join(ROOT, rel_page))
    clean = urllib.parse.unquote(target.split("?", 1)[0].split("#", 1)[0])
    if not clean:
        return page_dir
    if clean.startswith("images/"):
        return os.path.normpath(os.path.join(ROOT, "docs", clean))
    if clean.startswith("../images/"):
        return os.path.normpath(os.path.join(ROOT, "docs", clean[3:]))
    return os.path.normpath(os.path.join(page_dir, clean))


def check_html(errors):
    for rel in HTML_FILES:
        path = os.path.join(ROOT, rel)
        if not os.path.exists(path):
            errors.append(f"{rel}: missing file")
            continue
        text = open(path, encoding="utf-8").read()
        ids = set(HTML_ID.findall(text))
        for lineno, line in enumerate(text.splitlines(), 1):
            where = f"{rel}:{lineno}"
            for target in HTML_ATTR.findall(line):
                target = target.strip()
                if not target or target.startswith(("http://", "https://")):
                    if target:
                        check_external(target, errors, where)
                    continue
                if target.startswith(("mailto:", "data:", "javascript:")):
                    continue
                if target.startswith("#"):
                    if target[1:] not in ids:
                        errors.append(f"{where}: missing anchor {target}")
                    continue
                resolved = site_target(rel, target)
                if not os.path.exists(resolved):
                    errors.append(f"{where}: missing website target {target} -> {os.path.relpath(resolved, ROOT)}")
            for anchor in re.findall(r"url\(([^)]+)\)", line):
                anchor = anchor.strip("'\" ")
                if anchor.startswith(("http://", "https://", "data:")):
                    continue
                resolved = site_target(rel, anchor)
                if not os.path.exists(resolved):
                    errors.append(f"{where}: missing CSS asset {anchor}")
    # sitemap entries should point at pages that exist in site/
    sitemap = os.path.join(ROOT, "site", "sitemap.xml")
    if os.path.exists(sitemap):
        tree = ET.parse(sitemap)
        ns = {"sm": "http://www.sitemaps.org/schemas/sitemap/0.9"}
        base = "https://bananomonkey.github.io/peshka-android/"
        for loc in tree.findall(".//sm:loc", ns):
            url = loc.text.strip()
            if not url.startswith(base):
                errors.append(f"site/sitemap.xml: unexpected base URL {url}")
                continue
            rest = url[len(base):]
            target = os.path.join(ROOT, "site", rest, "index.html") if rest else os.path.join(ROOT, "site", "index.html")
            if not os.path.exists(target):
                errors.append(f"site/sitemap.xml: missing page for {url}")


def check_readme_badges(errors):
    for rel in ("README.md", "README.ru.md"):
        text = open(os.path.join(ROOT, rel), encoding="utf-8").read()
        if "color=2563EB" not in text:
            errors.append(f"{rel}: release badge is not blue (2563EB)")
        if "color=FFB000" in text:
            errors.append(f"{rel}: old yellow release badge color FFB000 is still present")


def main():
    errors = []
    check_markdown(errors)
    check_html(errors)
    check_readme_badges(errors)
    if errors:
        for error in errors:
            print("ERROR:", error)
        print(f"{len(errors)} documentation problem(s) found")
        return 1
    print("Documentation links, images and anchors are OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
