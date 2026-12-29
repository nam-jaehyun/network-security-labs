"""스캔 결과(nmap -oX)를 자산 목록과 비교한다. usage: python3 compare.py before.xml assets.csv"""
import csv, sys, xml.etree.ElementTree as ET

AUDIT = "172.16.10.200"      # 점검용 PC 자신은 비교하지 않는다
assets = {r["address"]: r for r in csv.DictReader(open(sys.argv[2], encoding="utf-8"))}
seen = set()
for host in ET.parse(sys.argv[1]).getroot().iter("host"):
    ip = host.find("address").get("addr")
    if ip == AUDIT: continue
    seen.add(ip)
    found = {p.get("portid") for p in host.iter("port") if p.find("state").get("state") == "open"}
    if ip not in assets:
        print(f"{ip:13} {'-':5} 목록에 없는 호스트, 열린 포트 {' '.join(sorted(found, key=int))}"); continue
    a = assets[ip]; listed = set(a["ports"].split()); result = []
    if found - listed: result.append(f"목록에 없는 포트 {' '.join(sorted(found - listed, key=int))} (담당 {a['owner']})")
    if listed - found: result.append(f"스캔에서 보이지 않는 포트 {' '.join(sorted(listed - found, key=int))}")
    print(f"{ip:13} {a['name']:5} {', '.join(result) or '목록과 같다'}")
for ip in assets:
    if ip not in seen: print(f"{ip:13} {assets[ip]['name']:5} 목록에는 있지만 스캔에서 보이지 않는 호스트")
