# 21강 WireGuard와 SSH

재택근무자의 노트북을 WireGuard로 사내망에 연결하고, 공개 키로 상대를 확인하는 과정을 살펴봅니다. 이어서 SSH로 점프 호스트를 거쳐 내부 서버에 접속하고, 공개 키 대신 유효 기간이 몇 분인 인증서로 로그인하게 바꿉니다.

## 필요한 것

- 1강에서 준비한 실습 VM
- 추가 도구: `wireguard-tools`, `nftables`, `tcpdump`, `curl` (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `net.sh` | 노트북(laptop), 인터넷 역할(inet), 게이트웨이(gw), 내부 서버(app, db)를 만들고 지운다. `move`는 노트북의 주소를 바꾼다 |
| `wg.sh` | WireGuard 설정(`setup`), 허용되지 않은 출발지 주소 쓰기(`steal`), 노트북의 키 삭제(`remove`), 상태 확인(`show`) |
| `watch.sh` | 인터넷 구간의 패킷을 캡처하면서 명령을 실행한다 |
| `knock.py` | WireGuard 포트에 임의의 문자열과, 길이와 형식만 맞춘 가짜 첫 메시지를 보내 응답이 오는지 본다. 비교를 위해 닫힌 포트에도 보낸다 |
| `sshd.sh` | 점프 호스트와 db에 실습용 SSH 서버를 켠다. VM의 SSH 설정과 계정은 건드리지 않는다 |
| `sign.sh` | 노트북의 공개 키에 유효 기간이 짧은 인증서를 발급한다 |
| `go.sh` | 노트북에서 SSH로 접속한다 |

## 실행 순서

### 1~3단계: WireGuard 연결과 인증되지 않은 메시지

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch21-wireguard-ssh ~/ch21 && cd ~/ch21
sudo apt install -y wireguard-tools nftables tcpdump curl
sudo ./net.sh up
sudo ./wg.sh setup
sudo ./watch.sh laptop curl -s -m 3 http://172.16.11.10/
sudo ./wg.sh show | grep -A4 peer
./on.sh laptop python3 knock.py 203.0.113.10
```

### 4~5단계: 허용 주소, 로밍, 키 삭제

```bash
./on.sh laptop ping -c 2 -i 0.3 -W 1 10.8.0.1 | grep packets
sudo ./wg.sh steal 10.8.0.99
./on.sh laptop curl -s -m 2 http://172.16.12.10/; echo "종료 코드 $?"
sudo ./net.sh move; ./on.sh laptop curl -s -m 5 http://172.16.11.10/
sudo ./wg.sh show | grep -E 'endpoint|handshake'
sudo ./wg.sh remove; ./on.sh laptop curl -s -m 2 http://172.16.11.10/; echo "종료 코드 $?"
```

### 6~7단계: 점프 호스트, 호스트 키 변경 경고

5단계에서 VPN 키를 지웠으므로 여기부터는 VPN 없이 게이트웨이의 외부 주소로 접속합니다.

```bash
sudo ./sshd.sh start
./on.sh laptop ./go.sh gw
./on.sh laptop ./go.sh jump
sudo ./sshd.sh rekey; ./on.sh laptop ./go.sh jump
```

### 8~9단계: SSH 인증서로 접속하기

```bash
sudo ./sshd.sh ca
./on.sh laptop ./go.sh jump
sudo ./sign.sh kim db-admin 5m
./on.sh laptop ./go.sh jump
sudo ./sign.sh lee report 5m; ./on.sh laptop ./go.sh jump
sudo ./sign.sh kim db-admin 3s >/dev/null; sleep 4; ./on.sh laptop ./go.sh jump
sudo cat /opt/ns21/sshd_db.log | grep 'Accepted pub' | sed 's/.*for //; s/SHA256:[^ ]*/…/g'
```

### 10단계: 실습 환경 정리

```bash
sudo ./net.sh down
cd ~ && rm -rf ~/ch21
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `Cannot open network namespace "laptop"` | 실습 네트워크가 없다 | `sudo ./net.sh up` |
| 5단계 뒤로 게시판이 열리지 않는다 | 노트북의 키를 지웠다 | `sudo ./wg.sh setup` |
| `Permission denied (publickey)` | 인증서가 없거나 만료됐거나 역할이 다르다 | `sudo ./sign.sh kim db-admin 5m` |
| `REMOTE HOST IDENTIFICATION HAS CHANGED!` | 7단계에서 호스트 키를 바꿨다 | `sudo ./sshd.sh ca`로 넘어간다 |

## 주의

실습의 키와 인증 기관은 모두 `/opt/ns21`에 만들고 정리할 때 지웁니다. 실제로는 개인 키를 사용할 기기에서 만들고 다른 곳으로 옮기지 않습니다.
