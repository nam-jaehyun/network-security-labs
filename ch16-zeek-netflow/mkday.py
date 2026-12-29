"""하늘마켓의 이틀 치 트래픽을 가정한 PCAP을 만든다. 네트워크로는 아무것도 보내지 않는다. usage: python3 mkday.py"""
import logging, os, random
logging.getLogger("scapy").setLevel(logging.ERROR)
from scapy.all import DNS, DNSQR, DNSRR, IP, TCP, UDP, Ether, Raw, wrpcap
WEB, APP, DB, NS, PC = "172.16.10.10", "172.16.11.10", "172.16.12.10", "172.16.20.53", "172.16.20.21"
E = Ether(src="02:00:00:00:00:01", dst="02:00:00:00:00:02"); DAY = {1: 1796482800, 2: 1796569200}      # 2026-12-06, 07 0시 (KST)
rnd = random.Random(16); os.makedirs("pcap", exist_ok=True); port = [20000]

def tcp(t, src, dst, dport, up, down):
    """3-way Handshake, 요청(up), 응답(down), 연결 종료. 큰 데이터는 1400바이트씩 나눈다"""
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
    for _ in range(400):                                            # 고객: 낮과 저녁에 몰린다
        h = min(23.9, max(0, rnd.choice([rnd.gauss(13, 3), rnd.gauss(21, 1.5)]))); t = t0 + h * 3600; c = f"192.0.2.{rnd.randrange(10, 200)}"
        out += http(t, c, "GET", rnd.choice(["/", "/items/7", "/items?q=spring", "/cart"]), size=rnd.randrange(500, 9000)); out += http(t + 0.1, WEB, "GET", "/api/items", size=500, ua="nginx", ctype="application/json", dst=APP, dport=8080, host="app.market.example.com"); out += tcp(t + 0.2, APP, DB, 5432, b"s" * 150, b"r" * 400)
    for h in range(0, 24, 6): out += dns(t0 + h * 3600 + 60, WEB, "archive.example.org", "192.0.2.250") + tcp(t0 + h * 3600 + 61, WEB, "192.0.2.250", 443, b"u" * 900, b"d" * 60000)       # 업데이트 확인
    out += tcp(t0 + 2 * 3600, DB, "172.16.99.20", 22, b"b" * 1500000, b"k" * 2000)       # 새벽 2시의 백업
    return out

def night(t0):
    B = "203.0.113.50"; t = t0 + 3 * 3600; out = []
    for i, u in enumerate(["/debug", "/login", "/backup.zip", "/upload", "/test", "/.git/config"]): out += http(t + 60 + i * 2, B, "GET", u, "200 OK" if u == "/upload" else "404 Not Found", size=200, ua="curl/8.5.0")
    out += http(t + 300, B, "POST", "/upload", body=b"text for practice " * 300, size=60, ua="curl/8.5.0")
    out += dns(t + 720, WEB, "files.example.net", "203.0.113.77") + tcp(t + 721, WEB, "203.0.113.77", 443, b"z" * 3000000, b"ok" * 100)
    out += tcp(t + 600, WEB, DB, 5432, b"s" * 300, b"r" * 2800000)
    return out

for d in (1, 2):
    k = normal(d) + (night(DAY[2]) if d == 2 else []); k.sort(key=lambda x: x.time); wrpcap(f"pcap/day{d}.pcap", k); print(f"day{d}.pcap: 패킷 {len(k):,}개, {os.path.getsize(f'pcap/day{d}.pcap') / 1e6:.1f}MB")
