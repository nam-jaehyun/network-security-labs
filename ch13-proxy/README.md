# 13강 프록시와 TLS 검사

사무실의 웹 접속을 프록시 한 곳으로 모으고 도메인으로 차단합니다. TLS를 복호화해 검사하면 무엇이 더 보이고 어떤 접속이 실패하는지도 확인합니다. 이어서 하늘마켓 웹 앞에 웹 방화벽(WAF)을 두고, 오탐을 예외 규칙으로 처리합니다.

## 필요한 것

- 1강에서 준비한 실습 VM
- 추가 도구: `squid-openssl`, `nginx`, `libnginx-mod-http-modsecurity`, `modsecurity-crs`, `nftables`, `curl`, `openssl` (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `net.sh`, `firewall.nft` | 사무실(pc), 프록시(proxy), 외부 사이트(ext), 웹 방화벽(waf), 하늘마켓(app)을 만들고, 프록시를 거쳐야만 외부에 접속되게 한다 |
| `certs.sh` | CA(인증 기관) 둘을 만든다: 공인 CA 역할의 world CA, 회사의 TLS 검사용 company CA |
| `proxy.sh` | 프록시를 켠다: `tunnel` 터널만 연결, `block` 게임 사이트 차단, `inspect` TLS 검사(은행은 예외) |
| `visit.sh`, `issuer.sh`, `pin.sh` | 프록시를 거쳐 접속, 받은 인증서의 발급자 확인, 인증서 고정(Certificate Pinning) 앱 흉내 |
| `waf.sh`, `try.sh`, `waflog.py` | WAF 모드 바꾸기, 검색 요청 보내기, 걸린 규칙과 점수 보기 |

## 실행 순서

### 1단계: 준비

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch13-proxy ~/ch13 && cd ~/ch13
sudo apt install -y squid-openssl nginx libnginx-mod-http-modsecurity modsecurity-crs nftables curl openssl
sudo systemctl disable --now squid nginx
sudo ./net.sh up
```

### 2~3단계: 직접 접속과 프록시 접속 비교, 도메인으로 접속 차단

```bash
./on.sh pc curl -sS -m 3 --cacert /run/ns13/world.crt https://news.example.org/today
./visit.sh https://news.example.org/today trust-plain
sudo cat /run/ns13/squid/access.log
sudo ./proxy.sh block
./visit.sh https://game.example.org/ trust-plain
./visit.sh https://news.example.org/ trust-plain
sudo cat /run/ns13/squid/access.log
./issuer.sh news.example.org
```

### 4~5단계: TLS 검사

```bash
sudo ./proxy.sh inspect
./visit.sh "https://news.example.org/today?id=7" trust-plain 2>&1 | head -1
./visit.sh "https://news.example.org/today?id=7"
./issuer.sh news.example.org
sudo grep GET /run/ns13/squid/access.log | head -1
```

### 6~7단계: 예외와 인증서 고정

```bash
./visit.sh https://bank.example.org/account
./issuer.sh bank.example.org
sudo grep bank /run/ns13/squid/access.log | tail -1
sudo ./proxy.sh block;   ./pin.sh
sudo ./proxy.sh inspect; ./pin.sh
```

### 8~10단계: WAF 로그, 차단, 예외 규칙

```bash
./try.sh spring "1' OR '1'='1"
sudo python3 waflog.py
sudo ./waf.sh On
./try.sh spring "1' OR '1'='1" 'sleep(5) 베개'
sudo ./waf.sh On except
./try.sh 'sleep(5) 베개' "1' OR '1'='1" '<script>alert(1)</script>'
PAGE=/orders ./try.sh "1' OR '1'='1"
PAGE=/searchAdmin ./try.sh "1' OR '1'='1"
```

### 11단계: 실습 환경 정리

```bash
sudo ./net.sh down
sudo ip netns list | wc -l
cd ~ && rm -rf ~/ch13
```

## 자주 만나는 오류

| 증상 | 먼저 확인할 원인 | 해결 |
|---|---|---|
| `Cannot open network namespace "pc"` | 실습 네트워크가 없다 | `sudo ./net.sh up` |
| `SSL certificate problem` | TLS 검사를 켰는데 PC가 회사 CA를 신뢰하지 않는다 | `trust-company`로 접속한다 |
| `CONNECT tunnel failed, response 403` | 차단한 사이트다 | `sudo ./proxy.sh tunnel`로 비교한다 |
| `502 Bad Gateway` | 하늘마켓(app)이 꺼졌다 | `sudo ./net.sh up`으로 새로 만든다 |

## 주의

TLS 검사는 내가 관리하는 기기와 네트워크에서만, 알리고 동의를 받은 뒤에 합니다. 이 실습의 CA는 VM 안에서 만들고 30일 뒤에 만료됩니다. CA 인증서를 실제 브라우저에 설치하지 않습니다.
