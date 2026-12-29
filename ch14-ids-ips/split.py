"""한 요청을 여러 조각으로 나눠 보낸다(센서가 스트림을 재조립하는지 확인하는 용도). usage: python3 split.py <URI> <한 번에 보낼 바이트 수>"""
import socket, sys, time
s = socket.create_connection(("172.16.10.10", 80)); s.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1); r = f"GET {sys.argv[1]} HTTP/1.1\r\nHost: www.market.example.com\r\nConnection: close\r\n\r\n".encode(); n = int(sys.argv[2])
for i in range(0, len(r), n): s.sendall(r[i:i + n]); time.sleep(0.01)
s.settimeout(3)
try: print(s.recv(500).decode().split("\r\n\r\n")[-1].strip() or "응답 없이 연결이 끝났다")
except socket.timeout: print("응답이 없다 (3초 시간 초과)")
