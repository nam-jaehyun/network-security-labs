"""구역마다 다른 구역에 실제로 접속해 보고 표로 보여 준다. usage: python3 reach.py [구역: 그 구역이 침해됐을 때의 도달 범위]"""
import subprocess, sys
from concurrent.futures import ThreadPoolExecutor as Pool
Z = {"ext": ("203.0.113.50", [443]), "dmz": ("172.16.10.10", [443, 22]), "app": ("172.16.11.10", [8080, 22]), "db": ("172.16.12.10", [5432, 22]), "office": ("172.16.20.30", [445, 3389]), "admin": ("172.16.99.5", [22])}
def go(a, b, p): return a, b, p, subprocess.run(["sudo", "ip", "netns", "exec", a, "nc", "-z", "-w", "1", Z[b][0], str(p)], capture_output=True).returncode == 0
with Pool(16) as pool: R = [x for x in pool.map(lambda t: go(*t), [(a, b, p) for a in Z for b in Z if a != b for p in Z[b][1]]) if x[3]]
if len(sys.argv) < 2:
    print("출발지   " + "".join(f"{b:>12}" for b in Z))
    for a in Z: print(f"{a:9}" + "".join(f"{'·' if a == b else ','.join(str(p) for x, y, p, _ in R if (x, y) == (a, b)) or '-':>12}" for b in Z))
    print(f"접속되는 포트 조합 {len(R)}개")
else:
    seen, line = {sys.argv[1]}, [sys.argv[1]]; hop = 0
    while line:
        nxt = sorted({b for a, b, _, _ in R if a in line} - seen); hop += 1
        if nxt: print(f"{hop}단계: {', '.join(nxt)}")
        seen |= set(nxt); line = nxt
    print(f"{sys.argv[1]}에서 도달하는 구역 {len(seen) - 1}개, 바로 접속되는 포트 {sum(a == sys.argv[1] for a, *_ in R)}개")
