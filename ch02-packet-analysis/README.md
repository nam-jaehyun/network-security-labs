# 2강 패킷 분석

사무실 쪽 라우터 포트에서 41초 동안 캡처한 파일(`samples/office.pcap`)을 tcpdump와 tshark로 읽고, 평소 통신에 섞인 이상한 통신 세 가지를 찾습니다.

## 필요한 것

- 1강에서 준비한 실습 VM(Docker와 Compose 설치)
- 1강 실습 네트워크가 실행 중이면 `~/ch01`에서 `docker compose down`으로 먼저 중지합니다.

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `samples/office.pcap` | 패킷 264개. 모두 실습 네트워크에서 만든 통신이며 비밀번호도 지어낸 값 |
| `t.sh` | 샘플 파일을 tshark로 읽는다 |
| `top.sh`, `ports.sh`, `beat.sh` | 보낸 양, 접속한 포트, 접속 간격을 정리한다 |
| `make-sample.sh` | 샘플 파일을 새로 만든다(약 60초). 숫자가 조금 달라진다 |
| `compose.yaml`, `Dockerfile`, `web.conf` | 1강과 같은 네트워크에 tshark를 더한 이미지 |

## 실행 순서

### 1단계: 준비

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch02-packet-analysis ~/ch02 && cd ~/ch02
docker compose up -d --build
```

### 2단계: 파일의 정보와 첫 패킷

```bash
docker compose exec rt capinfos -c -u -y /samples/office.pcap
./t.sh | head -4 | cut -c1-90
```

### 3단계: 캡처 필터로 SYN 고르기

```bash
docker compose exec rt tcpdump -nn -r /samples/office.pcap \
  'src host 172.16.20.30 and dst port 443 and tcp[13] == 2' | cut -c1-90
```

### 4단계: 16진수로 패킷 헤더 읽기

```bash
./t.sh -Y "frame.number==4" -x | head -5
./t.sh -Y "frame.number==4" -T fields -e eth.src -e ip.src -e ip.ttl \
  -e tcp.dstport -e tcp.flags.str -e tcp.window_size_value
```

### 5단계: 표시 필터로 요청 뽑기

```bash
./t.sh -Y http.request -T fields -e frame.number -e ip.src -e http.request.method \
  -e http.host -e http.request.uri
./t.sh -Y tls.handshake.type==1 -T fields -e frame.number -e ip.src \
  -e tls.handshake.extensions_server_name
```

### 6단계: 로그인 흐름 재조립하기

```bash
./t.sh -q -z follow,tcp,ascii,0 | sed -n "7,18p"
```

### 7단계: 왕복 시간과 재전송

```bash
./t.sh -Y "tcp.stream<4 && tcp.flags.syn==1 && tcp.flags.ack==1" -T fields \
  -e tcp.stream -e tcp.srcport -e tcp.analysis.ack_rtt
./t.sh -Y tcp.analysis.retransmission -T fields -e ip.dst -e tcp.dstport | sort | uniq -c
```

### 8단계: 세 가지 신호

```bash
./top.sh
./ports.sh
./beat.sh 172.16.20.66 9000
```

### 9단계: 실습 환경 정리

```bash
docker compose down
cd ~ && rm -rf ~/ch02
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| 아무것도 나오지 않음 | 조건이 너무 좁다 | 조건을 하나씩 빼 본다 |
| `can't parse filter expression` | tcpdump에 표시 필터의 문법을 썼다 | `host`, `port` 문법으로 바꾼다 |
| `was unexpected in this context` | tshark의 `-Y`에 캡처 필터의 문법을 썼다 | `ip.addr`, `tcp.port` 문법으로 바꾼다 |
| `service "rt" is not running` | 컨테이너가 중지됨 | `docker compose up -d` |
| `Pool overlaps with other one` | 이전 실습 네트워크가 실행 중 | `~/ch01`에서 `docker compose down` |

## 주의

실제 네트워크의 패킷에는 개인정보가 들어 있습니다. 승인받은 범위에서만 캡처하고, 정한 기간이 지나면 지웁니다.
