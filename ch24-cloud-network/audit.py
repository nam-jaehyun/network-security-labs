"""설정 파일만 읽어 위험한 규칙을 찾는다. 서버에 접속하지 않는다. usage: python3 audit.py easy.json"""
import json, sys
C = json.load(open(sys.argv[1])); bad = []
ANY = ("0.0.0.0/0", "::/0")      # 인터넷 전체: IPv4와 IPv6
port = lambda p: "모든 포트" if p == "all" else f"{p}번"
for g, r in C["groups"].items():
    S = [s for s, x in C["servers"].items() if g in x]
    for a, p in r["in"]:
        if a in ANY:
            if p != 443: bad.append(("높음", f"{g}: 인터넷 전체({a})에 {port(p)} 공개 (서버 {', '.join(S)})"))
        elif "/" in a and int(a.split("/")[1]) <= 16: bad.append(("중간", f"{g}: 넓은 대역({a})에 {port(p)} 허용. 보안 그룹 참조로 좁힌다"))
    if any(a in ANY and p == "all" for a, p in r["out"]): bad.append(("중간", f"{g}: 아웃바운드가 모두 열려 있다"))
for s in C["public"]:
    if s != "web": bad.append(("높음", f"{s}: 공개 주소와 인터넷 게이트웨이 경로가 있다"))
if C["imds"] != "v2": bad.append(("높음", "IMDSv1 허용: 토큰 없이 자격 증명을 준다"))
for l, t in sorted(bad): print(l, t)
print(f"위험 {len(bad)}건"); sys.exit(bool(bad))
