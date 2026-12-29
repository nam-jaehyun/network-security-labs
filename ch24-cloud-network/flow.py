"""흐름 로그를 집계한다. usage: python3 flow.py [REJECT|ACCEPT]    sudo python3 flow.py reset: 지금까지의 기록을 지운다"""
import collections, re, sys, time
time.sleep(3)
if sys.argv[1:] == ["reset"]: open("/run/ns24/flow.txt", "w").close(); sys.exit()
C = collections.Counter()
for l in open("/run/ns24/flow.txt"):
    m = re.match(r"(\w+) (\w+) .*IP (\d+\.\d+\.\d+\.\d+)\.\d+ > (\d+\.\d+\.\d+\.\d+)\.(\d+)", l)
    if m and (len(sys.argv) < 2 or m[2] == sys.argv[1]): C[m[2], m[1], m[3], m[4], m[5]] += 1
for (a, s, f, t, p), n in sorted(C.items(), key=lambda x: (x[0][0], -x[1], x[0])): print(f"{a} {s:<4} {f:<13} → {t + ":" + p:<18} {n}번")
