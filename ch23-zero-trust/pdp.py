"""정책에 따라 판단하는 PDP와 로그인 처리. 요청마다 사용자, 기기, 기기 상태, 다중 인증을 함께 확인한다. 판단은 모두 기록한다."""
import hashlib, hmac, http.cookies, http.server, json, os, time, urllib.parse
P = "/run/ns23/"; KEY = os.urandom(32); DISABLED = P + "disabled"
USERS = {"kim": ("spring-7421", ["ops"], "482913"), "lee": ("autumn-1138", ["hr"], "175306")}      # 실습용. 마지막은 일회용 비밀번호를 흉내 낸 고정 값
def sign(s): return hmac.new(KEY, s.encode(), hashlib.sha256).hexdigest()[:32]
def judge(app, tok, dev):
    p = json.load(open(P + "policy.json")).get(app)
    if not p: return None, "정책이 없는 서비스다"
    try: user, mfa, t, sg = tok.split("."); ok = hmac.compare_digest(sg, sign(f"{user}.{mfa}.{t}"))
    except ValueError: ok = False
    if not ok: return None, "로그인하지 않았다"
    if time.time() - int(t) > 600: return user, "로그인한 지 10분이 지났다"
    if os.path.exists(DISABLED) and user in open(DISABLED).read().split(): return user, "비활성화된 계정이다"
    if "everyone" not in p["who"] and not set(p["who"]) & set(USERS[user][1]): return user, "이 서비스를 쓰는 부서가 아니다"
    st, _, dn = dev.partition(":"); name = dn.replace("CN=", "") if st == "SUCCESS" else ""; pos = json.load(open(P + "posture.json")).get(name)
    if p["device"] == "managed" and not pos: return user, "회사가 관리하는 기기가 아니다"
    if "patch_late" in p and (not pos or pos["patch_late"] > p["patch_late"]): return user, f"필수 업데이트를 {pos['patch_late']}일째 적용하지 않았다 (기준 {p['patch_late']}일)" if pos else "기기 상태를 알 수 없다"
    if p.get("disk") and not (pos and pos["disk"]): return user, "디스크가 암호화되어 있지 않다"
    if p["mfa"] and mfa != "1": return user, "다중 인증이 필요하다"
    return user, ""
class H(http.server.BaseHTTPRequestHandler):
    def out(self, code, body=b"", **h):
        self.send_response(code); [self.send_header(k.replace("_", "-"), v) for k, v in h.items()]; self.send_header("Content-Length", str(len(body))); self.end_headers(); self.wfile.write(body)
    def do_POST(self):
        q = dict(urllib.parse.parse_qsl(self.rfile.read(int(self.headers["Content-Length"])).decode())); u = USERS.get(q.get("user"))
        if not u or q.get("pw") != u[0] or ("otp" in q and q["otp"] != u[2]): return self.out(403, "로그인 실패\n".encode())
        s = f"{q['user']}.{int('otp' in q)}.{int(time.time())}"; self.out(200, f"{q['user']} 로그인{' (다중 인증)' if 'otp' in q else ''}\n".encode(), Set_Cookie=f"t={s}.{sign(s)}; Path=/; Secure; HttpOnly")
    def do_GET(self):
        c = http.cookies.SimpleCookie(self.headers.get("Cookie", "")); app, dev = self.headers.get("X-App", ""), self.headers.get("X-Device", ""); user, why = judge(app, c["t"].value if "t" in c else "", dev)
        with open(P + "decisions.log", "a") as f: f.write(json.dumps({"t": time.strftime("%H:%M:%S"), "user": user, "device": dev.partition("CN=")[2] or "(인증서 없음)", "from": self.headers.get("X-From"), "app": app, "ok": not why, "why": why}, ensure_ascii=False) + "\n")
        self.out(403 if why else 200, X_Why=why.encode().decode("latin-1"), X_User=user or "")
    def log_message(self, *a): pass
http.server.ThreadingHTTPServer(("127.0.0.1", 9000), H).serve_forever()
