# 5강 TCP와 UDP 보안

작은 웹 서버와 DNS 서버를 두고, TCP의 3-way Handshake와 반개방 연결(Half-open Connection)이 SYN 큐를 채우는 상황을 관찰합니다. SYN Cookie를 켜서 정상 접속을 복구하고, DNS 응답이 질의보다 몇 배 큰지 재고 줄입니다.

## 필요한 것

- 1강에서 준비한 실습 VM
- 추가 도구: `dnsmasq-base`, `bind9-dnsutils`, `nftables`, `tcpdump`, `netcat-openbsd` (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `net.sh` | 라우터(rt), 서버(web), 외부 호스트(outsider), 직원 PC(pc)를 만들고 지운다 |
| `on.sh`, `watch.sh` | 고른 호스트에서 명령 실행, 패킷을 캡처하면서 실행 |
| `shop.py`, `dns.sh` | backlog를 8로 줄인 웹 서버, DNS 서버(UDP 응답의 최대 크기를 정할 수 있다) |
| `isn.sh` | 서버가 정한 초기 순서 번호(ISN) 다섯 개를 모은다 |
| `halfopen.sh` | 외부 호스트가 연결을 20번 시작만 하고 마지막 ACK를 보내지 않는다 |
| `filter.nft` | 라우터에서 82번 포트로 가는 패킷과 외부에서 오는 DNS 질의를 버린다 |

## 실행 순서

### 1단계: 준비

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch05-transport ~/ch05 && cd ~/ch05
sudo apt install -y dnsmasq-base bind9-dnsutils nftables tcpdump netcat-openbsd
sudo ./net.sh up
```

### 2~3단계: TCP 연결과 종료 패킷, 서버의 ISN

```bash
./watch.sh web 'tcp port 80' pc curl -s http://172.16.10.10/ | cut -c1-90
./isn.sh
```

### 4단계: 포트 상태별 응답

```bash
./on.sh web ss -ltnu
sudo ip netns exec rt nft -f filter.nft
for p in 80 81 82; do ./on.sh pc nc -zv -w 1 172.16.10.10 $p; done
./watch.sh web 'icmp or udp' pc dig +tries=1 +time=1 -p 9999 @172.16.10.10 a
```

### 5~6단계: 반개방 연결과 SYN Cookie

```bash
./on.sh web sysctl -w net.ipv4.tcp_syncookies=0
./halfopen.sh
./on.sh web ss -Htn state syn-recv | wc -l
./on.sh pc curl -s -m 3 http://172.16.10.10/; echo "종료 코드 $?"
./on.sh web nstat -az TcpExtTCPReqQFullDrop | tail -1
./on.sh web sysctl -w net.ipv4.tcp_syncookies=1
./halfopen.sh
./on.sh web ss -Htn state syn-recv | wc -l
./on.sh pc curl -s -m 3 http://172.16.10.10/
./on.sh web nstat -az TcpExtSyncookiesSent TcpExtSyncookiesRecv | tail -2
```

### 7~9단계: DNS 응답의 크기 재고 줄이기

```bash
sudo ip netns exec rt nft delete table ip guard
./watch.sh web 'udp port 53' outsider dig +tries=1 @172.16.10.10 info.market.example.com TXT | cut -c1-90
./on.sh outsider dig @172.16.10.10 info.market.example.com TXT | grep -E 'MSG SIZE|SERVER'
./dns.sh 512
./on.sh outsider dig +ignore @172.16.10.10 info.market.example.com TXT | grep -E 'flags|MSG SIZE'
./on.sh outsider dig @172.16.10.10 info.market.example.com TXT | grep -E 'SERVER|MSG SIZE'
sudo ip netns exec rt nft -f filter.nft
for t in +notcp +tcp; do ./on.sh outsider dig $t +tries=1 +time=1 @172.16.10.10 info.market.example.com TXT | tail -1; done
./on.sh pc dig +short @172.16.10.10 www.market.example.com
./on.sh rt nft list table ip guard | grep 'dport 53'
```

### 10단계: 실습 환경 정리

```bash
sudo ./net.sh down
cd ~ && rm -rf ~/ch05
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `Cannot open network namespace "web"` | 실습 네트워크가 없다 | `sudo ./net.sh up` |
| SYN Cookie를 껐는데도 접속된다 | 반개방 연결이 이미 지워졌다(약 1분 뒤) | `./halfopen.sh`를 다시 실행하고 바로 확인한다 |
| SYN-RECV가 9개가 아니라 8개다 | 커널 버전에 따라 큐가 찼다고 보는 기준이 다르다 | 정상이다. 다음 명령으로 넘어간다 |
| outsider에서 웹 접속이 안 된다 | `halfopen.sh`가 응답을 버리게 해 두었다 | `sudo ./net.sh up`으로 새로 만든다 |
| 7, 8단계에서 `no servers could be reached` | 라우터 규칙이 남아 있다 | `sudo ip netns exec rt nft delete table ip guard` |

## 주의

`halfopen.sh`는 내가 만든 서버에 20번만 접속합니다. 허가받지 않은 서버에 반개방 연결을 쌓거나, 출발지를 위조해 질의하는 것은 하지 않습니다. 서비스를 방해하면 처벌받을 수 있습니다.
