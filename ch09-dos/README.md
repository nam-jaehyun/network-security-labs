# 9강 DoS와 DDoS

워커(Worker)가 4개뿐인 웹 서버의 처리 한계를 측정하고, 무거운 요청과 회선 포화가 다른 사용자의 응답 시간에 주는 영향을 확인합니다. 이어서 Flow 기록(NetFlow)에 섞인 세 가지 공격을 구분합니다. 공격 도구는 쓰지 않습니다.

응답 시간은 중앙값(Median)과 95번째 백분위수(P95)로 나타냅니다. `with.sh`의 출력은 사용자(`pc`)와 부하를 거는 기기(`load`)를 줄 앞에 표시합니다.

## 필요한 것

- 1강에서 준비한 실습 VM (추가로 설치할 것 없음)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `net.sh` | 라우터(rt), 사용자(pc), 부하를 거는 기기(load), 웹 서버(web)를 만들고 지운다. web이 보내는 속도는 20Mbps로 제한한다 |
| `shop.py` | 워커가 4개인 웹 서버. `/`는 5ms, `/search`는 200ms, `/big`은 2MB |
| `measure.py` | 동시 요청 수를 정해 처리량과 응답 시간을 측정한다 |
| `with.sh` | load가 부하를 거는 동안 사용자의 응답 시간을 측정한다 |
| `flows.csv` | 12분 동안의 Flow 기록(가상 데이터). 회선 용량은 70Mbps로 정했다 |
| `server.csv` | 같은 시간의 회선 사용률과 서버 지표(가상 데이터). 반개방 연결의 한도(SYN 큐)는 256개다 |
| `minute.py`, `who.py` | 1분 단위 요약, 한 구간의 자세한 분석 |

## 실행 순서

### 1단계: 실습 네트워크와 웹 서버 만들기

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch09-dos ~/ch09 && cd ~/ch09
sudo ./net.sh up
```

### 2~3단계: 평소 응답 시간과 처리량 측정

```bash
./on.sh pc python3 measure.py / 1 3
for n in 2 4 8 16 32; do ./on.sh load python3 measure.py / $n 4; done
```

### 4단계: 무거운 요청이 주는 영향

```bash
./with.sh /search 4
./with.sh /search 32
```

### 5단계: 회선 포화가 주는 영향

```bash
./on.sh load python3 measure.py /big 1 4
./with.sh /big 8
```

### 6~7단계: Flow 기록에서 공격 구분하기

```bash
python3 minute.py flows.csv
for m in 10:01 10:04 10:07 10:10; do echo "[$m]"; python3 who.py flows.csv $m; done
```

### 8단계: 서버 지표로 고갈된 자원 확인

```bash
column -s, -t -R 2,3,4,5,6,7,8 server.csv
```

| 열 | 뜻 |
|---|---|
| `link%` | 회선 사용률. Flow 기록의 Mbps를 용량 70Mbps로 나눈 값 |
| `half-open`, `established` | 반개방 연결 수, 맺어진 연결 수 |
| `worker%` | 워커 사용률 |
| `search`, `ms`, `orders` | 1분 동안의 검색 요청 수, 응답 시간(ms), 주문 수 |

### 9단계: 실습 환경 정리

```bash
sudo ./net.sh down
cd ~ && rm -rf ~/ch09
```

측정값은 VM의 성능에 따라 달라집니다. 늘고 줄어드는 경향이 같으면 정상입니다.

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `Cannot open network namespace "pc"` | 실습 네트워크가 없다 | `sudo ./net.sh up` |
| `모두 실패` | 웹 서버가 꺼졌다 | `sudo ./net.sh up`으로 새로 만든다 |
| 동시 수를 늘려도 처리량이 늘지 않는다 | 정상이다. 워커가 모두 바쁘다 | 응답 시간이 늘어나는지 본다 |

## 주의

`measure.py`는 내가 만든 서버(172.16.10.10)에만 요청합니다. 허가받지 않은 서비스에 부하를 걸면 장애를 일으킬 수 있고 처벌받을 수 있습니다.
