"""패킷을 N개마다 하나씩 뽑을 때(계통 샘플링) 연결이 얼마나 보이는지 센다. usage: python3 sample.py pcap/day2.pcap"""
import logging, sys
logging.getLogger("scapy").setLevel(logging.ERROR)
from scapy.all import IP, TCP, RawPcapReader, Ether
K = []
for raw, _ in RawPcapReader(sys.argv[1]):
    p = Ether(raw)
    if TCP in p: i, t = p[IP], p[TCP]; K.append((tuple(sorted([(i.src, t.sport), (i.dst, t.dport)])), len(raw)))
flows, total = len({k for k, _ in K}), sum(n for _, n in K); big = next(k for k, _ in K if "203.0.113.77" in (k[0][0], k[1][0]))
for n in (1, 10, 100, 1000):
    S = K[::n]; print(f"1/{n:<4} 보인 연결 {len({k for k, _ in S}):>5,} / {flows:,}   추정한 전송량 {sum(x for _, x in S) * n / 1e6:5.1f}MB   새벽의 큰 전송 {'보임' if any(k == big for k, _ in S) else '안 보임'}")
