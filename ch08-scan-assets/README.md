# 8강 스캐닝과 자산 파악

하늘마켓의 서버 네트워크를 점검용 PC에서 스캔하고, 자산 목록과 비교해 목록에 없는 기기와 포트를 찾습니다. 서버에서 스캔이 어떻게 보이는지 확인하고, 노출을 줄인 뒤 다시 스캔합니다.

## 필요한 것

- 1강에서 준비한 실습 VM
- 추가 도구: `nmap`, `nftables`, `tcpdump`, `openssl`, `curl` (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `net.sh` | 점검용 PC(audit)와 서버 넷(web, mail, db, 목록에 없는 oldnas)을 만들고 지운다 |
| `service.py` | 배너(Banner)만 흉내 내는 가짜 서비스. 표시된 버전의 기능과 취약점은 없다 |
| `on.sh`, `watch.sh` | 지정한 호스트에서 명령 실행, 패킷을 캡처하며 실행 |
| `assets.csv`, `compare.py` | 자산 목록, 스캔 결과와 비교하는 스크립트 |
| `seen.sh` | web이 받은 SYN을 모아 출발지별로 접속을 시도한 포트의 수를 센다 |
| `close.sh` | 필요 없는 포트를 닫고, 담당자 없는 기기를 분리하고, DB는 web만 접속하게 제한한다 |

## 실행 순서

### 1단계: 준비

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch08-scan-assets ~/ch08 && cd ~/ch08
sudo apt install -y nmap nftables tcpdump openssl curl
sudo ./net.sh up
```

### 2단계: 호스트 탐색

```bash
./on.sh audit nmap -n -sn 172.16.10.0/24 | grep -E 'report|done'
./watch.sh web arp audit nmap -n -sn 172.16.10.10
```

### 3~4단계: 포트 스캔, SYN 스캔과 Connect 스캔 비교

```bash
./on.sh audit nmap -n -sS 172.16.10.10 | grep -vE '^$|Starting'
./watch.sh web 'port 80 or port 81' audit nmap -Pn -n -sS -p 80,81 172.16.10.10 | cut -c1-84
./watch.sh web 'port 80' audit nmap -Pn -n -sT -p 80 172.16.10.10 | cut -c1-84
```

### 5~6단계: 서비스 버전과 인증서 확인

```bash
./on.sh audit nmap -n -sV -p- 172.16.10.10,77 | grep -E 'report|open'
./on.sh audit nmap -n -p 443 --script ssl-cert 172.16.10.10 | grep -E 'Subj|Alt|Not valid'
```

### 7단계: 자산 목록과 비교

```bash
cat assets.csv
./on.sh audit nmap -n -sS -p- -oX before.xml 172.16.10.0/24 | tail -1
python3 compare.py before.xml assets.csv
```

### 8단계: 출발지별 포트 수로 스캔 탐지

```bash
./seen.sh audit nmap -n -sS -F 172.16.10.10
./seen.sh audit curl -s http://172.16.10.10/
```

### 9단계: 노출을 줄이고 다시 스캔하기

```bash
sudo ./close.sh
./on.sh audit nmap -n -sS -p- -oX after.xml 172.16.10.0/24 | tail -1
python3 compare.py after.xml assets.csv
./on.sh audit nmap -n -p 5432 172.16.10.30 | grep tcp
./on.sh web nmap -n -p 5432 172.16.10.30 | grep tcp
```

### 10단계: 실습 환경 정리

```bash
sudo ./net.sh down
cd ~ && rm -rf ~/ch08
```

조치 전후의 스캔 결과인 `before.xml`과 `after.xml`은 실습 폴더 안에 있어 폴더와 함께 지워집니다.

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `Cannot open network namespace "audit"` | 실습 네트워크가 없다 | `sudo ./net.sh up` |
| 스캔이 유난히 오래 걸린다 | 주소마다 역방향 DNS 조회를 한다 | `-n`을 붙인다 |
| 결과에 oldnas가 없다 | `close.sh`로 분리했다 | `sudo ./net.sh up`으로 새로 만든다 |
| `No such file ... before.xml` | 결과를 저장하지 않았다 | 7단계의 스캔 명령을 먼저 실행한다 |

## 주의

스캔은 내가 관리하거나 서면으로 승인받은 네트워크에서만 합니다. 이 실습의 대상은 `net.sh`가 만든 172.16.10.0/24뿐이며 VM 외부와 연결되어 있지 않습니다.
