"""규칙표(csv)를 nftables 규칙으로 바꾼다. 허용 이유와 담당을 comment로 남긴다. usage: python3 make.py policy.csv > rules.nft"""
import csv, sys
print("flush ruleset\ntable inet zones {\n  chain transit {\n    type filter hook forward priority 0; policy drop;\n    ct state vmap { established : accept, related : accept, invalid : drop }")
for r in csv.DictReader(open(sys.argv[1], encoding="utf-8")):
    to = "" if r["목적지"] == "*" else f'oifname "{r["목적지"]}" '; port = "" if r["포트"] == "*" else f'tcp dport {r["포트"]} '
    print(f'    iifname "{r["출발지"]}" {to}{port}counter accept comment "{r["허용 이유"] or "?"} / {r["담당"] or "?"}"')
print("    counter\n  }\n}")
