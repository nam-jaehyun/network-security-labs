"""규칙표를 읽고 고칠 곳을 찾는다. usage: python3 lint.py flat.csv [오늘 날짜]"""
import csv, datetime, sys
R = list(csv.DictReader(open(sys.argv[1], encoding="utf-8"))); today = sys.argv[2] if len(sys.argv) > 2 else datetime.date.today().isoformat(); n = 0
def say(i, r, why):
    global n; n += 1; print(f"{i}번 {r['출발지']} → {r['목적지']} {r['포트']}: {why}")
for i, r in enumerate(R, 1):
    if "*" in (r["목적지"], r["포트"]): say(i, r, "허용 범위가 너무 넓다 (모든 목적지나 모든 포트)")
    if not r["허용 이유"] or not r["담당"]: say(i, r, "허용 이유나 담당이 없다")
    if r["기한"] and r["기한"] < today: say(i, r, f"기한이 지났다 ({r['기한']})")
    if r["목적지"] in ("db", "*") and r["출발지"] not in ("app", "admin", "db"): say(i, r, "설계 원칙 위반: DB에는 app과 admin만 접속한다")
    for j, q in enumerate(R[:i - 1], 1):
        if q["출발지"] == r["출발지"] and q["목적지"] in (r["목적지"], "*") and q["포트"] in (r["포트"], "*"): say(i, r, f"중복 규칙: {j}번에 이미 포함된다")
print(f"규칙 {len(R)}개, 고칠 곳 {n}곳")
