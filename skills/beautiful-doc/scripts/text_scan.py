#!/usr/bin/env python3
"""Scan the visible text of an HTML page (or a Markdown/plain-text file) for
AI-writing tells and STE-style length limits.

Usage: text_scan.py FILE [--max-sentence 25] [--max-paragraph 6]
Exit code: 0 when clean, 1 when there are findings, 2 on usage error.
Standard library only.
"""
from __future__ import annotations

import argparse
import re
import sys
from html.parser import HTMLParser
from pathlib import Path

BLOCK_TAGS = {
    "p", "li", "td", "th", "figcaption", "caption", "h1", "h2", "h3", "h4",
    "h5", "h6", "blockquote", "dd", "dt", "summary", "label", "button",
    "div", "section", "article", "aside", "header", "footer", "tr", "pre",
}
SKIP_TAGS = {"script", "style", "noscript", "template", "svg", "code", "pre"}

AI_VOCAB = [
    "delve", "tapestry", "testament", "pivotal", "seamless", "seamlessly",
    "robust", "leverage", "leveraging", "utilize", "utilizing", "facilitate",
    "showcase", "showcasing", "underscore", "underscores", "vibrant",
    "realm", "landscape", "intricate", "meticulous", "meticulously",
    "commendable", "noteworthy", "garner", "bolster", "foster", "fostering",
    "embark", "holistic", "synergy", "paradigm", "crucial", "multifaceted",
    "ever-evolving", "game-changer", "cutting-edge", "unlock", "unleash",
    "elevate", "empower", "navigate", "streamline", "enhance", "comprehensive",
]
STOCK_PHRASES = [
    "it's important to note", "it is important to note", "it's worth noting",
    "it is worth noting", "in today's fast-paced", "in conclusion",
    "in summary", "plays a crucial role", "plays a vital role",
    "not only that", "let's dive", "dive into", "at the end of the day", "the world of",
    "when it comes to", "whether you're", "look no further",
    "i hope this helps", "great question", "as an ai", "rich tapestry",
    "ever-changing", "navigate the complexities", "key takeaways",
]
PLACEHOLDER_RE = re.compile(
    r"\[(?:insert|todo|tbd|placeholder|citation needed|source)[^\]]*\]|\bTODO\b|\bTBD\b|lorem ipsum|XX+%?|\{\{.*?\}\}",
    re.IGNORECASE,
)
DASH_RE = re.compile("[\u2014\u2015]|(?<=\\w) -- (?=\\w)")
SENT_SPLIT = re.compile(r"(?<=[.!?])[\"')\]]*\s+(?=[A-Z0-9\"'(])")


class VisibleText(HTMLParser):
    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.blocks: list[str] = []
        self.buf: list[str] = []
        self.skip = 0

    def flush(self) -> None:
        text = " ".join("".join(self.buf).split())
        if text:
            self.blocks.append(text)
        self.buf = []

    def handle_starttag(self, tag, attrs):
        if tag in SKIP_TAGS:
            self.skip += 1
        elif tag in BLOCK_TAGS or tag == "br":
            self.flush()

    def handle_endtag(self, tag):
        if tag in SKIP_TAGS:
            self.skip = max(0, self.skip - 1)
        elif tag in BLOCK_TAGS:
            self.flush()

    def handle_data(self, data):
        if not self.skip:
            self.buf.append(data)


def blocks_from(path: Path) -> list[str]:
    raw = path.read_text(encoding="utf-8", errors="replace")
    if path.suffix.lower() in {".html", ".htm"} or raw.lstrip().lower().startswith(("<!doctype", "<html")):
        parser = VisibleText()
        parser.feed(raw)
        parser.flush()
        return parser.blocks
    raw = re.sub(r"```.*?```", "", raw, flags=re.S)
    raw = re.sub(r"(?m)^\s*(?:[-*+]|\d+\.)\s+", "\n\n", raw)  # list items are their own blocks
    return [" ".join(b.split()) for b in re.split(r"\n\s*\n", raw) if b.strip()]


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("file", type=Path)
    ap.add_argument("--max-sentence", type=int, default=25)
    ap.add_argument("--max-paragraph", type=int, default=6)
    args = ap.parse_args()
    if not args.file.is_file():
        print(f"not a file: {args.file}", file=sys.stderr)
        return 2

    blocks = blocks_from(args.file)
    text = "\n".join(blocks)
    lower = text.lower()
    findings: list[str] = []

    for m in DASH_RE.finditer(text):
        ctx = text[max(0, m.start() - 30): m.end() + 30].replace("\n", " ")
        findings.append(f"em dash: ...{ctx}...")
    for m in PLACEHOLDER_RE.finditer(text):
        findings.append(f"placeholder: {m.group(0)!r}")

    vocab_hits = {}
    for w in AI_VOCAB:
        n = len(re.findall(rf"\b{re.escape(w)}\b", lower))
        if n:
            vocab_hits[w] = n
    if vocab_hits:
        findings.append("AI vocabulary: " + ", ".join(f"{w} x{n}" for w, n in sorted(vocab_hits.items())))
    for p in STOCK_PHRASES:
        if p in lower:
            findings.append(f"stock phrase: {p!r}")

    for b in blocks:
        sentences = [s for s in SENT_SPLIT.split(b) if len(s.split()) > 2]
        if len(sentences) > args.max_paragraph:
            findings.append(f"paragraph has {len(sentences)} sentences: {b[:80]}...")
        for s in sentences:
            n = len(s.split())
            if n > args.max_sentence:
                findings.append(f"sentence {n} words: {s[:100]}...")

    words = len(text.split())
    print(f"{args.file}: {len(blocks)} text blocks, {words} words")
    if not findings:
        print("clean")
        return 0
    for f in findings:
        print(" - " + f)
    print(f"{len(findings)} finding(s)")
    return 1


if __name__ == "__main__":
    sys.exit(main())
