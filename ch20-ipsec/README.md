# 20강 IPsec과 IKEv2

본사와 매장을 인터넷 위의 IPsec 터널로 연결합니다. 인터넷에서 도청하는 공격자에게 무엇이 보이는지 확인하고, 터널이 끊겼을 때의 평문 유출, 키와 암호 불일치, 공유기(NAT) 뒤의 게이트웨이, 큰 응답만 멈추는 MTU 문제를 차례로 만들어 해결합니다.

## 필요한 것

- 1강에서 준비한 실습 VM
- 추가 도구: strongSwan 5.9, `tcpdump`, `nftables`, `ethtool`, `curl`, `tracepath` (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `net.sh` | 본사 PC(office), 게이트웨이(gw1, gw2), 인터넷 역할(inet), 매장 PC(store)를 만들고 지운다. `nat`은 매장을 공유기 뒤에 둔다 |
| `vpn.sh` | 두 게이트웨이의 IKE 데몬을 켜고, 터널을 연결하고 끊고, 상태와 로그를 본다 |
| `on.sh` | 고른 기기에서 명령을 실행한다 |
| `watch.sh` | 인터넷(inet)에서 패킷을 캡처하면서 명령을 실행한다 |
| `mtu.sh` | MTU 문제를 만들고(`block`) MSS Clamping으로 해결한다(`clamp`) |

## 실행 순서

### 1~2단계: 네트워크 만들기, VPN 없이 접속했을 때

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch20-ipsec ~/ch20 && cd ~/ch20
sudo apt install -y strongswan-swanctl strongswan-charon libstrongswan-standard-plugins libstrongswan-extra-plugins tcpdump nftables ethtool curl iputils-tracepath
sudo systemctl disable --now strongswan-starter
sudo ./net.sh up
sudo ./watch.sh office curl -s -m 2 http://172.16.30.21/
```

### 3~5단계: IKEv2로 터널 연결, SA 상태와 커널 정책

```bash
sudo ./vpn.sh start; sudo ./vpn.sh up
sudo ./vpn.sh sa | grep -E 'ESTABLISHED|AES|INSTALLED'
sudo ./watch.sh office curl -s -m 3 http://172.16.30.21/
./on.sh gw1 ip xfrm policy | grep -A2 '^src 172.16.20.0/24 dst 172.16.30'
./on.sh gw1 ip xfrm state | grep -E '^src|spi|aead' | cut -c1-62
```

### 6단계: 평문 유출 확인과 trap 정책

```bash
sudo ./vpn.sh cut
sudo ./watch.sh office ping -c 2 -i 0.3 -W 1 172.16.30.21
sudo ./vpn.sh start trap
sudo ./watch.sh office ping -c 3 -i 0.5 -W 1 172.16.30.21
```

### 7단계: 사전 공유 키와 암호가 다를 때

```bash
sudo ./vpn.sh start psk; sudo ./vpn.sh up
sudo ./vpn.sh start algo; sudo ./vpn.sh up
sudo ./vpn.sh log gw1 20 | grep -E 'proposals|MAC mismatched|no proposal' | tail -3
```

### 8단계: NAT 뒤의 매장 게이트웨이

```bash
sudo ./net.sh nat
sudo ./vpn.sh start; sudo ./vpn.sh up | grep NAT
sudo ./watch.sh store ping -c 2 -i 0.3 172.16.20.21
```

### 9단계: MTU 문제 재현과 MSS Clamping

8단계의 NAT 상태에서 이어서 합니다. NAT가 없으면 경로 MTU가 1438보다 8바이트 큽니다.

```bash
./on.sh office tracepath -n 172.16.30.21 | tail -1
sudo ./mtu.sh block
./on.sh office curl -s -m 3 http://172.16.30.21/; ./on.sh office curl -s -m 3 http://172.16.30.21/big | wc -c
sudo ./mtu.sh clamp
./on.sh office curl -s -m 3 http://172.16.30.21/big | wc -c
```

### 10단계: 정리

```bash
sudo ./net.sh down
cd ~ && rm -rf ~/ch20
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `Cannot open network namespace "office"` | 실습 네트워크가 없다 | `sudo ./net.sh up` |
| `charon.vici ... No such file or directory` | IKE 데몬이 켜지지 않았다 | `sudo ./vpn.sh start`를 다시 실행한다 |
| 4단계에서 `TUNNEL-in-UDP`가 나온다 | 8단계의 NAT 설정이 남아 있다 | `sudo ./net.sh up`부터 다시 한다 |
| `exec of "tracepath" failed` | `tracepath`가 없다 | `sudo apt install iputils-tracepath` |
| `AUTHENTICATION_FAILED` | 7단계의 틀린 키가 남아 있다 | `sudo ./vpn.sh start` |

## 주의

사전 공유 키는 실행할 때마다 무작위로 만들며 `/var/tmp/ns20`에만 있습니다. `ip xfrm state`에는 실제 암호 키가 그대로 나오므로 운영 장비의 출력을 공유하지 않습니다.
