"""규칙을 패킷 파일마다 실행해 기대한 경고와 비교한다. 오탐이나 미탐이 있으면 종료 코드가 1이고, 시험을 하지 못하면 2다.
usage: python3 check.py rules/v1.rules [--join]     --join: 경고(1000102)가 난 클라이언트가 그 뒤에 로그인했는지 로그(eve.json)에서 찾아 1000103으로 센다"""
import csv, json, os, subprocess, sys, tempfile
from datetime import datetime

def when(e): return datetime.strptime(e["timestamp"], "%Y-%m-%dT%H:%M:%S.%f%z")

def join(ev):
    """실패 횟수가 임계값에 이른 주소가 300초 안에 로그인에 성공했으면 참"""
    bad = [(e["dest_ip"], when(e)) for e in ev if e["event_type"] == "alert" and e["alert"]["signature_id"] == 1000102]
    ok = [(e["src_ip"], when(e)) for e in ev if e["event_type"] == "http" and e["http"].get("http_method") == "POST" and e["http"].get("url") == "/login" and e["http"].get("status") == 200]
    return any(a == b and 0 <= (t - s).total_seconds() <= 300 for a, s in bad for b, t in ok)

rule, hit, false, miss = sys.argv[1], 0, 0, 0
for r in csv.DictReader(open("expect.csv")):
    want = set((r["sids"] or "").split())
    pcap = f"pcap/{r['file']}.pcap"
    if not os.path.exists(pcap): print(f"패킷 파일이 없다: {pcap} (python3 mkpcap.py를 먼저 실행한다)"); sys.exit(2)
    with tempfile.TemporaryDirectory() as d:
        p = subprocess.run(["suricata", "--runmode", "single", "-c", "/etc/suricata/suricata.yaml", "-S", rule, "-r", pcap, "-l", d, "-k", "none", "--set", "unix-command.enabled=no"], capture_output=True, text=True)
        if p.returncode: print("Suricata가 오류로 끝났다:", next((l for l in p.stderr.splitlines() if l.startswith("E:")), "")[:110]); sys.exit(2)
        ev = [json.loads(l) for l in open(os.path.join(d, "eve.json"))]
    got = {str(e["alert"]["signature_id"]) for e in ev if e["event_type"] == "alert"}
    if "--join" in sys.argv and join(ev): got.add("1000103")
    hit += len(want & got); false += len(got - want); miss += len(want - got); s = ", ".join(n for n, x in (("오탐", got - want), ("미탐", want - got)) if x) or "맞음"
    print(f"{r['file']:<14} 기대 {' '.join(sorted(want)) or '-':<16} 결과 {' '.join(sorted(got)) or '-':<16} {s}")
print(f"정탐 {hit}, 오탐 {false}, 미탐 {miss}"); sys.exit(1 if false or miss else 0)
