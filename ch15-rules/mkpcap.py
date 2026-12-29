"""규칙을 시험할 패킷 파일을 만든다. 네트워크로는 아무것도 보내지 않는다. usage: python3 mkpcap.py"""
import logging, os
logging.getLogger("scapy").setLevel(logging.ERROR)
from scapy.all import DNS, DNSQR, IP, TCP, UDP, Ether, Raw, wrpcap
WEB, DNSS = "172.16.10.10", "172.16.20.53"; os.makedirs("pcap", exist_ok=True); port = [40000]; E = Ether(src="02:00:00:00:00:01", dst="02:00:00:00:00:02")

def web(src, method, uri, status="200 OK", body="", answer="ok", t=0.0, ua="Mozilla/5.0"):
    """3-way Handshake부터 연결 종료까지, 한 연결에 HTTP 요청 하나"""
    port[0] += 1; p = port[0]; out = []; q, a = 1000, 5000
    req = f"{method} {uri} HTTP/1.1\r\nHost: www.market.example.com\r\nUser-Agent: {ua}\r\nContent-Length: {len(body.encode())}\r\n\r\n{body}".encode(); res = f"HTTP/1.1 {status}\r\nContent-Type: text/plain\r\nContent-Length: {len(answer.encode())}\r\n\r\n{answer}".encode()
    def add(up, flags, seq, ack, data=b""):
        k = E / (IP(src=src, dst=WEB) / TCP(sport=p, dport=80, flags=flags, seq=seq, ack=ack) if up else IP(src=WEB, dst=src) / TCP(sport=80, dport=p, flags=flags, seq=seq, ack=ack)); k = k / Raw(data) if data else k; k.time = 1700000000 + t + len(out) * 0.01; out.append(k)
    add(1, "S", q, 0); add(0, "SA", a, q + 1); add(1, "A", q + 1, a + 1); add(1, "PA", q + 1, a + 1, req); add(0, "PA", a + 1, q + 1 + len(req), res); add(1, "A", q + 1 + len(req), a + 1 + len(res)); add(1, "FA", q + 1 + len(req), a + 1 + len(res)); add(0, "FA", a + 1 + len(res), q + 2 + len(req)); add(1, "A", q + 2 + len(req), a + 2 + len(res))
    return out

def dns(src, name, t=0.0):
    port[0] += 1; k = E / IP(src=src, dst=DNSS) / UDP(sport=port[0], dport=53) / DNS(rd=1, qd=DNSQR(qname=name)); k.time = 1700000000 + t; return [k]

C, B, IN = "198.51.100.20", "203.0.113.50", "172.16.11.10"
S = {
    "n1-shop": web(C, "GET", "/items?q=spring") + web(C, "GET", "/items/7", t=1),
    "n2-help": web(C, "GET", "/help?topic=admin", t=0) + web(C, "POST", "/review", body="admin page is nice", t=1),
    "n3-login": sum((web(C, "POST", "/login", s, "id=kim&pw=x", t=i * 4) for i, s in enumerate(["401 Unauthorized", "401 Unauthorized", "200 OK"])), []),
    "n4-dns": dns(IN, "db.market.example.com") + dns(IN, "d111111abcdef8.cdn.example.net", 1) + dns(IN, "img-7f3a9c2e5b8d4f1a6c0e-spring-sale.kr1.cdn.example.net", 2),
    "a1-admin": web(B, "GET", "/admin/users", "403 Forbidden"),
    "a2-admin-case": web(B, "GET", "/%61dmin/users", "403 Forbidden"),
    "a3-guess": sum((web(B, "POST", "/login", "401 Unauthorized", f"id=kim&pw={i}", t=i * 0.5) for i in range(12)), []),
    "a4-guess-ok": sum((web(B, "POST", "/login", "401 Unauthorized" if i < 11 else "200 OK", f"id=lee&pw={i}", t=i * 0.5) for i in range(12)), []),
    "a5-dns-long": sum((dns(IN, ("%02x" % i) * 25 + ".t.example.net", i * 0.3) for i in range(8)), []),
}
for n, k in S.items(): wrpcap(f"pcap/{n}.pcap", k)
print(f"패킷 파일 {len(S)}개: 정상 {sum(n[0] == 'n' for n in S)}개, 공격 {sum(n[0] == 'a' for n in S)}개")
