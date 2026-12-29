# 12강 방화벽 설계와 망 분리

구역 여섯 개를 방화벽 하나로 잇고, 구역 사이에 허용할 연결을 규칙표로 적어 방화벽 규칙으로 바꿉니다. 한 구역이 침해됐을 때 어디까지 접속되는지 규칙을 바꾸기 전과 후를 비교하고, 망 연계처럼 파일을 검사해서 옮겨 봅니다.

## 필요한 것

- 1강에서 준비한 실습 VM
- 추가 도구: `nftables`, `netcat-openbsd` (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `net.sh`, `on.sh`, `port.py` | 구역 여섯 개(ext, dmz, app, db, office, admin)와 방화벽(fw)을 만들고 지운다 |
| `flat.csv`, `policy.csv` | 내부를 모두 허용한 규칙표, 필요한 연결만 허용한 규칙표 |
| `make.py` | 규칙표를 nftables 규칙으로 바꾼다 |
| `reach.py` | 구역마다 실제로 접속해 보고 접속된 포트를 표로 보여 준다. 한 구역이 침해됐을 때의 도달 범위도 단계별로 계산한다 |
| `lint.py` | 규칙표에서 고칠 곳을 찾는다 |
| `relay.py`, `outbox/` | 망 연계 모의 실습. 파일을 검사해서 옮긴다(모두 지어낸 파일) |

## 실행 순서

### 1단계: 실습 네트워크 구성

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch12-segmentation ~/ch12 && cd ~/ch12
sudo apt install -y nftables netcat-openbsd
sudo ./net.sh up
```

### 2~3단계: 내부를 모두 허용한 규칙과 도달 범위

```bash
cat flat.csv
python3 make.py flat.csv > flat.nft && ./on.sh fw nft -f flat.nft
python3 reach.py
python3 reach.py office
python3 reach.py dmz
```

### 4단계: 규칙표 점검

```bash
python3 lint.py flat.csv
```

### 5~6단계: 최소 허용 규칙표와 도달 범위

```bash
cat policy.csv
python3 make.py policy.csv > policy.nft; tail -n +6 policy.nft | head -8
python3 lint.py policy.csv
./on.sh fw nft -f policy.nft
python3 reach.py
python3 reach.py office
python3 reach.py dmz
```

### 7단계: 망 연계의 파일 검사

```bash
ls outbox
python3 relay.py outbox inbox
ls inbox
```

### 8단계: 실습 환경 정리

```bash
sudo ./net.sh down
cd ~ && rm -rf ~/ch12
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `Cannot open network namespace "fw"` | 실습 네트워크가 없다 | `sudo ./net.sh up` |
| `reach.py`가 멈춘 것처럼 보인다 | 막힌 접속마다 1초를 기다린다 | 몇 초 기다린다 |
| 규칙을 바꿨는데 결과가 같다 | csv만 고치고 다시 적용하지 않았다 | `make.py`와 `nft -f`를 다시 실행한다 |
| `KeyError` | csv의 첫 줄(제목)을 고쳤다 | 저장소의 `policy.csv`와 비교한다 |

## 주의

`outbox`의 이름과 번호는 모두 지어낸 값입니다. 실제 개인정보로 시험하지 않습니다.
