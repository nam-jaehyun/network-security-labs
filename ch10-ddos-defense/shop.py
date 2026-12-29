"""워커가 4개인 원본 서버. / 는 5ms, /search 는 200ms가 걸린다. /count 는 받은 요청 수를 알려 주고 0으로 되돌린다."""
import http.server, socketserver, threading, time
WORKERS = threading.Semaphore(4); COST = {"/": 0.005, "/search": 0.2}; seen = [0]
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        path = self.path.split("?")[0]
        if path == "/count": body = f"{seen[0]}\n".encode(); seen[0] = 0
        else:
            seen[0] += 1
            with WORKERS: time.sleep(COST.get(path, 0.005))
            body = b"ok\n"
        self.send_response(200); self.send_header("Content-Length", str(len(body))); self.end_headers(); self.wfile.write(body)
    def log_message(self, *a): pass
class S(socketserver.ThreadingTCPServer): allow_reuse_address = True; daemon_threads = True; request_queue_size = 256
S(("", 80), H).serve_forever()
