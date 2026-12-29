# 15강 탐지 규칙 작성

정상 통신과 공격 통신을 담은 패킷 파일로 Suricata 규칙을 시험하면서 v1부터 v5까지 고쳐 나갑니다. 오탐을 줄이고, 횟수를 세고, 로그에서 여러 사건을 연결하고, 마지막에는 규칙을 고칠 때마다 자동으로 시험하는 방법까지 해 봅니다. 실행 결과의 "정탐"(True Positive)은 기대한 경고가 난 것, "오탐"(False Positive)은 나지 말아야 할 경고가 난 것, "미탐"(False Negative)은 기대한 경고가 나지 않은 것입니다. 마지막 줄의 수는 파일이 아니라 규칙 번호(sid)를 파일마다 센 것입니다.

## 필요한 것

- 1강에서 준비한 실습 VM
- 추가 도구: `suricata`, `python3-scapy`, `tcpdump` (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `mkpcap.py` | 시험용 패킷 파일 9개를 `pcap/`에 만든다. 네트워크로는 아무것도 보내지 않는다 |
| `rules/v1.rules` ~ `v5.rules` | 단계마다 고쳐 나가는 규칙 |
| `expect.csv` | 패킷 파일마다 나와야 하는 규칙 번호(sid) |
| `check.py` | 규칙을 파일마다 실행해 기대와 비교한다. `--join`을 주면 Suricata 로그(eve.json)에서 경고와 로그인 성공을 연결한다 |

## 실행 순서

### 1~2단계: 준비와 패킷 파일

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch15-rules ~/ch15 && cd ~/ch15
sudo apt install -y suricata python3-scapy tcpdump
sudo systemctl disable --now suricata    # 파일만 읽으므로 서비스는 꺼 둔다
python3 mkpcap.py
ls pcap
tcpdump -nr pcap/a3-guess.pcap 2>/dev/null | wc -l
```

### 3~8단계: 규칙 고쳐 나가기

```bash
python3 check.py rules/v1.rules
python3 check.py rules/v2.rules | grep -v '맞음$'
python3 check.py rules/v3.rules | grep -v '맞음$'
python3 check.py rules/v4.rules | grep -v '맞음$'
python3 check.py rules/v5.rules | grep -v '맞음$'
python3 check.py rules/v5.rules --join; echo "종료 코드 $?"
```

### 9단계: 문법이 틀린 규칙 검사하기

```bash
sed 's/content:"401"/content:401/' rules/v5.rules > bad.rules
python3 check.py bad.rules | grep -v '맞음$'
suricata -T -S bad.rules -l /tmp 2>&1 | grep -E '^E: (detect-parse|suricata)'; echo "종료 코드 ${PIPESTATUS[0]}"
suricata -T -S rules/v5.rules -l /tmp 2>&1 | tail -1
```

### 10단계: 실습 환경 정리

```bash
cd ~ && rm -rf ~/ch15
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `No module named 'scapy'` | scapy가 설치되지 않았다 | `sudo apt install python3-scapy` |
| `패킷 파일이 없다: pcap/...` | 시험용 패킷 파일을 만들지 않았다 | `python3 mkpcap.py`를 실행한다 |
| 미탐이 갑자기 늘었다 | 규칙이 문법 오류로 빠졌다 | `suricata -T -S <규칙> -l /tmp`로 확인한다 |
| `suricata`를 직접 실행하면 결과가 다르다 | 스레드가 여러 개라 처리 순서가 달라진다 | `check.py`처럼 `--runmode single`을 준다 |

## 주의

실제 서비스에서 받은 패킷 파일에는 개인정보가 들어 있습니다. 시험용 파일은 이 실습처럼 직접 만들어 쓰고, 받은 파일을 저장소에 올리지 않습니다.
