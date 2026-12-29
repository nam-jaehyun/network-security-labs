"""하늘마켓 검색 화면 흉내. 받은 검색어를 그대로 돌려준다."""
import http.server, urllib.parse
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self): q = urllib.parse.parse_qs(urllib.parse.urlparse(self.path).query).get("q", [""])[0]; b = f"검색: {q}\n".encode(); self.send_response(200); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def log_message(self, *a): pass
http.server.ThreadingHTTPServer(("", 8080), H).serve_forever()
