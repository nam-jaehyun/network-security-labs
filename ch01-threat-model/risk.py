#!/usr/bin/env python3
"""위협 목록(threats.csv)에 점수(가능성 × 영향)를 매겨 높은 순서로 출력한다. usage: python3 risk.py"""
import csv
rows = list(csv.DictReader(open("threats.csv", encoding="utf-8")))
for r in sorted(rows, key=lambda r: -int(r["가능성"]) * int(r["영향"])):
    print(int(r["가능성"]) * int(r["영향"]), r["흐름"], "|", r["위협"], "|", r["대책"])
