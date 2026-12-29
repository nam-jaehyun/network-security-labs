"""8일 치 연결 기록과 DNS 기록을 만든다(1~7일째는 정상 기록, 8일째에 이상 네 가지). 네트워크로는 아무것도 보내지 않는다. usage: python3 mklog.py"""
import csv, math, random
r = random.Random(17); H = 3600; DAY = 86400; conn, dns = [], []
PCS = [f"172.16.20.{i}" for i in range(21, 41)]; SITES = [f"198.51.100.{i}" for i in range(10, 70)]; NAMES = ["www", "img", "api", "mail", "news", "cdn", "shop", "map"]
def c(t, s, d, p, up, down): conn.append((round(t, 1), s, d, p, int(up), int(down)))
for day in range(8):
    week = day % 7 in (5, 6)                                                    # 6일째, 7일째는 주말
    for h in range(24):
        base = 120 + 100 * math.exp(-((h - 14) / 4) ** 2) + 160 * math.exp(-((h - 21) / 2) ** 2) if h > 6 else 40     # 고객의 시간대별 접속
        n = max(5, r.gauss(base * (1.3 if week else 1), 12))
        for _ in range(int(n)): c(day * DAY + h * H + r.random() * H, f"203.0.113.{r.randrange(1, 200)}", "172.16.10.10", 443, r.gauss(900, 200), abs(r.gauss(30000, 9000)))
    for pc in PCS:                                                              # 직원 PC: 낮에 웹을 사용한다
        for _ in range(0 if week else r.randrange(25, 45)):
            t = day * DAY + 9 * H + r.random() * 9 * H; s = r.choice(SITES); c(t, pc, s, 443, abs(r.gauss(4000, 2000)), abs(r.gauss(90000, 40000))); dns.append((round(t - .1, 1), pc, f"{r.choice(NAMES)}.site{r.randrange(40)}.example.org"))
    for k in range(24 * 12):                                                    # 앱 서버의 상태 확인: 5분마다 사내 감시 서버로
        c(day * DAY + k * 300 + r.uniform(-1, 1), "172.16.11.10", "172.16.99.30", 443, 420, 180)
    for pc in PCS[:8]:                                                          # 메신저: 약 1분마다 연결 유지 신호(Keepalive)를 보낸다
        for k in range(0 if week else 9 * 60): c(day * DAY + 9 * H + k * 60 + r.uniform(-3, 3), pc, "198.51.100.200", 443, 150, 90)
D = 7 * DAY                                                                     # 8일째
for k in range(1, 24 * 6): c(D + k * 600 + r.uniform(-60, 60), "172.16.20.33", "192.0.2.66", 443, 310 + r.randrange(20), 240)       # 1) 비콘
for k in range(600): dns.append((round(D + 13 * H + k * 5 + r.random(), 1), "172.16.20.27", "".join(r.choice("abcdefghijklmnopqrstuvwxyz234567") for _ in range(48)) + ".t.example.net"))      # 2) DNS 터널링
for k in range(6): c(D + 11 * H + k * 900, "172.16.20.38", "192.0.2.90", 443, 60_000_000 + r.randrange(9_000_000), 9000)      # 3) 대량 업로드
for _ in range(240): c(D + 4 * H + r.random() * H, f"203.0.113.{r.randrange(200, 250)}", "172.16.10.10", 443, 500, 700)       # 4) 새벽의 연결 급증
for k in range(300): dns.append((round(D + 10 * H + k * 20 + r.random(), 1), "172.16.20.22", "".join(r.choice("0123456789abcdef") for _ in range(20)) + ".cdn.example.com"))      # 터널링과 비슷한 정상 통신: CDN
conn.sort(); dns.sort()
for f, head, rows in (("conn.csv", "t,src,dst,port,up,down", conn), ("dns.csv", "t,src,name", dns)):
    with open(f, "w", newline="") as o: o.write(head + "\n"); csv.writer(o).writerows(rows)
print(f"conn.csv {len(conn):,}줄, dns.csv {len(dns):,}줄 (1~7일째는 정상 기록, 8일째에 이상이 있다)")
