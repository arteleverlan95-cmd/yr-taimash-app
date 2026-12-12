#!/usr/bin/env python3
"""Печатает отчёт самотеста (JSON-строки от приложения) и возвращает код 1, если есть провалы."""
import json, sys
path, title = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else "")
md = sys.argv[3] if len(sys.argv) > 3 else None
try:
    lines = [json.loads(l) for l in open(path, encoding="utf-8") if l.strip()]
except FileNotFoundError:
    lines = []
out, bad = [f"### {title}", ""], 0
if not lines:
    out.append("❌ Приложение не прислало отчёт (не запустилось или зависло)")
    bad = 1
for d in lines:
    for r in d["results"]:
        mark = "✅" if r["pass"] else "❌"
        bad += not r["pass"]
        out.append(f"- {mark} {r['name']}" + (f" — `{r['info']}`" if r["info"] else ""))
out.append("")
text = "\n".join(out)
print(text)
if md:
    with open(md, "a", encoding="utf-8") as f:
        f.write(text + "\n")
sys.exit(1 if bad else 0)
