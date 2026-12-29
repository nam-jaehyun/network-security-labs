"""연결을 맺고 첫 응답을 받기까지 걸린 시간을 방식마다 다섯 번 재어 중앙값을 낸다. usage: python3 speed.py"""
import socket, ssl, statistics as st, time
H = "www.market.example.com"
def once(v, sess=None):
    c = sess[0] if sess else ssl.create_default_context(cafile="/run/ns18/ca.crt")
    if not sess: c.minimum_version = c.maximum_version = v
    t = time.perf_counter(); s = socket.create_connection((H, 443)); s.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1); t1 = time.perf_counter(); w = c.wrap_socket(s, server_hostname=H, session=sess[1] if sess else None); t2 = time.perf_counter()
    w.sendall(f"GET / HTTP/1.1\r\nHost: {H}\r\nConnection: close\r\n\r\n".encode()); w.recv(4096); t3 = time.perf_counter(); r = (t1 - t, t2 - t1, t3 - t2, (c, w.session), w.session_reused); w.close(); return r
def show(n, R): a = [st.median(x[i] for x in R) * 1000 for i in range(3)]; print(f"{n}{' ' * (14 - len(n) - 2 * n.count('재개'))} TCP {a[0]:4.0f}ms   TLS {a[1]:4.0f}ms ({a[1] / 50:.0f}-RTT)   첫 응답 {a[2]:4.0f}ms   전체 {sum(a):4.0f}ms")
show("TLS 1.2", [once(ssl.TLSVersion.TLSv1_2) for _ in range(5)]); show("TLS 1.3", [once(ssl.TLSVersion.TLSv1_3) for _ in range(5)])
f = once(ssl.TLSVersion.TLSv1_2); show("TLS 1.2 재개", [once(None, f[3]) for _ in range(5)])
