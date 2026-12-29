# 24강 클라우드 네트워크

실제 클라우드 계정 없이, 설정 파일을 읽어 VPC와 보안 그룹처럼 동작하는 네트워크를 만듭니다. 급하게 만든 설정과 좁힌 설정을 비교하고, 메타데이터 서비스의 토큰(IMDSv2), NACL의 응답 차단, 흐름 로그까지 다룹니다.

## 필요한 것

- 1강에서 준비한 실습 VM
- 추가 도구: `nftables`, `tcpdump`, `curl` (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `net.sh` | 인터넷(inet), VPC 라우터(vpc), 서버 세 개(web, app, db)를 만들고 지운다 |
| `easy.json`, `good.json` | 급하게 만든 설정과 좁힌 설정 |
| `apply.py` | 설정 파일을 읽어 보안 그룹과 인터넷 경로를 적용한다. `public`에 적은 서버는 공개 주소와 인터넷 게이트웨이 경로가 생긴다 |
| `reach.sh` | 서버 사이의 접속 가능 여부를 표로 보여 준다 |
| `audit.py` | 설정 파일만 읽어 위험한 규칙을 찾는다. `0.0.0.0/0`과 `::/0`을 모두 인터넷 전체로 본다 |
| `meta.py`, `svc.py` | 실습용 메타데이터 서비스와 서버. 자격 증명은 가짜다 |
| `nacl.sh` | 연결 상태를 추적하지 않는(Stateless) NACL을 적용한다 |
| `flow.py` | 흐름 로그를 집계한다 |

## 실행 순서

### 1~4단계: 급하게 만든 설정

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch24-cloud-network ~/ch24 && cd ~/ch24
sudo apt install -y nftables tcpdump curl
sudo ./net.sh up
cat easy.json
sudo python3 apply.py easy.json
sudo ./reach.sh
python3 audit.py easy.json
```

### 5단계: SSRF로 자격 증명 얻기

```bash
./on.sh web curl -s -m 3 'http://10.20.2.10:8080/preview?url=http://169.254.169.254/latest/meta-data/iam/'
```

### 6~7단계: 좁힌 설정과 IMDSv2

```bash
cat good.json
sudo python3 apply.py good.json
python3 audit.py good.json
sudo ./reach.sh
./on.sh web curl -s -m 3 'http://10.20.2.10:8080/preview?url=http://169.254.169.254/latest/meta-data/iam/'
T=$(./on.sh app curl -s -X PUT -H "X-aws-ec2-metadata-token-ttl-seconds: 60" http://169.254.169.254/latest/api/token)
./on.sh app curl -s -H "X-aws-ec2-metadata-token: $T" http://169.254.169.254/latest/meta-data/iam/
```

### 8단계: NACL의 응답 차단

```bash
sudo ./nacl.sh wrong; ./on.sh inet curl -s -m 2 http://10.20.1.10:443/; echo "종료 코드 $?"
sudo ./nacl.sh right; ./on.sh inet curl -s -m 2 http://10.20.1.10:443/
sudo ./nacl.sh off
```

### 9단계: 흐름 로그

```bash
sudo python3 flow.py reset; for p in 22 80 3306 5432 443; do ./on.sh inet curl -s -m 0.5 http://10.20.1.10:$p/ >/dev/null; done
./on.sh app curl -s -m 0.5 http://203.0.113.50:8443/; ./on.sh web curl -s -m 1 http://10.20.2.10:8080/
python3 flow.py
```

### 10단계: 정리

```bash
sudo ./net.sh down
cd ~ && rm -rf ~/ch24
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `Cannot open network namespace "inet"` | 실습 네트워크가 없다 | `sudo ./net.sh up` |
| 표가 모두 `OPEN`이다 | 설정을 적용하지 않았다 | `sudo python3 apply.py easy.json` |
| 9단계의 흐름 로그가 비어 있다 | 기록이 몇 초 늦게 쌓인다 | `python3 flow.py`를 다시 실행한다 |
| 443번이 갑자기 안 된다 | 8단계의 `wrong`이 남아 있다 | `sudo ./nacl.sh off` |

## 주의

메타데이터 서비스가 주는 자격 증명은 `PRACTICE-ONLY`라는 가짜 값입니다. 경로와 응답 형식도 단순하게 줄였습니다. 실제 AWS의 경로는 `/latest/meta-data/iam/security-credentials/<역할 이름>`입니다. 실제 클라우드 서버에서 받은 자격 증명은 화면이나 기록에 남기지 않습니다. 허가받지 않은 서비스에 내부 주소를 넣어 시험하지 않습니다.
