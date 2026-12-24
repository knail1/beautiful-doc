#!/usr/bin/env python3
"""Mobile overflow test for a beautiful-doc page.

Loads every tab at phone widths, with the page's own fonts and with a wide
fallback serif forced on the body, and reports any horizontal overflow and
every element that crosses the viewport edge (elements inside a scroll box
with overflow-x auto/scroll are ignored).

Usage: mobile_check.py PAGE.html [--widths 320,360,375,390,414] [--shots DIR]
Needs: pip install playwright && playwright install chromium
Exit code: 0 pass, 1 overflow found, 2 setup error.
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

WIDE_FONT_CSS = "body, body * { font-family: 'DejaVu Serif', 'Georgia', 'Times New Roman', serif !important; }"

OFFENDERS_JS = r"""
() => {
  const vw = document.documentElement.clientWidth;
  const inScrollBox = (el) => {
    for (let p = el.parentElement; p && p !== document.body; p = p.parentElement) {
      const ox = getComputedStyle(p).overflowX;
      if (ox === 'auto' || ox === 'scroll') return true;
    }
    return false;
  };
  const out = [];
  for (const el of document.body.querySelectorAll('*')) {
    const cs = getComputedStyle(el);
    if (cs.display === 'none' || cs.visibility === 'hidden') continue;
    const r = el.getBoundingClientRect();
    if (r.width === 0 && r.height === 0) continue;
    if ((r.right > vw + 0.5 || r.left < -0.5) && !inScrollBox(el)) {
      const id = el.id ? '#' + el.id : '';
      const cls = (typeof el.className === 'string' && el.className.trim()) ? '.' + el.className.trim().split(/\s+/).join('.') : '';
      out.push(`${el.tagName.toLowerCase()}${id}${cls} [${Math.round(r.left)}..${Math.round(r.right)}] ${(el.textContent || '').trim().slice(0, 50)}`);
    }
  }
  return {scrollWidth: document.documentElement.scrollWidth, clientWidth: vw, offenders: out.slice(0, 25), total: out.length};
}
"""

TABS_JS = r"""
() => Array.from(document.querySelectorAll('[role=tab]')).map((t, i) => i)
"""

LONGEST_P_JS = r"""
() => {
  let best = null, n = 0;
  for (const p of document.querySelectorAll('p, li')) {
    const r = p.getBoundingClientRect();
    if (r.height === 0) continue;
    const len = (p.textContent || '').length;
    if (len > n) { n = len; best = p; }
  }
  if (best) { best.scrollIntoView({block: 'center'}); best.setAttribute('data-mobile-check', 'longest'); }
  return n;
}
"""


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("page", type=Path)
    ap.add_argument("--widths", default="320,360,375,390,414")
    ap.add_argument("--shots", type=Path, default=None, help="screenshot folder (default: <page dir>/data/qa)")
    args = ap.parse_args()

    try:
        from playwright.sync_api import sync_playwright
    except ImportError:
        print("playwright missing: pip install playwright && playwright install chromium", file=sys.stderr)
        return 2
    if not args.page.is_file():
        print(f"not a file: {args.page}", file=sys.stderr)
        return 2

    url = args.page.resolve().as_uri()
    widths = [int(w) for w in args.widths.split(",") if w.strip()]
    shots = args.shots or args.page.resolve().parent / "data" / "qa"
    failed = 0
    errors: list[str] = []

    with sync_playwright() as pw:
        browser = pw.chromium.launch()
        for font_mode in ("own", "wide"):
            for w in widths:
                ctx = browser.new_context(viewport={"width": w, "height": 800}, is_mobile=True, has_touch=True, device_scale_factor=2)
                page = ctx.new_page()
                page.on("pageerror", lambda e: errors.append(str(e)))
                page.goto(url)
                if font_mode == "wide":
                    page.add_style_tag(content=WIDE_FONT_CSS)
                tabs = page.evaluate(TABS_JS) or [None]
                for t in tabs:
                    if t is not None:
                        page.locator("[role=tab]").nth(t).click()
                        page.wait_for_timeout(100)
                    res = page.evaluate(OFFENDERS_JS)
                    ok = res["scrollWidth"] <= res["clientWidth"] and res["total"] == 0
                    label = f"{font_mode:4} w={w} tab={t if t is not None else '-'}"
                    if ok:
                        print(f"PASS {label}")
                    else:
                        failed += 1
                        print(f"FAIL {label} scrollWidth={res['scrollWidth']} clientWidth={res['clientWidth']} offenders={res['total']}")
                        for o in res["offenders"]:
                            print(f"     {o}")
                if font_mode == "wide" and w == 375:
                    shots.mkdir(parents=True, exist_ok=True)
                    if tabs[0] is not None:
                        page.locator("[role=tab]").nth(0).click()
                    page.evaluate(LONGEST_P_JS)
                    shot = shots / "phone-375-longest-paragraph.png"
                    page.screenshot(path=str(shot))
                    print(f"screenshot: {shot}")
                ctx.close()
        browser.close()

    for e in sorted(set(errors)):
        print(f"JS error: {e}")
    if failed or errors:
        print(f"{failed} failing run(s), {len(set(errors))} JS error(s)")
        return 1
    print("all runs clean")
    return 0


if __name__ == "__main__":
    sys.exit(main())
