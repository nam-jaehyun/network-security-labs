"""접속한 출발지 주소를 응답으로 보내는 작은 서버. usage: python3 port.py <포트> [주소]"""
import socketserver, sys
class H(socketserver.BaseRequestHandler):
    def handle(self): self.request.sendall(f"접속한 출발지: {self.client_address[0]}\n".encode())
class S(socketserver.ThreadingTCPServer): allow_reuse_address = True
S((sys.argv[2] if len(sys.argv) > 2 else "", int(sys.argv[1])), H).serve_forever()
