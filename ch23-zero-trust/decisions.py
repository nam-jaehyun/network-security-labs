"""판단 기록을 한 줄씩 보여 준다. usage: python3 decisions.py [마지막 몇 줄]"""
import json, sys
for l in open("/run/ns23/decisions.log", encoding="utf-8").read().splitlines()[-int(sys.argv[1] if len(sys.argv) > 1 else 10):]: d = json.loads(l); print(d["t"], d["user"] or "-", d["device"], d["from"], "→", d["app"], "허용" if d["ok"] else "거절: " + d["why"])
