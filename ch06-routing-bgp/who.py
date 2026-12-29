"""어느 라우터에 도착했는지 알려 주는 작은 웹 서버. usage: python3 who.py <이름>"""
import http.server, sys
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200); self.end_headers(); self.wfile.write(f"{sys.argv[1]} 라우터가 응답했다\n".encode())
http.server.HTTPServer(("198.51.100.10", 80), H).serve_forever()
