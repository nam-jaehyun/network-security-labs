"""사건 당일(case)과 전날(before)의 트래픽을 흉내 낸 pcap 파일을 만든다. 네트워크로는 아무것도 보내지 않는다. 사고는 가상의 것이다.
usage: python3 mkcase.py"""
import logging, os, random
logging.getLogger("scapy").setLevel(logging.ERROR)
from scapy.all import DNS, DNSQR, DNSRR, IP, TCP, UDP, Ether, Raw, wrpcap
WEB, APP, DB, NS, PC = "172.16.10.10", "172.16.11.10", "172.16.12.10", "172.16.20.53", "172.16.20.21"
E = Ether(src="02:00:00:00:00:01", dst="02:00:00:00:00:02"); DAY = {"before": 1797778800, "case": 1797865200}      # 2026-12-21, 22 0시 (KST)
FILE, PC2 = "172.16.11.30", "172.16.20.33"
rnd = random.Random(26); os.makedirs("pcap", exist_ok=True); port = [20000]

def tcp(t, src, dst, dport, up, down):
    """연결 수립, 요청(up), 응답(down), 종료. 큰 데이터는 1400바이트씩 나눈다"""
    port[0] = 20000 + (port[0] - 19999) % 40000; p = port[0]; out = []; q, a = rnd.randrange(2**30), rnd.randrange(2**30); q0 = q
    def add(c, flags, data=b""):
        nonlocal q, a
        k = E / (IP(src=src, dst=dst) / TCP(sport=p, dport=dport, flags=flags, seq=q, ack=a) if c else IP(src=dst, dst=src) / TCP(sport=dport, dport=p, flags=flags, seq=a, ack=q)); k = k / Raw(data) if data else k
        k.time = t + len(out) * 0.004; out.append(k); n = len(data) + (1 if set(flags) & set("SF") else 0)
        if c: q += n
        else: a += n
    a0 = a; a = 0; add(1, "S"); a = a0; add(0, "SA"); add(1, "A")
    for c, data in ((1, up), (0, down)):
        for i in range(0, len(data), 1400):
            add(c, "PA", data[i:i + 1400])
            if i % 5600 == 4200: add(not c, "A")
        add(not c, "A")
    add(1, "FA"); add(0, "FA"); add(1, "A"); return out

def http(t, src, method, uri, code="200 OK", body=b"", size=800, ua="Mozilla/5.0", ctype="text/html", dst=WEB, dport=80, host="www.market.example.com"):
    req = f"{method} {uri} HTTP/1.1\r\nHost: {host}\r\nUser-Agent: {ua}\r\nContent-Length: {len(body)}\r\n\r\n".encode() + body
    return tcp(t, src, dst, dport, req, f"HTTP/1.1 {code}\r\nContent-Type: {ctype}\r\nContent-Length: {size}\r\n\r\n".encode() + b"x" * size)

def dns(t, src, name, ip):
    port[0] += 1; q = E / IP(src=src, dst=NS) / UDP(sport=port[0], dport=53) / DNS(id=port[0], rd=1, qd=DNSQR(qname=name)); r = E / IP(src=NS, dst=src) / UDP(sport=53, dport=port[0]) / DNS(id=port[0], qr=1, ra=1, qd=DNSQR(qname=name), an=DNSRR(rrname=name, ttl=300, rdata=ip)); q.time = t; r.time = t + 0.02; return [q, r]

def normal(day):
    t0, out = DAY[day], []
    for _ in range(300):                                            # 고객의 접속
        h = min(23.9, max(0, rnd.choice([rnd.gauss(13, 3), rnd.gauss(21, 1.5)]))); t = t0 + h * 3600; c = f"192.0.2.{rnd.randrange(10, 200)}"
        out += http(t, c, "GET", rnd.choice(["/", "/items/7", "/items?q=spring", "/cart"]), size=rnd.randrange(500, 6000)); out += http(t + 0.1, WEB, "GET", "/api/items", size=500, ua="nginx", ctype="application/json", dst=APP, dport=8080, host="app.market.example.com"); out += tcp(t + 0.2, APP, DB, 5432, b"s" * 150, b"r" * 400)
    for n in range(9):                                              # 새벽에 접속한 고객
        t = t0 + rnd.random() * 5400; c = f"192.0.2.{210 + n}"
        for i in range(rnd.randrange(1, 5)): out += http(t + i * 20, c, "GET", rnd.choice(["/", "/items/7", "/items/12", "/cart"]), size=rnd.randrange(500, 6000))
        if n % 4 == 0: out += http(t + 95, c, "GET", "/favicon.ico", "404 Not Found", size=60)
    for n in range(8):                                              # 비밀번호를 한두 번 틀리는 고객
        t = t0 + 10 * 3600 + n * 1800; c = f"192.0.2.{40 + n}"
        for i in range(rnd.randrange(1, 3)): out += http(t + i * 6, c, "POST", "/login", "401 Unauthorized", b"id=guest&pw=x", 40)
        out += http(t + 15, c, "POST", "/login", "200 OK", b"id=guest&pw=y", 60)
    for pc in ("172.16.20.21", PC2, "172.16.20.35"):                # 직원의 PC: 파일 서버와 웹
        for _ in range(25): t = t0 + 9 * 3600 + rnd.random() * 9 * 3600; out += dns(t, pc, rnd.choice(["news", "mail", "map"]) + ".example.org", "192.0.2.250") + tcp(t + .1, pc, "192.0.2.250", 443, b"u" * 700, b"d" * 9000)
        for _ in range(6): t = t0 + 9 * 3600 + rnd.random() * 9 * 3600; out += tcp(t, pc, FILE, 445, b"o" * 400, b"f" * 20000)
    out += tcp(t0 + 2 * 3600, DB, "172.16.99.20", 22, b"b" * 900000, b"k" * 2000); return out       # 새벽 2시의 백업

def case(t0):
    A, B, C2 = "203.0.113.50", "203.0.113.61", "203.0.113.77"; H = 3600; out = []
    for i, u in enumerate(["/debug", "/backup.zip", "/upload", "/.git/config", "/test", "/old"]): out += http(t0 + 1 * H + 780 + i * 3, A, "GET", u, "200 OK" if u == "/upload" else "404 Not Found", size=180, ua="curl/8.5.0")
    for i in range(24): out += http(t0 + 1 * H + 1500 + i * 5, A, "POST", "/login", "200 OK" if i == 23 else "401 Unauthorized", b"id=manager&pw=%d" % i, 60 if i == 23 else 40, ua="curl/8.5.0")
    out += http(t0 + 1 * H + 1800, A, "POST", "/upload", body=b"text for practice " * 250, size=50, ua="curl/8.5.0")
    for k in range(int((9.5 * H - (1 * H + 1920)) // 300)): out += tcp(t0 + 1 * H + 1920 + k * 300 + (rnd.uniform(-15, 15) if k else 0), WEB, C2, 443, b"h" * 260, b"n" * 120)      # 약 5분 간격의 비콘
    out += dns(t0 + 1 * H + 1915, WEB, "files.example.net", C2)
    for i, ip in enumerate([APP, "172.16.11.20", FILE, DB, "172.16.12.20"]): out += tcp(t0 + 2 * H + 1200 + i * 4, WEB, ip, 22, b"", b"")                       # 내부 서버 스캔
    out += tcp(t0 + 2 * H + 1500, WEB, DB, 5432, b"s" * 300, b"r" * 2400000)
    out += tcp(t0 + 3 * H + 120, WEB, C2, 443, b"z" * 2600000, b"ok" * 100)
    out += dns(t0 + 9 * H + 2400, PC2, "files.example.net", B) + tcp(t0 + 9 * H + 2402, PC2, B, 443, b"g" * 300, b"p" * 40000)                                   # 같은 도메인을 조회한 직원 PC
    for k in range(6): out += tcp(t0 + 9 * H + 2700 + k * 300 + rnd.uniform(-15, 15), PC2, B, 443, b"h" * 260, b"n" * 120)
    return out

for d in ("before", "case"):
    k = normal(d) + (case(DAY[d]) if d == "case" else []); k = [x for x in k if x.time < DAY[d] + (10 * 3600 + 1800 if d == "case" else 86400)]; k.sort(key=lambda x: x.time); wrpcap(f"pcap/{d}.pcap", k); print(f"{d}.pcap: 패킷 {len(k):,}개, {os.path.getsize(f'pcap/{d}.pcap') / 1e6:.1f}MB")
