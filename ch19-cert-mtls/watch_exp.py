"""TLS 포트에 직접 접속해 인증서의 남은 기간을 확인한다. 기준보다 적게 남았으면 종료 코드가 1이다. usage: python3 watch_exp.py <이름> <며칠 전에 알릴지>"""
import socket, ssl, sys, time
h, d = sys.argv[1], float(sys.argv[2]); c = ssl.create_default_context(cafile="/run/ns19/root.crt")
try:
    with c.wrap_socket(socket.create_connection((h, 443), 5), server_hostname=h) as s: left = (ssl.cert_time_to_seconds(s.getpeercert()["notAfter"]) - time.time()) / 86400
except ssl.SSLCertVerificationError as e: print(f"{h}: 접속 실패 ({e.verify_message})"); sys.exit(2)
print(f"{h}: {left:.1f}일 남음 " + ("→ 갱신 필요" if left < d else "→ 갱신 불필요")); sys.exit(left < d)
