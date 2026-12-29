# 18강 TLS 1.3

왕복 50ms의 네트워크에 웹 서버를 세우고, TLS 1.2와 1.3의 핸드셰이크에 왕복이 몇 번 필요한지 측정합니다. 캡처해 둔 통신을 나중에 서버의 개인 키로 복호화할 수 있는지 비교하고, 0-RTT와 서버 설정 점검까지 해 봅니다.

## 필요한 것

- 1강에서 준비한 실습 VM
- 추가 도구: `nginx`, `tshark`, `tcpdump`, `ethtool`, `xxd`, `curl` (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `net.sh` | 클라이언트(client)와 웹 서버(web)를 만들고, 실습용 인증 기관과 인증서를 만든다 |
| `nginx.conf` | 443번은 새 설정, 8443번은 비교용 이전 설정 |
| `hello.sh` | 핸드셰이크를 캡처해 메시지를 순서대로 보여 준다 |
| `speed.py` | TLS 1.2, 1.3, 세션 재개의 연결 시간을 잰다 |
| `later.sh` | 통신을 캡처한 뒤 서버의 개인 키로 복호화해 본다 |
| `early.sh` | 세션 티켓을 받은 뒤 0-RTT로 요청을 보낸다 |
| `scan.sh` | 서버가 허용하는 버전과 암호 스위트를 하나씩 확인한다 |

## 실행 순서

### 1단계: 준비

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch18-tls13 ~/ch18 && cd ~/ch18
sudo apt install -y nginx tshark tcpdump ethtool xxd curl
sudo systemctl disable --now nginx
sudo ./net.sh up
```

`tshark`를 설치할 때 일반 사용자의 캡처를 허용할지 물으면 `아니요(No)`를 고릅니다.

### 2~4단계: 핸드셰이크와 걸린 시간

```bash
sudo ./hello.sh 1.2
sudo ./hello.sh 1.3
./on.sh client python3 speed.py
```

### 5~7단계: 키 교환 확인, 캡처한 통신의 복호화

```bash
echo | ./on.sh client openssl s_client -brief -tls1_3 -connect www.market.example.com:443 -CAfile /run/ns18/ca.crt -verify_hostname www.market.example.com 2>&1 | grep -E 'Signature|Verif|Temp'
sudo ./later.sh AES128-SHA
sudo ./later.sh ECDHE-RSA-AES128-GCM-SHA256
```

### 8단계: 0-RTT

```bash
./on.sh client ./early.sh /
./on.sh client ./early.sh /order
```

### 9~10단계: 서버 점검

```bash
./on.sh client ./scan.sh 8443
./on.sh client ./scan.sh 443
./on.sh client curl -sI --cacert /run/ns18/ca.crt https://www.market.example.com/ | grep -i strict
```

### 11단계: 정리

```bash
sudo ./net.sh down
cd ~ && rm -rf ~/ch18
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `Cannot open network namespace "client"` | 실습 네트워크가 없다 | `sudo ./net.sh up` |
| `nginx를 켜지 못했다`, `연결하지 못했다`, `Connection refused` | nginx가 설치되지 않았거나 켜지지 않았다 | 1단계의 설치를 확인하고, `sudo cat /run/ns18/error.log`로 원인을 확인한다 |
| `캡처한 패킷 0개` | 캡처가 늦게 시작됐다 | 같은 명령을 다시 실행한다 |
| `SSL certificate problem` (curl) | 실습용 인증 기관을 지정하지 않았다 | `--cacert /run/ns18/ca.crt`를 붙인다 |

### 5단계 출력 읽기

`Verification: OK`는 인증서 체인과 유효 기간이 맞다는 뜻입니다. `Verified peername`은 `-verify_hostname`으로 준 이름이 인증서의 이름과 맞았다는 뜻입니다. 이 옵션을 빼면 이름을 검사하지 않으므로 `Verification: OK`만으로는 도메인 이름까지 확인했다고 볼 수 없습니다.

## 주의

`/run/ns18`의 개인 키와 인증 기관은 실습용입니다. `later.sh`는 직접 만든 서버의 통신만 복호화합니다. 자기 브라우저에 실습용 인증 기관을 등록하지 않습니다.
