"""작은 웹 서버. 연결 대기 큐의 길이(backlog)를 일부러 8로 줄였다."""
import socket, threading
def talk(c):
    with c:
        c.recv(1024); c.sendall(b"HTTP/1.0 200 OK\r\n\r\nshop ok\n")
s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); s.bind(("", 80)); s.listen(8)
while True:
    c, _ = s.accept(); threading.Thread(target=talk, args=(c,), daemon=True).start()
