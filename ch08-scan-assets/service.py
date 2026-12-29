"""점검 대상이 되는 가짜 서비스. 배너만 흉내 내고 실제 기능은 없다. usage: python3 service.py <포트> <종류:버전>"""
import socket, ssl, sys, threading
port, spec = int(sys.argv[1]), sys.argv[2]; kind, ver = spec.split(":")
HELLO = {"ssh": f"SSH-2.0-{ver}\r\n", "smtp": f"220 mail.market.example.com ESMTP {ver}\r\n", "ftp": f"220 ({ver.replace('-', ' ')})\r\n", "telnet": "NAS login: "}
def talk(c):
    try:
        c.settimeout(5)
        if kind == "https": c = CTX.wrap_socket(c, server_side=True)
        if kind in HELLO: c.sendall(HELLO[kind].encode()); c.recv(1024)
        elif kind.startswith("http"): c.recv(2048); c.sendall(f"HTTP/1.0 200 OK\r\nServer: {ver}\r\nContent-Type: text/html\r\n\r\n<title>market</title>\n".encode())
        else: c.recv(1024)
    except OSError: pass
    finally: c.close()
if kind == "https": CTX = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); CTX.load_cert_chain("/run/ns8/crt", "/run/ns8/key")
s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); s.bind(("", port)); s.listen(64)
while True: threading.Thread(target=talk, args=(s.accept()[0],), daemon=True).start()
