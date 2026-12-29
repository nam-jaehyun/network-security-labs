"""실습용 웹 서버. 요청 URI를 그대로 돌려주고, 받은 요청 수를 /count 로 알려 준다."""
import http.server
n = [0]
class H(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    def do_GET(self):
        if self.path == "/count": b = f"{n[0]}\n".encode(); n[0] = 0
        else: n[0] += 1; b = f"ok {self.path}\n".encode()
        self.send_response(200); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def log_message(self, *a): pass
http.server.ThreadingHTTPServer(("", 80), H).serve_forever()
