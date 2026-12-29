"""내 서버의 처리 한계를 측정하는 부하 시험. usage: python3 measure.py <경로> <동시 요청 수> <초>"""
import sys, threading, time, urllib.request
path, many, sec = sys.argv[1], int(sys.argv[2]), float(sys.argv[3]); took = []; fail = []; start = time.time(); end = start + sec
def go():
    while time.time() < end:
        t = time.time()
        try: urllib.request.urlopen("http://172.16.10.10" + path, timeout=10).read(); took.append(time.time() - t)
        except OSError: fail.append(1); time.sleep(0.1)
T = [threading.Thread(target=go) for _ in range(many)]; [t.start() for t in T]; [t.join() for t in T]; took.sort(); sec = time.time() - start      # 마지막 응답이 올 때까지 걸린 시간
bad = f"  실패 {len(fail)}개" if fail else ""
print(f"{path:8} 동시 {many:3}  초당 {len(took) / sec:6.1f}개  중앙값 {took[len(took) // 2] * 1000:6.0f}ms  P95 {took[int(len(took) * .95)] * 1000:6.0f}ms{bad}" if took else "모두 실패")
