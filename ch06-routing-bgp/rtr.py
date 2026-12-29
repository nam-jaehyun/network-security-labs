"""모의 RPKI 캐시: roa.txt의 목록을 RTR 프로토콜(RFC 8210, 버전 1)로 라우터에 알려 준다."""
import ipaddress, os, socketserver, struct
ROA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "roa.txt")
def roas():
    for line in open(ROA, encoding="utf-8"):
        if line.strip() and not line.startswith("#"):
            prefix, maxlen, asn = line.split(); yield ipaddress.ip_network(prefix), int(maxlen), int(asn)
class Cache(socketserver.StreamRequestHandler):
    def handle(self):
        while head := self.rfile.read(8):
            ver, kind, _, size = struct.unpack("!BBHI", head); self.rfile.read(size - 8)
            if kind not in (1, 2): continue                                   # 1 Serial Query, 2 Reset Query
            self.wfile.write(struct.pack("!BBHI", ver, 3, 7, 8))              # Cache Response
            for net, maxlen, asn in roas():
                self.wfile.write(struct.pack("!BBHIBBBB4sI", ver, 4, 0, 20, 1, net.prefixlen, maxlen, 0, net.network_address.packed, asn))
            self.wfile.write(struct.pack("!BBHIIIII", ver, 7, 7, 24, 1, 3600, 600, 7200) if ver else struct.pack("!BBHII", ver, 7, 7, 12, 1))
class Server(socketserver.ThreadingTCPServer): allow_reuse_address = True
Server(("127.0.0.1", 3323), Cache).serve_forever()
