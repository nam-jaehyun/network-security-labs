"""웹 방화벽 로그에서 요청마다 걸린 규칙과 점수를 보여 준다. usage: sudo python3 waflog.py [로그 파일]"""
import re, sys
for part in open(sys.argv[1] if len(sys.argv) > 1 else "/run/ns13/waf/audit.log", encoding="utf-8", errors="replace").read().split("---Z--")[:-1]:
    ids = re.findall(r'\[id "(\d+)"\].*?\[msg "([^"]+)"', part); score = re.search(r"Total Score: (\d+)", part)
    print("점수", score.group(1) if score else "?"); [print(f"  {i} {m}") for i, m in ids if not i.startswith(("949", "980"))]
