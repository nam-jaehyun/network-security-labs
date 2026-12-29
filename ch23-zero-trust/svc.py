"""내부 서비스 다섯 개를 흉내 낸다. 게이트웨이가 헤더(X-User)에 적어 준 사용자 이름을 그대로 보여 준다."""
import http.server, threading
N = {8001: "게시판", 8002: "주문", 8003: "인사", 8004: "관리", 5432: "DB"}
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        b = f"{N[self.server.server_port]}: {self.headers.get('X-User') or '사용자 정보 없음'}\n".encode(); self.send_response(200); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def log_message(self, *a): pass
for p in N: threading.Thread(target=http.server.ThreadingHTTPServer(("", p), H).serve_forever).start()
