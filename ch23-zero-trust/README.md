# 23강 NAC·Zero Trust·SASE

VPN처럼 내부 네트워크 전체를 여는 방식과, 요청마다 사용자와 기기를 확인하는 게이트웨이를 비교합니다. 정책을 판단하는 PDP(Policy Decision Point)와 그 결과를 집행하는 PEP(Policy Enforcement Point)를 작은 프로그램으로 직접 실행하고, 기기 상태가 나빠지거나 계정이 비활성화되면 다음 요청부터 막히는 것을 확인합니다.

## 필요한 것

- 1강에서 준비한 실습 VM
- 추가 도구: `nginx`, `openssl`, `nftables`, `curl` (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `net.sh` | 회사 노트북(laptop), 개인 노트북(byod), 게이트웨이(gate), 내부 서비스(svc)를 만들고 지운다 |
| `wall.sh` | gate의 방화벽: `vpn`은 내부 전체를 열고, `gate`는 게이트웨이의 443번만 남긴다 |
| `gate.conf` | PEP 설정: 요청마다 PDP에 묻는 nginx |
| `pdp.py` | PDP와 로그인 처리 |
| `policy.json` | 서비스별 접근 정책: 사용자, 기기, 기기 상태, 다중 인증 |
| `svc.py` | 실습용 내부 서비스 다섯 개 |
| `reach.sh`, `go.sh` | 접속할 수 있는 서비스 세기, 게이트웨이로 로그인하고 접속하기 |
| `posture.sh`, `decisions.py` | 기기 상태 바꾸기와 계정 비활성화, 판단 기록 보기 |
| `on.sh` | 고른 기기에서 명령 실행하기 |

`patch_late`는 필수 보안 업데이트가 배포된 뒤 적용하지 않고 지난 날수입니다. 정책의 `patch_late`는 허용하는 최대 날수입니다. 실습에서는 `posture.sh`로 값을 직접 바꾸고, 실제로는 기기 관리 도구가 보고합니다.

## 실행 순서

### 1~3단계: VPN 방식과 게이트웨이

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch23-zero-trust ~/ch23 && cd ~/ch23
sudo apt install -y nginx openssl nftables curl
sudo systemctl disable --now nginx
sudo ./net.sh up
sudo ./wall.sh vpn; ./on.sh laptop ./reach.sh; ./on.sh byod ./reach.sh
./on.sh byod curl -s -m 2 http://172.16.11.10:8003/
sudo ./wall.sh gate; ./on.sh laptop ./reach.sh
./on.sh laptop ./go.sh board
```

### 4~5단계: 정책 읽기, 사용자와 기기에 따른 허용과 거절

```bash
cat policy.json
./on.sh laptop ./go.sh login kim spring-7421
for a in board orders hr; do ./on.sh laptop ./go.sh $a; done
./on.sh byod ./go.sh login kim spring-7421
for a in board orders; do ./on.sh byod ./go.sh $a; done
```

### 6~8단계: 기기 상태, 다중 인증, 비활성화한 계정

```bash
sudo ./posture.sh laptop-kim patch_late 45; ./on.sh laptop ./go.sh orders; ./on.sh laptop ./go.sh board
sudo ./posture.sh laptop-kim patch_late 0; ./on.sh laptop ./go.sh orders
./on.sh laptop ./go.sh login lee autumn-1138; ./on.sh laptop ./go.sh hr
./on.sh laptop ./go.sh login lee autumn-1138 175306; ./on.sh laptop ./go.sh hr
sudo ./posture.sh disable lee; ./on.sh laptop ./go.sh hr
```

### 9~10단계: 판단 기록, 정리

```bash
python3 decisions.py 9
sudo ./net.sh down
cd ~ && rm -rf ~/ch23
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `Cannot open network namespace "laptop"` | 실습 네트워크가 없다 | `sudo ./net.sh up`부터 `wall.sh gate`, 로그인까지 다시 한다 |
| `거절: 로그인하지 않았다` | 로그인하지 않았거나 `net.sh up`을 다시 실행했다 | `./on.sh laptop ./go.sh login kim spring-7421` |
| `거절: 로그인한 지 10분이 지났다` | 세션이 만료되었다 | 다시 로그인한다 |
| `거절: 비활성화된 계정이다` | 8단계에서 비활성화했다 | `sudo ./posture.sh enable` |

## 주의

일회용 비밀번호(OTP)는 실습용으로 정해 둔 값입니다. 실제로는 보통 30초마다 바뀌는 OTP나 보안 키를 씁니다. 실습의 비밀번호를 실제로 쓰지 않습니다.
