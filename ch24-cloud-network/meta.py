"""실습용 메타데이터 서비스(169.254.169.254). 서버에 임시 자격 증명을 준다. 자격 증명은 가짜다. /run/ns24/imds 에 v2라고 적히면 토큰을 요구한다."""
import http.server, os, secrets
T = set()
class H(http.server.BaseHTTPRequestHandler):
    def out(self, c, b): b = b.encode(); self.send_response(c); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def do_PUT(self):
        if not self.headers.get("X-aws-ec2-metadata-token-ttl-seconds"): return self.out(400, "")
        t = secrets.token_hex(8); T.add(t); self.out(200, t)
    def do_GET(self):
        v2 = os.path.exists("/run/ns24/imds") and "v2" in open("/run/ns24/imds").read()
        if v2 and self.headers.get("X-aws-ec2-metadata-token") not in T: return self.out(401, "")
        self.out(200, '{"role": "app-role", "key": "PRACTICE-ONLY", "expires": "6h"}\n')
    def log_message(self, *a): pass
http.server.ThreadingHTTPServer(("169.254.169.254", 80), H).serve_forever()
