# 16강 Zeek과 NetFlow

경고가 하나도 울리지 않은 새벽의 사고를 Flow 기록과 Zeek 로그만으로 조사합니다. 어제와 오늘을 비교해 처음 관찰된 연결을 찾고, 그 연결에서 시작해 침입 경로까지 추적합니다.

## 필요한 것

- 1강에서 준비한 실습 VM (Docker 포함)
- 추가 도구: `nfdump`, `python3-scapy`, `zeek/zeek:8.0` 이미지 (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `mkday.py` | 하늘마켓의 이틀 치 트래픽을 가정한 `pcap/day1.pcap`, `day2.pcap`을 만든다. 네트워크로는 아무것도 보내지 않는다 |
| `zeek.sh` | 패킷 파일(PCAP)을 Zeek으로 읽어 `log/<날>/`에 로그를 남긴다. 컨테이너는 네트워크 없이 실행한다 |
| `cut.sh` | Zeek 로그에서 필요한 필드만 출력한다 |
| `new.py` | 어제는 없었는데 오늘 새로 생긴 연결을 찾는다 |
| `sample.py` | 패킷을 10, 100, 1,000개마다 하나씩 샘플링했을 때 연결이 얼마나 보이는지 센다 |
| `size.sh` | PCAP과 Zeek 로그의 용량을 비교한다 |

## 실행 순서

### 1~2단계: 도구 설치, PCAP과 Zeek 로그 만들기

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch16-zeek-netflow ~/ch16 && cd ~/ch16
sudo apt install -y nfdump python3-scapy
sudo docker pull zeek/zeek:8.0
python3 mkday.py
sudo ./zeek.sh day1 day2
```

### 3단계: 연결 로그 읽기

```bash
./cut.sh day2 conn ts id.orig_h id.resp_h id.resp_p service orig_bytes resp_bytes conn_state | head -5
grep -vc '^#' log/day2/conn.log
```

### 4단계: Flow 기록에서 큰 전송 찾기

```bash
mkdir -p nf && nfpcapd -r pcap/day2.pcap -w nf > /dev/null 2>&1; ls nf | wc -l
TZ=KST-9 nfdump -R nf -q -o 'fmt:%ts %sa %sp %da %dp %pkt %byt' 'bytes > 1000000'
```

### 5단계: 어제와 비교해 새 연결 찾기

```bash
python3 new.py
```

### 6~7단계: 유출 직전의 연결 추적, 업로드 경로와 파일 정보 확인

```bash
./cut.sh day2 conn ts id.orig_h id.resp_h id.resp_p service orig_bytes resp_bytes | awk '$1>"03:00" && $1<"03:30"'
./cut.sh day2 dns ts id.orig_h query answers | grep '^03'
./cut.sh day2 http ts id.orig_h method uri status_code user_agent | awk '$1>"03:00" && $1<"03:30"'
U=$(./cut.sh day2 http uid ts uri method | awk '/upload/ && /POST/ {print $1}'); grep -l $U log/day2/*.log; ./cut.sh day2 files uid fuid mime_type seen_bytes source | grep $U
```

### 8~9단계: 샘플링 비율 비교, 용량 비교

```bash
python3 sample.py pcap/day2.pcap
./size.sh day2
```

### 10단계: 정리

```bash
cd ~ && rm -rf ~/ch16
sudo docker rmi zeek/zeek:8.0
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `permission denied ... docker.sock` | `sudo` 없이 실행했다 | `sudo ./zeek.sh day1 day2` |
| `No such file ... conn.log` | Zeek 로그를 만들지 않았다 | `sudo ./zeek.sh day1 day2` |
| 시각이 9시간 다르다 | 협정 세계시(UTC)로 표시된다 | Zeek 로그는 `cut.sh`로 보고, `nfdump`는 명령 앞에 `TZ=KST-9`를 붙인다 |
| `uid`가 슬라이드와 다르다 | Zeek이 실행할 때마다 새로 만든다 | 정상이다. 자기 화면의 값을 쓴다 |

## 주의

연결 로그는 다른 로그와 합치면 누가 언제 어디에 접속했는지를 드러내므로 개인정보가 될 수 있습니다. 실제 로그를 다룰 때는 조회할 수 있는 사람과 보관 기간을 정합니다.
