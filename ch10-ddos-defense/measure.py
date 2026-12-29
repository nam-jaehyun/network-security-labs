"""내 서버의 응답 시간과 처리량을 측정하는 부하 시험. usage: python3 measure.py <경로> <동시 요청 수> <초>"""
import os, sys, threading, time, urllib.request
HOST = os.environ.get("HOST", "198.51.100.10")
path, many, sec = sys.argv[1], int(sys.argv[2]), float(sys.argv[3]); took, limited, failed = [], [], []; start = time.time(); end = start + sec
def go():
    while time.time() < end:
        t = time.time()
        try: urllib.request.urlopen("http://" + HOST + path, timeout=10).read(); took.append(time.time() - t)
        except OSError as e: (limited if getattr(e, "code", 0) == 429 else failed).append(1); time.sleep(0.05)      # 거절당하면 잠시 쉰다
T = [threading.Thread(target=go) for _ in range(many)]; [t.start() for t in T]; [t.join() for t in T]; took.sort(); sec = time.time() - start      # 마지막 응답이 올 때까지 걸린 시간
bad = (f"  거절(429) {len(limited)}번" if limited else "") + (f"  실패 {len(failed)}번" if failed else "")
print(f"{path:8} 동시 {many:2}  초당 {len(took) / sec:6.1f}개  중앙값 {took[len(took) // 2] * 1000:5.1f}ms{bad}" if took else f"{path:8} 동시 {many:2}  성공한 요청 없음{bad}")
