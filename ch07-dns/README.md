# 7강 DNS 보안

상위 존(example.com)의 서버, 하늘마켓의 권한 서버, 사내 DNS 서버를 따로 만들어 DNS 이름 해석 과정을 따라갑니다. 위조된 응답이 캐시에 남는 것을 확인하고, DNSSEC 검증으로 거부하고, 평문 질의와 DoT를 비교합니다. 마지막으로 질의 로그에서 DNS 터널링을 찾아 차단합니다.

## 필요한 것

- 1강에서 준비한 실습 VM
- 추가 도구: `nsd`, `unbound`, `bind9-dnsutils`, `bind9-utils`, `knot-dnsutils`, `tcpdump`, `openssl` (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `net.sh` | 직원 PC(pc), 사내 DNS 서버(ns1), 상위 존의 서버(top), 하늘마켓의 권한 서버(auth), 위조 응답을 하는 가짜 서버(fake)를 만들고 지운다 |
| `on.sh`, `watch.sh` | 고른 기기에서 명령 실행, 패킷을 캡처하며 실행 |
| `serve.sh`, `resolver.sh` | 권한 서버(nsd)와 사내 DNS 서버(unbound)를 켠다 |
| `zones/` | 존 파일. 서명하면 `.signed`가 생긴다 |
| `sign.sh` | 키를 만들어 두 존에 서명하고, 상위 존에 DS를 등록한다 |
| `fake.sh` | 권한 서버로 가는 라우터의 경로를 가짜 서버로 바꾼다 |
| `dot.sh` | 같은 이름을 DoT(DNS over TLS)로 질의한다 |
| `names.sh` | 캡처한 패킷의 내용에 평문으로 보이는 이름을 센다 |
| `queries.txt`, `look.py` | 실습용으로 만든 질의 로그와 도메인별로 집계하는 스크립트 |
| `block.conf` | 사내 DNS 서버가 차단할 도메인 |

## 실행 순서

### 1단계: 실습 DNS 만들기

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch07-dns ~/ch07 && cd ~/ch07
sudo apt install -y nsd unbound bind9-dnsutils bind9-utils knot-dnsutils tcpdump openssl
sudo systemctl disable --now nsd unbound
sudo ./net.sh up
```

### 2~3단계: 위임을 따라 질의하고 캐시에 남은 TTL 확인

```bash
./on.sh pc dig +noall +authority +additional +norec @172.16.10.51 www.market.example.com
./on.sh pc dig +noall +answer @172.16.10.53 www.market.example.com
./on.sh pc dig +noall +answer @172.16.20.53 www.market.example.com
sleep 3
./on.sh pc dig +noall +answer @172.16.20.53 www.market.example.com
```

### 4단계: 위조된 응답이 캐시에 남는지 확인

3단계에 이어 바로 실행합니다. 60초가 지나 캐시가 만료되면 첫 번째 결과부터 가짜 주소(203.0.113.66)가 나옵니다.

```bash
sudo ./fake.sh on
./on.sh pc dig +short @172.16.20.53 www.market.example.com
sudo ./resolver.sh plain
./on.sh pc dig +short @172.16.20.53 www.market.example.com
sudo ./fake.sh off
./on.sh pc dig +noall +answer @172.16.20.53 www.market.example.com
```

`resolver.sh`는 사내 DNS 서버를 다시 켜서 캐시를 비웁니다.

### 5~6단계: 존에 서명하고 DNSSEC 검증 켜기

```bash
./sign.sh
for n in top auth; do sudo ./serve.sh $n; done
./on.sh pc dig +short @172.16.10.51 market.example.com DS
sudo ./resolver.sh check
./on.sh pc dig +dnssec @172.16.20.53 www.market.example.com | grep -E 'flags: qr|IN' | cut -c1-92
./on.sh pc dig +dnssec @172.16.20.53 ftp.market.example.com | grep -E 'status|NSEC' | cut -c1-92
```

### 7단계: DNSSEC 검증을 켠 상태에서 응답 위조하기

```bash
sudo ./fake.sh on
sudo ./resolver.sh check
./on.sh pc dig @172.16.20.53 www.market.example.com | grep status
sudo tail -1 /run/ns7/ns1.log | cut -d' ' -f3-
sudo ./fake.sh off
```

### 8단계: 평문과 DoT 비교하기

```bash
sudo ./resolver.sh tls
./watch.sh ns1 'host 172.16.20.30' pc dig +short @172.16.20.53 www.market.example.com
./names.sh 53 pc dig +short @172.16.20.53 www.market.example.com
./names.sh 853 pc ./dot.sh ns1.market.example.com
./on.sh pc ./dot.sh ns1.market.example.com
./on.sh pc ./dot.sh other.example.com
```

`names.sh`는 캡처한 패킷의 내용에서 이름을 찾아 셉니다. 평문에서는 질의한 이름(`www.market.example.com`)이 보이고, DoT에서는 접속한 DNS 서버의 이름(`ns1.market.example.com`)만 보입니다. 서버 이름은 TLS 연결을 맺을 때 평문으로 보내기 때문입니다.

### 9~10단계: 질의 로그에서 DNS 터널링을 찾아 차단하기

```bash
python3 look.py queries.txt
grep 172.16.20.37 queries.txt | sed -n '30,32p'
echo '  local-zone: "example.net" always_nxdomain' >> block.conf
sudo ./resolver.sh check
./on.sh pc dig @172.16.20.53 a.t.example.net TXT | grep status
```

### 11단계: 실습 환경 정리

```bash
sudo ./net.sh down
cd ~ && rm -rf ~/ch07
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `Cannot open network namespace "pc"` | 실습 네트워크가 없다 | `sudo ./net.sh up` |
| 응답이 바뀌지 않는다 | 이전 응답이 캐시에 있다 | `sudo ./resolver.sh plain`으로 다시 켠다(6단계부터는 `check`) |
| `status: SERVFAIL` | 서명이 맞지 않거나 `fake.sh`가 켜져 있다 | `sudo ./fake.sh off` 뒤 `sudo ./resolver.sh check` |
| `cp: cannot stat 'keys/anchor'` | 서명하기 전에 `check`로 켰다 | `./sign.sh`를 먼저 실행한다 |

## 주의

응답을 위조하는 실습은 VM 안의 네트워크에서만 합니다. 실제 네트워크에서 DNS 응답을 위조하면 그 서버를 쓰는 사람 모두가 피해를 입고, 처벌받을 수 있습니다.
