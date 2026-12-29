"""WireGuard 포트에 인증되지 않은 메시지를 보내 응답이 오는지 본다. 비교를 위해 닫힌 포트(51821)에도 보낸다. usage: python3 knock.py 203.0.113.10"""
import os, socket, sys
fake = b"\x01\0\0\0" + os.urandom(144)      # 길이(148바이트)와 형식 번호만 맞춘 첫 메시지. MAC이 틀리다
for port, name, data in ((51820, "임의의 문자열", b"hello"), (51820, "형식만 맞춘 첫 메시지", fake), (51821, "닫힌 포트에 보낸 문자열", b"hello")):
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.settimeout(1.5); s.connect((sys.argv[1], port)); s.send(data)
    try: r = f"응답 {len(s.recv(200))}바이트"
    except socket.timeout: r = "응답 없음"
    except ConnectionRefusedError: r = "ICMP Port Unreachable (포트가 닫혀 있다)"
    print(f"{port} {name} → {r}")
