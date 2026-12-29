# 4강 IP 계층 보안

라우터 하나에 외부망, 서버망, 사무실망을 연결하고 IP 스푸핑, 단편화와 PMTUD, ICMP, IPv6 라우터 광고(RA)를 차례로 확인하고 막습니다.

## 필요한 것

- 1강에서 준비한 실습 VM
- 추가 도구: `radvd`, `nftables`, `tcpdump`, `traceroute` (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `net.sh` | 라우터(rt), 웹 서버(web), 직원 PC(pc), 회의실 기기(insider), 외부 공격자(outsider), 사무실 스위치(sw)를 만들고 지운다 |
| `on.sh`, `watch.sh` | 지정한 기기에서 명령 실행, 패킷을 캡처하면서 실행 |
| `blackhole.sh` | 라우터가 보내는 Destination Unreachable(Fragmentation Needed 포함)을 막는 잘못된 설정을 켜고 끈다 |
| `icmp.nft` | 라우터를 지나는 ICMP의 Type별 허용 규칙 (라우터가 직접 보내는 ICMP에는 적용되지 않는다) |
| `ra.sh`, `ra-guard.nft` | RA 보내기(정상 `rt`, 위조 `insider`), 스위치에서 위조 RA를 막는 규칙 |

## 실행 순서

### 1단계: 준비

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch04-ip-layer ~/ch04 && cd ~/ch04
sudo apt install -y radvd nftables tcpdump traceroute
sudo ./net.sh up
```

### 2단계: traceroute로 경로와 TTL 확인

```bash
./on.sh pc traceroute -n -q 1 172.16.10.10
V=-v ./watch.sh web 'icmp and dst 172.16.10.10' pc ping -c 1 172.16.10.10
```

### 3~4단계: 출발지 주소 위조와 uRPF

```bash
./on.sh outsider ip addr add 172.16.20.30/32 dev lo
./watch.sh web icmp outsider ping -c 1 -W 1 -I 172.16.20.30 172.16.10.10
./watch.sh pc icmp outsider ping -c 1 -W 1 -I 172.16.20.30 172.16.10.10
./on.sh rt sysctl -w net.ipv4.conf.all.rp_filter=1
./watch.sh web icmp outsider ping -c 1 -W 1 -I 172.16.20.30 172.16.10.10
./on.sh rt nstat -az TcpExtIPReversePathFilter | tail -1
./on.sh pc ping -c 1 172.16.10.10 | grep loss
```

### 5단계: 단편화된 패킷 확인

```bash
V=-v ./watch.sh web 'icmp and dst 172.16.10.10' pc ping -c 1 -s 3000 172.16.10.10 | grep -o 'id .*'
```

### 6단계: PMTUD 블랙홀 재현

```bash
./on.sh rt ip link set dmz mtu 1400; ./on.sh web ip link set eth0 mtu 1400
./on.sh pc ping -c 1 -W 1 -M do -s 1400 172.16.10.10 | sed -n 2p
./blackhole.sh on
./on.sh pc ip route flush cache
./on.sh pc ping -c 2 -W 1 -M do -s 1400 172.16.10.10 | grep loss
./on.sh pc ping -c 2 -W 1 -M do -s 1000 172.16.10.10 | grep loss
./blackhole.sh off
```

### 7단계: ICMP를 Type별로 허용

traceroute는 웹 서버의 닫힌 UDP 포트로 패킷을 보냅니다. 웹 서버가 돌려보낸 Port Unreachable이 라우터를 거쳐 외부까지 도착하는지 확인합니다. 마지막 명령에서 첫 줄은 허용한 오류 메시지, 둘째 줄은 차단한 ICMP의 개수입니다.

```bash
./on.sh outsider ping -c 50 -i 0.01 -W 1 -q 172.16.10.10 | grep loss
sudo ip netns exec rt nft -f icmp.nft
./on.sh outsider ping -c 50 -i 0.01 -W 1 -q 172.16.10.10 | grep loss
./watch.sh outsider icmp outsider traceroute -n -q 1 -f 2 -m 2 172.16.10.10
./on.sh rt nft list chain inet icmp_policy check | grep -o 'counter.*'
```

### 8~10단계: IPv6 주소, 위조 RA, RA Guard

```bash
./on.sh pc ip -6 addr show dev eth0 | grep inet6
./on.sh insider ping -6 -c 2 -w 2 ff02::1%eth0 | grep seq=1
./ra.sh rt
./on.sh pc ip -6 addr show dev eth0 scope global | grep inet6
./on.sh pc ip -6 route show default | cut -d' ' -f1-7
./ra.sh insider
./on.sh pc ip -6 addr show dev eth0 scope global | grep inet6
./on.sh pc ip -6 route show default | cut -d' ' -f1-7
sudo ip netns exec sw nft -f ra-guard.nft
./on.sh pc ip link set eth0 down; ./on.sh pc ip link set eth0 up; sleep 6
./on.sh pc ip -6 route show default | cut -d' ' -f1-7
./on.sh sw nft list chain bridge guard check | grep -o 'counter.*'
```

### 11단계: 실습 환경 정리

```bash
sudo ./net.sh down
cd ~ && rm -rf ~/ch04
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `Cannot open network namespace "pc"` | 실습 네트워크가 없다 | `sudo ./net.sh up` |
| `bind: Cannot assign requested address` | outsider에 위조할 주소를 추가하지 않았다 | 3단계의 첫 명령을 실행한다 |
| 큰 ping이 처음부터 실패한다 | MTU나 `blackhole.sh`가 남아 있다 | `sudo ./net.sh up`으로 새로 만든다 |
| 차단한 뒤에도 위조 경로가 남아 있다 | 이미 받은 경로의 유효 시간이 남았다 | PC의 인터페이스를 껐다 켠다 |

## 주의

출발지를 위조한 패킷과 위조 RA는 실제 네트워크에서 다른 사람의 통신을 방해합니다. `net.sh`가 만든 네트워크는 VM 밖과 이어져 있지 않습니다. 반드시 이 안에서만 실행합니다.
