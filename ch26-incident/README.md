# 26강 종합: 침입 트래픽 분석

결제 회사의 전화 한 통에서 시작해, 통신 기록으로 하늘마켓의 침입 과정을 추적합니다. 증거를 보존하고, 침해지표(IoC)로 침입 경로를 추적하고, 타임라인을 만들고, 침해 범위를 확인하고, 탐지와 차단 규칙을 만들어 보고서로 마무리합니다. 트래픽과 사고는 모두 실습용으로 만든 것입니다.

## 필요한 것

- 1강에서 준비한 실습 VM (Docker 포함)
- 추가 도구: `suricata`, `python3-scapy`, `nftables`, `tcpdump`, `zeek/zeek:8.0` 이미지 (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `mkcase.py` | 사건 전날(before)과 사건 당일(case)의 pcap 파일을 만든다. 네트워크로는 아무것도 보내지 않는다 |
| `zeek.sh`, `cut.sh`, `logs.py` | pcap을 Zeek 로그로 바꾸고 읽는다 |
| `scope.py` | 침해지표(주소나 도메인)가 나타난 내부 기기를 모두 찾는다 |
| `first.py` | 전날에 없던 연결을 모은다 |
| `before.py` | 정한 시각까지 웹에 접속한 외부 주소를 실패가 많은 순서로 네 개 보여 준다 |
| `web.py` | 한 주소의 웹 요청을 시각 순서로 보여 준다 |
| `ioc.txt`, `timeline.py` | 침해지표 목록과, 이 목록으로 타임라인을 만드는 도구 |
| `watch.rules`, `try_rules.sh` | 새 탐지 규칙과, 두 날의 pcap에 적용하는 스크립트 |
| `block.py` | 침해지표 목록으로 nftables 차단 규칙을 만든다 |
| `report-template.md` | 침해사고 보고서 양식 |

## 실행 순서

### 1~2단계: 증거 보존, Zeek으로 로그 만들기

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch26-incident ~/ch26 && cd ~/ch26
sudo apt install -y suricata python3-scapy nftables tcpdump
sudo docker pull zeek/zeek:8.0
python3 mkcase.py
sha256sum pcap/*.pcap | tee evidence.txt; chmod 400 pcap/*.pcap
sudo ./zeek.sh before case
```

### 3~5단계: 침입 경로 추적

```bash
python3 scope.py 203.0.113.77
./cut.sh case conn ts id.orig_h id.resp_h id.resp_p orig_bytes resp_bytes | grep 203.0.113.77 | sort -k5 -n | tail -3
python3 first.py 172.16.10.10
./cut.sh case dns ts id.orig_h query answers | grep 203.0.113
python3 before.py 01:32:00
python3 web.py 203.0.113.50
tcpdump -Anr pcap/case.pcap 'src host 203.0.113.50' 2>/dev/null | grep -ao 'id=[a-z]*' | sort | uniq -c
```

### 6~7단계: 범위 확인, 타임라인

```bash
python3 scope.py files.example.net 203.0.113.50 203.0.113.61
python3 first.py 172.16.20.33
python3 timeline.py ioc.txt
```

### 8~9단계: 탐지와 차단

```bash
./try_rules.sh
python3 block.py ioc.txt > block.nft; sudo nft -c -f block.nft && echo 문법 이상 없음; sed -n '3,4p;7p;9,10p' block.nft
```

`nft -c`는 문법만 확인하고 적용하지 않습니다.

### 10~11단계: 보고서, 정리

```bash
sha256sum -c evidence.txt
cp report-template.md report.md
cd ~ && rm -rf ~/ch26
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `scope.py`가 모두 `없음`이다 | 로그를 만들지 않았다 | `sudo ./zeek.sh before case` |
| `Permission denied: 'pcap/case.pcap'` | 읽기 전용인 파일을 다시 만들려 했다 | `chmod 600 pcap/*.pcap` 뒤에 `mkcase.py` |
| `case: 경고 0건` | Suricata가 없거나 규칙이 틀렸다 | `suricata -T -S watch.rules -l /tmp` |
| 해시가 다르다 | 파일이 바뀌었다 | 이유를 적고, 원본에서 다시 시작한다 |

## 주의

실제 사고의 통신 기록에는 고객과 직원의 개인정보가 들어 있습니다. 볼 수 있는 사람을 정하고, 저장소나 메신저에 올리지 않습니다.
