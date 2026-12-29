"""외부 사이트 흉내(HTTPS). usage: python3 site.py <인증서.pem>"""
import http.server, ssl, sys
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self): b = f"{self.headers['Host']} {self.path}\n".encode(); self.send_response(200); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def log_message(self, *a): pass
s = http.server.ThreadingHTTPServer(("", 443), H); c = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); c.load_cert_chain(sys.argv[1]); s.socket = c.wrap_socket(s.socket, server_side=True); s.serve_forever()
