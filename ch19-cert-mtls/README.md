# 19강 인증서 운영과 mTLS

실습용 인증 기관(CA)을 직접 만들어 서버 인증서를 발급하고, 중간 인증서가 누락됐을 때와 인증서가 만료됐을 때의 오류를 확인합니다. 이어서 자동 갱신, 클라이언트의 인증서까지 확인하는 mTLS, 인증서 폐기(CRL)를 적용합니다.

## 필요한 것

- 1강에서 준비한 실습 VM
- 추가 도구: `nginx`, `openssl`, `curl` (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `net.sh` | 앱 서버(app), 주문 API(api), 침입한 기기(intruder)를 만들고 지운다 |
| `ca.sh` | 실습용 인증 기관: 만들기, 서버용과 클라이언트용 발급, 폐기 |
| `api.sh`, `api.conf` | 주문 API를 네 가지 설정(leaf, full, mtls, crl)으로 실행한다 |
| `call.sh` | 주문 API를 호출한다. 인증서 이름을 주면 그 클라이언트 인증서를 보낸다 |
| `watch_exp.py` | 서버에 직접 접속해 인증서의 남은 기간을 확인한다 |
| `renew.sh` | 남은 기간이 기준보다 적을 때만 새로 발급해 교체한다 |

## 실행 순서

### 1~3단계: 인증 기관과 서버 인증서

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch19-cert-mtls ~/ch19 && cd ~/ch19
sudo apt install -y nginx openssl curl
sudo systemctl disable --now nginx
sudo ./net.sh up
sudo ./ca.sh init
sudo ./ca.sh server api.market.example.com 90d
openssl x509 -in /run/ns19/api.crt -noout -subject -issuer -ext subjectAltName,extendedKeyUsage,basicConstraints
```

### 4~5단계: 중간 인증서 누락 오류와 수정

```bash
sudo ./api.sh leaf
./on.sh app ./call.sh
sudo ./api.sh full
./on.sh app ./call.sh
openssl verify -show_chain -CAfile /run/ns19/root.crt -untrusted /run/ns19/mid.crt /run/ns19/api.crt
```

### 6~7단계: 인증서 만료와 자동 갱신

```bash
sudo ./ca.sh server api.market.example.com 20s; sudo ./api.sh full; ./on.sh app ./call.sh
sleep 20; ./on.sh app ./call.sh
sudo ./renew.sh 30
sudo ./renew.sh 30
```

### 8~10단계: mTLS 적용, 인증서 이름에 따른 권한 제한, 폐기

```bash
./on.sh intruder ./call.sh
sudo ./api.sh mtls
./on.sh intruder ./call.sh
sudo ./ca.sh client app.market.example.com 1d; sudo ./ca.sh client report.market.example.com 1d
./on.sh app ./call.sh app
./on.sh app ./call.sh app /refund
./on.sh app ./call.sh report /refund
sudo ./ca.sh revoke report
./on.sh app ./call.sh report
sudo ./api.sh crl; ./on.sh app ./call.sh report
./on.sh app ./call.sh app
```

### 11단계: 정리

```bash
sudo ./net.sh down
cd ~ && rm -rf ~/ch19
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `Cannot open network namespace "app"` | 실습 네트워크가 없다 | `sudo ./net.sh up` |
| `unable to get local issuer certificate` | 서버가 중간 인증서를 보내지 않는다 | `sudo ./api.sh full` (5단계) |
| `certificate has expired` | 유효 기간이 20초인 인증서가 만료됐다 | `sudo ./renew.sh 30` |
| `No required SSL certificate was sent` | mTLS를 적용했는데 클라이언트 인증서를 보내지 않았다 | `./on.sh app ./call.sh app` |

## 주의

실습에서는 루트의 개인 키를 같은 서버에 둡니다. 실제로는 루트 키를 네트워크와 분리해 오프라인으로 보관합니다. 이 루트 인증서를 자기 브라우저나 서버에 등록하지 않습니다.
