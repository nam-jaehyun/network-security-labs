"""워커가 4개인 웹 서버. / 는 5ms, /search 는 200ms가 걸리고, /big 은 2MB를 보낸다."""
import http.server, socketserver, threading, time
WORKERS = threading.Semaphore(4); COST = {"/": 0.005, "/search": 0.2, "/big": 0.005}; BIG = b"x" * 2_000_000
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        path = self.path.split("?")[0]
        with WORKERS: time.sleep(COST.get(path, 0.005))
        body = BIG if path == "/big" else b"ok\n"
        self.send_response(200); self.send_header("Content-Length", str(len(body))); self.end_headers(); self.wfile.write(body)
    def log_message(self, *a): pass
class S(socketserver.ThreadingTCPServer): allow_reuse_address = True; daemon_threads = True; request_queue_size = 256
S(("", 80), H).serve_forever()
