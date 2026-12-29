"""설정 파일을 읽어 보안 그룹은 서버마다, 인터넷 경로는 VPC 라우터에 넣는다. usage: sudo python3 apply.py good.json
public 목록의 서버는 공개 주소와 인터넷 게이트웨이 경로가 있어 양방향으로 통한다. app은 NAT로 나가기만 하고, db는 목록에 없으면 인터넷과 통하지 않는다."""
import json, subprocess, sys
IP = {"web": "10.20.1.10", "app": "10.20.2.10", "db": "10.20.3.10"}; C = json.load(open(sys.argv[1]))
def nft(ns, text): subprocess.run(["ip", "netns", "exec", ns, "nft", "-f", "-"], input=text, text=True, check=True)
def who(x): return "{ " + ", ".join(IP[s] for s, g in C["servers"].items() if x in g) + " }" if x in C["groups"] else x
for s, gs in C["servers"].items():
    R = {"in": [], "out": []}
    for g in gs:
        for d, side in (("in", "saddr"), ("out", "daddr")):
            for a, p in C["groups"][g][d]: R[d].append(f"ip {side} {who(a)} {'' if p == 'all' else f'tcp dport {p} '}ct state new log group 1 accept")
    nft(s, "table inet sg\ndelete table inet sg\ntable inet sg {\n" + "".join(f" chain {'c_' + d} {{ type filter hook {h} priority 0; policy drop;\n  iif lo accept\n  oif lo accept\n  ct state established,related accept\n  ip daddr 169.254.169.254 accept\n  ip saddr 169.254.169.254 accept\n" .replace("  iif lo accept\n" if d == "out" else "  oif lo accept\n", "") + "".join(f"  {r}\n" for r in R[d]) + "  ct state new log group 2 drop\n }\n" for d, h in (("in", "input"), ("out", "output"))) + "}\n")
pub = ", ".join(IP[s] for s in C["public"])
nft("vpc", "table inet route\ndelete table inet route\ntable inet route { chain r { type filter hook forward priority 0; policy accept;\n ct state established,related accept\n iifname igw ip daddr != { " + pub + " } drop\n oifname igw ip saddr != { " + pub + ", 10.20.2.0/24 } drop\n }\n}\n")
open("/run/ns24/imds", "w").write(C["imds"]); print(f"{sys.argv[1]}: 보안 그룹 {len(C['groups'])}개, 공개 서버 {', '.join(C['public'])}, IMDS{C['imds']}")
