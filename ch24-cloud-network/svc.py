"""실습용 웹 서버. app은 URL을 받아 대신 가져오는 기능(/preview?url=)이 있다. usage: python3 svc.py <이름> <포트,포트>"""
import http.server, sys, threading, urllib.parse, urllib.request
name = sys.argv[1]
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        q = urllib.parse.parse_qs(urllib.parse.urlparse(self.path).query)
        if name == "app" and "url" in q:
            try: b = urllib.request.urlopen(q["url"][0], timeout=2).read()
            except Exception as e: b = f"가져오지 못했다: {e}\n".encode()
        else: b = f"{name} 서버의 {self.server.server_port}번\n".encode()
        self.send_response(200); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def log_message(self, *a): pass
for p in sys.argv[2].split(","): threading.Thread(target=http.server.ThreadingHTTPServer(("", int(p)), H).serve_forever).start()
