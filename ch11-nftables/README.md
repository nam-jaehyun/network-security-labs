# 11강 패킷 필터와 nftables

방화벽 하나로 외부, 서버, 사무실 네트워크를 연결하고 규칙을 만들어 갑니다. 상태 비저장 필터의 허점을 확인하고, 상태를 추적하는 규칙으로 바꾼 뒤, 잘못된 규칙 순서를 찾고, 규칙을 안전하게 바꾸고 복구하는 방법을 익힙니다.

## 필요한 것

- 1강에서 준비한 실습 VM
- 추가 도구: `nftables`, `conntrack`, `netcat-openbsd`, `tcpdump` (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `net.sh` | 방화벽(fw), 외부(outsider), 서버(web, db), 직원 PC(pc)를 만들고 지운다 |
| `port.py` | 접속한 출발지 주소를 응답으로 보내는 작은 서버 |
| `check.sh` | 접속 11가지를 시험해 기대 결과와 비교한다. `ext-web`은 외부 웹 서버(203.0.113.80)다 |
| `on.sh` | 지정한 호스트에서 명령을 실행한다 |
| `simple.nft`, `firewall.nft`, `wrong-order.nft` | 상태를 보지 않는 규칙, 완성한 규칙, 순서가 틀린 규칙 |
| `drops.sh`, `trace.sh` | 차단 로그 보기, 접속 하나가 어느 규칙과 일치하는지 추적하기 |
| `apply.sh` | 문법을 검사하고 적용한 뒤, 5초 안에 `ok`를 입력하지 않으면 이전 규칙으로 복구한다. 명령 끝에 `ok`를 붙이면 바로 확정한다 |

## 실행 순서

### 1~2단계: 준비와 초기 상태 확인

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch11-nftables ~/ch11 && cd ~/ch11
sudo apt install -y nftables conntrack netcat-openbsd tcpdump
sudo ./net.sh up
./check.sh
```

### 3단계: 상태 비저장 필터의 허점 확인

```bash
./on.sh fw nft -f simple.nft
./on.sh pc nc -w 1 203.0.113.80 443
./on.sh outsider nc -w 1 172.16.20.30 22
./on.sh outsider nc -w 1 -s 203.0.113.50 -p 443 172.16.20.30 22
```

### 4~5단계: 상태 추적, 연결 추적 테이블과 SNAT 확인

```bash
./apply.sh firewall.nft ok
./on.sh outsider nc -w 1 -s 203.0.113.50 -p 443 172.16.20.30 22
./check.sh
./on.sh pc nc -w 1 203.0.113.80 443
./on.sh fw conntrack -L 2>/dev/null | grep dport=443 | head -3
```

### 6단계: counter, 로그, 추적으로 차단 원인 찾기

```bash
./on.sh fw nft list chain inet filter transit | grep counter
./drops.sh outsider nc -z -w 1 172.16.10.30 5432
./trace.sh outsider 172.16.10.30 5432
```

### 7단계: 잘못된 규칙 순서 찾기

```bash
./on.sh fw nft -f wrong-order.nft
./trace.sh outsider 172.16.10.30 5432
./on.sh fw nft list chain inet filter transit | grep counter
```

### 8단계: 세트로 주소를 임시 차단하기

```bash
./apply.sh firewall.nft ok
./on.sh fw nft add element inet filter blocked '{ 203.0.113.50 timeout 10s }'
./on.sh outsider nc -w 1 172.16.10.10 443; echo "종료 코드 $?"
./on.sh fw nft list set inet filter blocked | grep elements
sleep 10; ./on.sh outsider nc -w 1 172.16.10.10 443
```

### 9단계: 문법 검사와 자동 복구 확인

```bash
sed 's/dport 22 accept/dport 22 acept/' firewall.nft > bad.nft; ./apply.sh bad.nft
./apply.sh wrong-order.nft    # 아무것도 입력하지 않고 5초를 기다린다
./check.sh | grep -c 맞음
```

### 10단계: 실습 환경 정리

```bash
sudo ./net.sh down
sudo ip netns list | wc -l
cd ~ && rm -rf ~/ch11
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `Cannot open network namespace "fw"` | 실습 네트워크가 없다 | `sudo ./net.sh up` |
| `syntax error, unexpected ...` | 규칙의 오타 | `^`가 가리키는 곳의 앞을 본다 |
| `check.sh`에 `다름`이 나온다 | 다른 단계의 규칙이 남아 있다 | `./apply.sh firewall.nft ok` |
| `Address already in use` | 방금 쓴 출발지 포트가 아직 남아 있다 | 1분 뒤 다시 한다. `-p`를 다른 값으로 바꾸면 3단계의 규칙과 일치하지 않는다 |

## 주의

`flush ruleset`은 실행한 호스트의 규칙을 모두 지웁니다. 실습에서는 `fw` 안에서만 실행합니다. VM 자체나 회사 서버에서 그대로 실행하면 Docker 규칙까지 사라집니다.
