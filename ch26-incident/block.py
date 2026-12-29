"""침해지표 목록으로 nftables 차단 규칙을 만든다. 적용하기 전에 문법을 확인한다. usage: python3 block.py ioc.txt > block.nft; sudo nft -c -f block.nft"""
import re, sys
ip = [l.split()[0] for l in open(sys.argv[1]) if re.match(r"\d+\.\d+\.\d+\.\d+\b", l) and not l.startswith("172.16.")]; inside = [l.split()[0] for l in open(sys.argv[1]) if l.startswith("172.16.")]
print(f"""# 2026-12-22 사건 대응. 작성: 보안 담당, 재검토: 2027-01-22
table inet incident26 {{
  set outside {{ type ipv4_addr; elements = {{ {', '.join(ip)} }} }}
  set isolate {{ type ipv4_addr; elements = {{ {', '.join(inside)} }} }}
  chain stop {{
    type filter hook forward priority -10; policy accept;
    ip daddr @outside counter log prefix "inc26-out " drop
    ip saddr @outside counter drop
    ip saddr @isolate ip daddr != 172.16.99.0/24 counter drop
    ip daddr @isolate ip saddr != 172.16.99.0/24 counter drop
  }}
}}""")
