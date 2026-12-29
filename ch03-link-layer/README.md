# 3강 링크 계층 보안

VM 안에 스위치 한 대와 기기 네 대를 만들고, ARP 스푸핑과 가짜 DHCP 서버가 왜 통하는지 확인한 뒤 스위치 설정으로 막습니다. 회의실 포트를 다른 VLAN으로 분리하고, 등록한 MAC만 허용하는 포트 보안까지 해 봅니다.

## 필요한 것

- 1강에서 준비한 실습 VM
- 추가 도구: `dnsmasq-base`, `dsniff`, `busybox-static`, `nftables`, `tcpdump` (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `net.sh` | 스위치(sw)와 라우터(rt), 직원 PC(pc), 프린터(printer), 회의실 기기(guest)를 네트워크 네임스페이스로 만들고 지운다 |
| `on.sh` | 고른 기기에서 명령을 실행한다 |
| `spoof.sh` | PC가 라우터의 MAC을 알게 한 뒤, 회의실 기기가 4초 동안 위조한 ARP 응답을 보내고 그동안 PC의 ARP 캐시를 보여 준다 |
| `dhcpd.sh`, `ask.sh` | DHCP 서버를 켜고(정상 `rt`, 가짜 `guest`), 프린터가 어느 서버의 응답을 받는지 본다 |
| `guard.nft` | 스위치에서 DHCP 응답과 ARP를 검사하는 규칙 (DHCP 스누핑, DAI와 같은 역할) |
| `vlan.sh` | 포트를 VLAN 10과 20으로 나눈다 |

## 실행 순서

### 1단계: 실습 네트워크 만들기

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch03-link-layer ~/ch03 && cd ~/ch03
sudo apt install -y dnsmasq-base dsniff busybox-static nftables tcpdump
sudo ./net.sh up
```

### 2단계: MAC 주소 테이블(FDB) 확인

```bash
for ip in 254 40 66; do ./on.sh pc ping -c 1 172.16.20.$ip | grep transmitted; done
./on.sh sw bridge fdb show br br0 | grep -v permanent
```

### 3단계: ARP 스푸핑 전후의 ARP 캐시

```bash
./on.sh pc ip neigh | cut -d' ' -f1-5 | sort
./spoof.sh
./on.sh pc ip neigh flush all
```

### 4단계: 정상 DHCP 서버에서 주소 받기

```bash
./dhcpd.sh rt
./ask.sh
```

### 5단계: 가짜 DHCP 서버 실행

```bash
./dhcpd.sh guest
for i in 1 2 3 4 5; do ./ask.sh; done
```

먼저 도착한 응답을 쓰므로 결과는 실행할 때마다 다릅니다.

### 6~7단계: DHCP와 ARP 검사 규칙 적용

```bash
cat guard.nft
sudo ip netns exec sw nft -f guard.nft
for i in 1 2 3 4 5; do ./ask.sh; done
./spoof.sh
./on.sh sw nft list chain bridge guard check | grep -o 'counter.*'
```

### 8~9단계: 회의실 포트를 VLAN 20으로 분리

```bash
sudo ./vlan.sh
./on.sh sw bridge vlan show
./on.sh pc ping -c 1 -W 1 172.16.20.40 | grep transmitted
./on.sh guest ping -c 1 -W 1 172.16.20.30 | grep transmitted
./on.sh guest ping -c 1 -W 1 172.16.30.254 | grep transmitted
```

### 10단계: 포트 보안 (등록한 MAC만 허용)

```bash
./on.sh sw bridge link set dev p4 learning off locked on
./on.sh sw bridge fdb flush dev br0 brport p4 dynamic
./on.sh guest ping -c 1 -W 1 172.16.30.254 | grep transmitted
./on.sh sw bridge fdb replace 02:00:00:00:20:04 dev p4 master static vlan 20
./on.sh guest ping -c 1 -W 1 172.16.30.254 | grep transmitted
```

### 11단계: 실습 환경 삭제

```bash
sudo ./net.sh down
cd ~ && rm -rf ~/ch03
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `Cannot open network namespace "pc"` | 실습 네트워크가 없다 | `sudo ./net.sh up` |
| `응답이 없다` | DHCP 서버를 켜지 않았다 | `./dhcpd.sh rt` |
| `Address already in use` | DHCP 서버를 두 번 켰다 | `sudo ./net.sh up`으로 새로 만든다 |
| `spoof.sh`를 실행해도 MAC이 그대로다 | 검사 규칙이 이미 켜져 있다 | `sudo ./net.sh up`으로 새로 만든다 |

## 주의

ARP 스푸핑과 가짜 DHCP 서버는 실제 네트워크에서 다른 사람의 통신을 끊거나 도청하게 됩니다. `net.sh`가 만든 스위치는 VM의 다른 네트워크와 연결되어 있지 않습니다. 반드시 이 안에서만 실행합니다.
