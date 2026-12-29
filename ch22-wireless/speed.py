"""WPA2 비밀번호 후보 하나를 계산하는(PBKDF2-SHA1 4096번) 속도를 이 컴퓨터에서 재고, 모두 대입하는 데 걸릴 시간을 추정한다. usage: python3 speed.py"""
import hashlib, time
t, n = time.perf_counter(), 0
while time.perf_counter() - t < 2: hashlib.pbkdf2_hmac("sha1", b"practice-%d" % n, b"market-guest", 4096, 32); n += 1
r = n / (time.perf_counter() - t); print(f"이 VM의 CPU 하나: 1초에 {r:,.0f}개"); gpu = 2_000_000
for name, k in (("숫자 8자리", 10**8), ("흔한 비밀번호 목록 1천만 개", 10**7), ("소문자와 숫자 8자리", 36**8), ("무작위 16자리 (소문자와 숫자)", 36**16)):
    def f(s): y = s / 3.15e7; return f"{s:,.0f}초" if s < 120 else f"{s / 60:,.0f}분" if s < 7200 else f"{s / 3600:,.0f}시간" if s < 172800 else f"{s / 86400:,.0f}일" if y < 1 else f"{y:,.0f}년" if y < 1e4 else f"{y / 1e8:,.0f}억 년"
    print(f"{name}: CPU 하나로 {f(k / r)}, 1초에 200만 개라면 {f(k / gpu)}")
