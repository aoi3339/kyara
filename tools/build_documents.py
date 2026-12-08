"""Rebuild HTML submission documents from the maintained content and layout.
The Figma text backup and application files are deliberately never overwritten.
Usage: python tools/build_documents.py
"""
from pathlib import Path
from html import escape
import json
import re

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "tools" / "document-content.json"
LAYOUT = ROOT / "tools" / "document-layout.template"


def render(document, template):
    sections = []
    for index, item in enumerate(document["sections"], 1):
        number = item.get("number", f"{index:02d}")
        sections.append(
            f'<section class="section" id="{item["id"]}"><header>'
            f'<span class="number">{number}</span>'
            f'<h2>{escape(item["title"])}</h2></header>{item["html"]}</section>'
        )
    values = {
        "title": escape(document["title"]),
        "lead": escape(document["lead"]),
        "number": document["number"],
        "prefix": "../" if document["folder"] else "./",
        "toc": "".join(f'<a href="#{s["id"]}">{escape(s["title"])}</a>' for s in document["sections"]),
        "sections": "\n".join(sections),
    }
    return re.sub(r"\{\{(\w+)\}\}", lambda match: values[match[1]], template)


def main():
    source = json.loads(SOURCE.read_text(encoding="utf-8"))
    template = LAYOUT.read_text(encoding="utf-8")
    for document in source["documents"]:
        folder = ROOT / document["folder"]
        folder.mkdir(exist_ok=True)
        (folder / "index.html").write_text(render(document, template), encoding="utf-8", newline="\n")
    print(f'Rebuilt {len(source["documents"])} HTML files; Figma backup and app unchanged.')


if __name__ == "__main__":
    main()
