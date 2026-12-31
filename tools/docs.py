"""Make the documentation website from the Markdown files in Documentation.

python tools/docs.py          write the site to tools/.build/docs
python tools/docs.py serve    the same, and open it on http://localhost:8765

It needs: pip install markdown-it-py pygments
Publish it with: npx wrangler deploy -c site/docs/wrangler.jsonc
"""
import functools
import html
import http.server
import json
import re
import shutil
import sys
from urllib.parse import quote

from markdown_it import MarkdownIt
from pygments import highlight
from pygments.formatters import HtmlFormatter
from pygments.lexers import get_lexer_by_name

sys.dont_write_bytecode = True
import build

ROOT, DOCS, OUT = build.ROOT, build.DOCS, build.WORK / "docs"
ADDRESS = "https://docs.finalunc.cloud"
SOURCE = "https://github.com/sevenv1/finalUNC/blob/main"
START = [("Introduction", "index", DOCS / "README.md"), ("Guide", "guide", DOCS / "Guide.md"), ("Settings", "settings", DOCS / "Settings.md"),
         ("Writing checks", "writing-checks", DOCS / "Writing-checks.md"), ("What the server saves", "server", ROOT / "SERVER.md")]
SPLIT = "\n## All functions\n"
TIERS = ("Standard", "Extra", "Security")
COLORS = HtmlFormatter(nowrap=True)


def address(name):
    return "/" if name == "index" else f"/{quote(name)}"


def collect():
    """All pages in the order of the menu: (title, name, file) for the start, and for each category with (title, name, file, tier, purpose)."""
    text = build.read(DOCS / "README.md")
    rows = {path: (tier, purpose.replace("\\|", "|")) for path, tier, purpose in
            re.findall(r"^\| \[[^\]]+\]\(([^)]+)\) \| (\w+) \| (.+) \|$", text, re.M)}
    order = list(rows)
    groups = []
    for group, categories in build.GROUPS:
        parts = []
        for category in categories:
            files = sorted((DOCS / category).glob("*.md"), key=lambda path: order.index(f"{category}/{path.name}") if f"{category}/{path.name}" in rows else len(order))
            parts.append((category, [(re.search(r"^# (.+)", build.read(path), re.M)[1], path.stem, path, *rows.get(f"{category}/{path.name}", ("", "")))
                                     for path in files]))
        groups.append((group, parts))
    return groups


class Pages:
    def __init__(self, groups):
        self.groups = groups
        self.names = {path.resolve(): name for _, name, path in START}
        self.names |= {page[2].resolve(): page[1] for _, parts in groups for _, pages in parts for page in pages}
        self.markdown = MarkdownIt("commonmark", {"html": True}).enable("table")
        self.markdown.options["highlight"] = self.color
        clash = [name for name in self.names.values() if list(self.names.values()).count(name) > 1]
        if clash:
            sys.exit(f"two pages have the name {clash[0]}")

    @staticmethod
    def color(code, language, _):
        lexer = get_lexer_by_name({"lua": "luau"}.get(language, language or "text"))
        return f"<pre><code>{highlight(code, lexer, COLORS)}</code></pre>"

    def link(self, target, path):
        """A link in the repository becomes a page of the site when there is one, and else a file on GitHub."""
        if re.match(r"[a-z]+:", target):
            return target
        file, _, anchor = target.partition("#")
        place = (path.parent / file).resolve() if file else path.resolve()
        if place == (DOCS / "README.md").resolve() and anchor and anchor != "i-want-to":
            return f"/functions#{anchor}"
        if place in self.names:
            return ("" if not file else address(self.names[place])) + (f"#{anchor}" if anchor else "")
        if not place.exists():
            sys.exit(f"{path}: {target} does not exist")
        return f"{SOURCE}/{place.relative_to(ROOT).as_posix()}" + (f"#{anchor}" if anchor else "")

    def render(self, text, path):
        """The HTML of a page and its headings."""
        tokens, headings, used = self.markdown.parse(text), [], {}
        for i, token in enumerate(tokens):
            if token.type == "heading_open":
                title = "".join(child.content for child in tokens[i + 1].children if child.type in ("text", "code_inline"))
                anchor = re.sub(r"[^\w\- ]", "", title.lower()).replace(" ", "-")
                used[anchor] = used.get(anchor, -1) + 1
                anchor += f"-{used[anchor]}" if used[anchor] else ""
                token.attrs["id"] = anchor
                headings.append((token.tag, anchor, title))
            for child in token.children or []:
                if child.type == "link_open":
                    child.attrs["href"] = self.link(child.attrs["href"], path)
            if token.type == "inline" and (mark := re.match(r"\[!(\w+)\]\s*", token.content)):
                token.children = self.markdown.parseInline(token.content[mark.end():])[0].children
                quote_open = next(t for t in reversed(tokens[:i]) if t.type == "blockquote_open")
                quote_open.attrs["class"] = f"note {mark[1].lower()}"
        body = self.markdown.renderer.render(tokens, self.markdown.options, {})
        body = body.replace("<table>", '<div class="table"><table>').replace("</table>", "</table></div>")
        return re.sub(r"<!--.*?-->\n?", "", body, flags=re.S), headings

    def menu(self, current):
        def item(title, name):
            here = ' aria-current="page"' if name == current else ""
            return f'<a href="{address(name)}"{here}>{html.escape(title)}</a>'
        text = "".join(item(title, name) for title, name, _ in START) + item("All functions", "functions")
        for group, parts in self.groups:
            text += f"<h2>{group}</h2>"
            for category, pages in parts:
                is_open = " open" if any(page[1] == current for page in pages) else ""
                text += f"<details{is_open}><summary>{category}</summary>{''.join(item(page[0], page[1]) for page in pages)}</details>"
        return text

    def write(self, template, name, title, about, text, path, around=()):
        body, headings = self.render(text, path)
        body = re.sub(rf"<p><strong>({'|'.join(TIERS)})</strong> \| (.*?)</p>",
                      lambda m: f'<p class="meta"><span class="tier {m[1]}">{m[1]}</span>{m[2].replace(" | ", "<i></i>")}</p>', body, count=1)
        contents = "".join(f'<a href="#{anchor}" class="{tag}">{html.escape(heading)}</a>' for tag, anchor, heading in headings if tag in ("h2", "h3"))
        steps = "".join(f'<a href="{address(page[1])}" class="{side}">{html.escape(page[0])}</a>' for side, page in around if page)
        values = {"TITLE": html.escape(f"{title} | finalUNC docs" if name != "index" else "finalUNC docs"), "ABOUT": html.escape(about),
                  "ADDRESS": ADDRESS + address(name), "MENU": self.menu(name), "BODY": body, "STEPS": steps,
                  "CONTENTS": f"<b>On this page</b>{contents}" if name != "functions" and len(headings) > 2 else "",
                  "SOURCE": f"{SOURCE}/{path.relative_to(ROOT).as_posix()}"}
        page = re.sub(r"\{\{(\w+)\}\}", lambda m: values[m[1]], template)
        build.write(OUT / f"{name}.html", page)


def main():
    groups = collect()
    pages, everything = Pages(groups), [page for _, parts in groups for _, own in parts for page in own]
    OUT.mkdir(parents=True, exist_ok=True)
    for source, name in [*((path, path.name) for path in (ROOT / "site/docs").iterdir() if path.suffix in (".css", ".js")),
                         *((ROOT / "site" / name, name) for name in ("style.css", "figtree.woff2", "figtree-license.txt")),
                         (ROOT / "logo-assets/svg/favicon/favicon.svg", "favicon.svg"),
                         (ROOT / "logo-assets/svg/wordmark/wordmark-transparent-for-dark.svg", "logo.svg"),
                         (ROOT / "logo-assets/banners/github-social-preview.png", "preview.png")]:
        shutil.copyfile(source, OUT / name)
    template = build.read(ROOT / "site/docs/page.html")
    first, rest = build.read(DOCS / "README.md").split(SPLIT)
    about = "How each function of a Roblox script executor should work, with examples, checks and fixes."
    for title, name, path in START:
        pages.write(template, name, title, about, first if name == "index" else build.read(path), path)
    pages.write(template, "functions", "All functions", about, "# All functions\n" + rest, DOCS / "README.md")
    for before, page, after in zip([None, *everything], everything, [*everything[1:], None]):
        title, name, path, _, purpose = page
        purpose = re.sub(r"[`*]", "", purpose)
        pages.write(template, name, title, purpose or about, build.read(path), path, (("before", before), ("after", after)))
    pages.write(template, "404", "Not found", about, "# This page does not exist\n\nTry the search at the top, or look at [all functions](README.md#all-functions).\n", DOCS / "README.md")

    others = {page[1]: re.findall(r"`([^`]+)`", found[1]) for page in everything
              if (found := re.search(r"^\*\*\w+\*\* \|.*Also named (.+)$", build.read(page[2]), re.M))}
    entries = [[title, address(name), "", []] for title, name, _ in START]
    entries += [[page[0], address(page[1]), re.sub(r"[`*]", "", page[4]), others.get(page[1], [])] for page in everything]
    build.write(OUT / "search.json", json.dumps(entries, separators=(",", ":")))
    names = [name for _, name, _ in START] + ["functions"] + [page[1] for page in everything]
    build.write(OUT / "sitemap.txt", "\n".join(ADDRESS + address(name) for name in names) + "\n")
    build.write(OUT / "robots.txt", f"User-agent: *\nAllow: /\nSitemap: {ADDRESS}/sitemap.txt\n")
    build.write(OUT / "_headers", "/*\n  X-Content-Type-Options: nosniff\n  X-Frame-Options: DENY\n  Cache-Control: public, max-age=300, no-transform\n/figtree.woff2\n  ! Cache-Control\n  Cache-Control: public, max-age=31536000, immutable\n")
    old = [path for path in OUT.glob("*.html") if path.stem not in {*names, "404"}]
    for path in old:
        path.unlink()
    size = sum(path.stat().st_size for path in OUT.iterdir()) // 1024
    print(f"ok: {len(names)} pages, {size} KB in {OUT.relative_to(ROOT).as_posix()}")


class Handler(http.server.SimpleHTTPRequestHandler):
    def translate_path(self, path):
        file = super().translate_path(path)
        return file if re.search(r"\.(css|js|json|svg|png|woff2|txt|html)$", file) or file.endswith(("/", "\\")) else file + ".html"

    def log_message(self, *_):
        pass


if __name__ == "__main__":
    main()
    if sys.argv[1:] == ["serve"]:
        print("http://localhost:8765")
        http.server.ThreadingHTTPServer(("127.0.0.1", 8765), functools.partial(Handler, directory=OUT)).serve_forever()
