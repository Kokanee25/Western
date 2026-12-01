#!/usr/bin/env python3
"""Split a big doc into one file per `##` section (#1328): docs/LAYOUT.md -> docs/layout/<slug>.md,
docs/PARTS.md -> docs/parts/<slug>.md. Content moves verbatim; the old path keeps its preamble and
an index of links. Run once: python3 tools/split_doc.py docs/LAYOUT.md docs/layout [--drop-contents]"""
import re, sys, pathlib

src, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
lines = src.read_text().split("\n")
heads = [i for i, l in enumerate(lines) if l.startswith("## ")]
pre = lines[:heads[0]]
# the old hand-made Contents list is replaced by the file index
if "## Contents" in lines[heads[0]]:
    heads = heads[1:]
    pre = lines[:heads[0]]
    pre = pre[:pre.index("## Contents")]
def slug(t):
    t = t.split(" (")[0] if " (" in t else t
    return re.sub(r"[^a-z0-9]+", "-", t.lower()).strip("-")[:48]
seen, rows = set(), []
out.mkdir(exist_ok=True)
for n, h in enumerate(heads):
    end = heads[n + 1] if n + 1 < len(heads) else len(lines)
    title = lines[h][3:]
    s = slug(title)
    if s in seen:
        s = slug(title.replace(" (", " ")) 
    assert s not in seen, title
    seen.add(s)
    body = "\n".join(lines[h:end]).rstrip("\n") + "\n"
    (out / f"{s}.md").write_text(body)
    rows.append((title, f"{out.name}/{s}.md", len(body)))
idx = "\n".join(pre).rstrip("\n") + "\n\n## Sections (one file each; read the one you need)\n\n"
idx += "\n".join(f"- [{t}]({p})" for t, p, _ in rows) + "\n"
src.write_text(idx)
print(len(rows), "sections; biggest:", max(r[2] for r in rows), "bytes; index", len(idx))
