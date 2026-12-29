# 14강 IDS와 IPS의 원리

라우터를 지나는 트래픽의 사본을 센서(Suricata)로 보내 경고를 받아 보고, 요청을 나눠 보내거나 인코딩해도 탐지하는지 확인합니다. 같은 센서를 인라인(Inline)에 두어 공격을 차단해 보고, 센서가 멈췄을 때 어떻게 되는지 봅니다.

## 필요한 것

- 1강에서 준비한 실습 VM
- 추가 도구: `suricata`, `ethtool`, `nftables`, `nmap`, `curl` (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `net.sh` | 외부 호스트(outsider), 라우터(rt), 웹 서버(web), 사본을 받는 센서(sensor)를 만들고 지운다 |
| `local.rules` | 규칙 네 개: 시스템 파일 접근 시도, 스캐너의 User-Agent, SYN 스캔, 패킷 단위 검사 |
| `ids.sh` | 센서를 켠다: `watch` 사본을 보며 경고만(IDS), `block` 인라인에서 차단(IPS), `off` 끄기 |
| `alerts.sh` | 센서가 남긴 경고를 한 줄씩 보여 준다 |
| `split.py` | 한 요청을 여러 조각으로 나눠 보낸다 |
| `rate.py` | 경고가 진짜 공격일 확률(정밀도)을 계산한다 |

## 실행 순서

### 1단계: 준비

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch14-ids-ips ~/ch14 && cd ~/ch14
sudo apt install -y suricata ethtool nftables nmap curl
sudo systemctl disable --now suricata
sudo ./net.sh up
```

### 2~3단계: 규칙 읽기, IDS로 경고 받기

먼저 `cat local.rules`로 규칙 네 개를 읽습니다.

```bash
sudo ./ids.sh watch
./on.sh outsider curl -s 'http://172.16.10.10/view?f=/etc/passwd'
./on.sh outsider curl -s -A sqlmap/1.7 http://172.16.10.10/
./on.sh outsider nmap -n -Pn -sS -p 1-40 172.16.10.10 | tail -1
sudo ./alerts.sh
```

### 4단계: 나눠 보낸 요청과 스트림 재조립

`ids.sh watch`를 다시 실행하면 이전 경고가 지워집니다.

```bash
sudo ./ids.sh watch
./on.sh outsider python3 split.py '/view?f=/etc/passwd' 200
./on.sh outsider python3 split.py '/view?f=/etc/passwd' 4
sudo ./alerts.sh
```

### 5단계: 인코딩한 요청과 오탐

```bash
sudo ./ids.sh watch
./on.sh outsider curl -s 'http://172.16.10.10/%65tc/../etc/p%61sswd' --path-as-is
./on.sh outsider curl -s 'http://172.16.10.10/help?topic=/etc/passwd'
sudo ./alerts.sh
```

### 6단계: 정밀도 계산하기

하루 요청 수, 공격 수, 탐지율(%), 오탐률(%)을 순서대로 적으면 정탐, 오탐, 미탐 건수와 정밀도를 계산합니다.

```bash
python3 rate.py 1000000 100 99 1
python3 rate.py 1000000 100 99 0.01
python3 rate.py 1000000 100 90 0.001
```

### 7~8단계: IPS로 차단하기, 센서가 멈췄을 때의 동작 확인

curl의 종료 코드 28은 시간 초과입니다.

```bash
sudo ./ids.sh block
./on.sh outsider curl -s -m 3 http://172.16.10.10/
./on.sh outsider curl -s -m 3 'http://172.16.10.10/view?f=/etc/passwd'; echo "종료 코드 $?"
./on.sh outsider python3 split.py '/view?f=/etc/passwd' 4
sudo ./alerts.sh | grep blocked
sudo kill -9 $(cat /run/ns14/pid); sleep 1
./on.sh outsider curl -s -m 3 'http://172.16.10.10/view?f=/etc/passwd'
./on.sh rt nft list chain inet ips check | grep queue
```

### 9단계: 정리

```bash
sudo ./net.sh down
cd ~ && rm -rf ~/ch14
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `Cannot open network namespace "outsider"` | 실습 네트워크가 없다 | `sudo ./net.sh up` |
| 경고가 나오지 않는다 | 센서가 켜지는 중이거나 로그 기록이 늦다 | 2초 뒤 `sudo ./alerts.sh`를 다시 실행한다 |
| `No such file ... eve.json` | 센서를 켜지 않았다 | `sudo ./ids.sh watch` |
| `block`인데 막히지 않는다 | 센서가 멈춰 검사 없이 통과한다 | `sudo ./ids.sh block`을 다시 실행한다 |

## 주의

웹 서버는 요청 URI를 그대로 돌려줄 뿐 실제 파일을 읽지 않습니다. 이 요청들을 다른 서버에 보내지 않습니다.
