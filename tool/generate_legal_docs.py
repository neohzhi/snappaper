#!/usr/bin/env python3
"""Generates the hosted copies of the Terms of Service and Privacy Policy.

Reads lib/features/legal/legal_content.dart (the same file the in-app viewer
renders) and writes docs/legal/{privacy-policy,terms-of-service}.{md,html} and
docs/legal/index.html.

    python3 tool/generate_legal_docs.py          # regenerate
    python3 tool/generate_legal_docs.py --check  # exit 1 if the files are stale

The Dart file is read as plain text, so only the shape documented at the top of
legal_content.dart is understood: adjacent single-quoted strings with `$kAppName`
and `$kSupportEmail` as the only interpolations.
"""
import datetime
import html
import re
import sys
from pathlib import Path

MONTHS = (
    "",
    "January",
    "February",
    "March",
    "April",
    "May",
    "June",
    "July",
    "August",
    "September",
    "October",
    "November",
    "December",
)

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "lib/features/legal/legal_content.dart"
CONSTANTS = ROOT / "lib/core/config/app_constants.dart"
OUT = ROOT / "docs/legal"


def const_strings(path):
    return dict(re.findall(r"const String (\w+) = '([^']*)';", path.read_text(encoding="utf8")))


def tokenize(text):
    """Yields ('str', value) for each run of adjacent literals, plus idents and punctuation."""
    i, n, tokens = 0, len(text), []
    while i < n:
        c = text[i]
        if c == "/" and text.startswith("//", i):
            i = text.index("\n", i) if "\n" in text[i:] else n
        elif c == "'":
            j, buf = i + 1, []
            while True:
                if text[j] == "\\":
                    nxt = text[j + 1]
                    buf.append({"n": "\n", "'": "'", "\\": "\\", "$": "$", '"': '"'}.get(nxt, nxt))
                    j += 2
                elif text[j] == "'":
                    break
                else:
                    buf.append(text[j])
                    j += 1
            value = "".join(buf)
            if tokens and tokens[-1][0] == "str":
                tokens[-1] = ("str", tokens[-1][1] + value)
            else:
                tokens.append(("str", value))
            i = j + 1
        elif c.isalpha() or c == "_":
            m = re.compile(r"[A-Za-z_]\w*").match(text, i)
            tokens.append(("id", m.group(0)))
            i = m.end()
        elif c in "()[]:,;=":
            tokens.append(("p", c))
            i += 1
        else:
            i += 1
    return tokens


def parse(text, consts):
    def interp(s):
        return re.sub(r"\$(\w+)", lambda m: consts[m.group(1)], s)

    tokens = tokenize(text)
    docs, version, updated = {}, None, None
    k = 0
    while k < len(tokens):
        kind, val = tokens[k]
        if kind == "id" and val == "kLegalVersion" and tokens[k + 1] == ("p", "="):
            version_match = re.search(r"kLegalVersion = (\d+);", text)
            if version_match is None:
                raise ValueError("Missing kLegalVersion")
            version = int(version_match.group(1))
        if kind == "id" and val == "kLegalLastUpdatedDate" and tokens[k + 1] == ("p", "="):
            date_match = re.search(
                r"(?:final|const) DateTime kLegalLastUpdatedDate = DateTime\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\);",
                text,
            )
            if date_match is None:
                raise ValueError("Missing kLegalLastUpdatedDate = DateTime(YYYY, M, D)")
            d = datetime.date(int(date_match.group(1)), int(date_match.group(2)), int(date_match.group(3)))
            updated = f"{MONTHS[d.month]} {d.day}, {d.year}"
        if kind == "id" and val in ("kPrivacyPolicy", "kTermsOfService") and tokens[k + 1] == ("p", "="):
            doc = {"sections": []}
            k += 2
            # Walk until the doc's closing ");" at paren depth 0.
            depth = 0
            while True:
                kind, val = tokens[k]
                if (kind, val) == ("p", "("):
                    depth += 1
                elif (kind, val) == ("p", ")"):
                    depth -= 1
                    if depth == 0:
                        break
                elif kind == "id" and val in ("title", "intro") and tokens[k + 1] == ("p", ":"):
                    if depth == 1:
                        doc[val] = interp(tokens[k + 2][1])
                    else:
                        doc["sections"][-1]["title"] = interp(tokens[k + 2][1])
                elif kind == "id" and val == "number":
                    doc["sections"].append({"number": interp(tokens[k + 2][1]), "lines": []})
                elif kind == "id" and val == "lines":
                    k += 3  # lines : [
                    while tokens[k] != ("p", "]"):
                        if tokens[k][0] == "str":
                            doc["sections"][-1]["lines"].append(interp(tokens[k][1]))
                        k += 1
                k += 1
            name = [t for t in tokens[:k] if t[0] == "id" and t[1] in ("kPrivacyPolicy", "kTermsOfService")][-1][1]
            docs[name] = doc
        k += 1
    return docs, version, updated


def inline_html(s):
    parts = s.split("**")
    out = []
    for i, p in enumerate(parts):
        if not p:
            continue
        out.append(("<strong>%s</strong>" if i % 2 else "%s") % html.escape(p))
    return "".join(out)


def to_markdown(doc, updated, version):
    lines = [f"# {doc['title']}", "", f"Last updated: {updated} (version {version})", "", doc["intro"], ""]
    for s in doc["sections"]:
        lines += [f"## {s['number']}. {s['title']}", ""]
        bullets = False
        for line in s["lines"]:
            if line.startswith("• "):
                lines.append("- " + line[2:])
                bullets = True
            else:
                if bullets:
                    lines.append("")
                    bullets = False
                lines += [line, ""]
        if bullets:
            lines.append("")
    return "\n".join(lines).rstrip() + "\n"


CSS = """
:root{color-scheme:light dark;--bg:#f4f7fa;--card:#fff;--fg:#14202e;--muted:#475569;--accent:#2b4c7e;--line:#d5dde6}
@media (prefers-color-scheme:dark){:root{--bg:#0f141c;--card:#17202d;--fg:#e6edf5;--muted:#a9b6c6;--accent:#8fb4e0;--line:#2a3646}}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--fg);font:16px/1.6 system-ui,-apple-system,"Segoe UI",Roboto,sans-serif}
main{max-width:760px;margin:0 auto;padding:24px 16px 64px}h1{font-size:1.6rem;margin:0 0 4px}
.meta{color:var(--muted);margin:0 0 20px;font-size:.9rem}section{background:var(--card);border:1px solid var(--line);border-radius:14px;padding:14px 18px;margin:14px 0}
h2{font-size:1.05rem;margin:0 0 8px;color:var(--accent)}p{margin:.5em 0}ul{margin:.5em 0;padding-left:1.2em}a{color:var(--accent)}
"""


def page(title, body):
    return (
        "<!doctype html>\n<html lang=\"en\">\n<head>\n<meta charset=\"utf-8\">\n"
        "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n"
        f"<title>{html.escape(title)}</title>\n<style>{CSS}</style>\n</head>\n<body>\n<main>\n{body}</main>\n</body>\n</html>\n"
    )


def to_html(doc, updated, version):
    body = [f"<h1>{html.escape(doc['title'])}</h1>\n",
            f"<p class=\"meta\">Last updated: {html.escape(updated)} (version {version})</p>\n",
            f"<p>{inline_html(doc['intro'])}</p>\n"]
    for s in doc["sections"]:
        body.append(f"<section>\n<h2>{html.escape(s['number'])}. {html.escape(s['title'])}</h2>\n")
        in_list = False
        for line in s["lines"]:
            if line.startswith("• "):
                if not in_list:
                    body.append("<ul>\n")
                    in_list = True
                body.append(f"<li>{inline_html(line[2:])}</li>\n")
            else:
                if in_list:
                    body.append("</ul>\n")
                    in_list = False
                body.append(f"<p>{inline_html(line)}</p>\n")
        if in_list:
            body.append("</ul>\n")
        body.append("</section>\n")
    return page(doc["title"], "".join(body))


def build():
    consts = const_strings(CONSTANTS)
    docs, version, updated = parse(SRC.read_text(encoding="utf8"), consts)
    assert version and updated and set(docs) == {"kPrivacyPolicy", "kTermsOfService"}, "could not read legal_content.dart"
    files = {}
    names = {"kPrivacyPolicy": "privacy-policy", "kTermsOfService": "terms-of-service"}
    for key, stem in names.items():
        files[f"{stem}.md"] = to_markdown(docs[key], updated, version)
        files[f"{stem}.html"] = to_html(docs[key], updated, version)
    index = (
        f"<h1>{html.escape(consts['kAppName'])}</h1>\n<p class=\"meta\">Last updated: {html.escape(updated)}</p>\n"
        "<ul>\n<li><a href=\"privacy-policy.html\">Privacy Policy</a></li>\n"
        "<li><a href=\"terms-of-service.html\">Terms of Service</a></li>\n</ul>\n"
    )
    files["index.html"] = page(f"{consts['kAppName']}: legal", index)
    return files


def main():
    files = build()
    if "--check" in sys.argv:
        stale = [n for n, c in files.items() if not (OUT / n).exists() or (OUT / n).read_text(encoding="utf8") != c]
        if stale:
            print("Out of date:", ", ".join(stale))
            sys.exit(1)
        print("Hosted legal copies are up to date.")
        return
    OUT.mkdir(parents=True, exist_ok=True)
    for name, content in files.items():
        (OUT / name).write_text(content, encoding="utf8")
        print("wrote", (OUT / name).relative_to(ROOT))


if __name__ == "__main__":
    main()
