# 1강 위협 모델과 실습 네트워크

하늘마켓의 작은 네트워크(외부, 공개 서버, 사무실)를 컨테이너로 만들고, 공격자의 위치마다 무엇이 보이는지 확인한 뒤 위협의 우선순위를 정합니다.

## 필요한 것

- 실습 VM: Ubuntu 24.04 LTS, 4 vCPU, 메모리 8GB, 디스크 60GB
- Docker와 Compose (아래 1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `compose.yaml` | 네트워크 세 개(ext, dmz, lan)와 컨테이너 다섯 개(rt, web, pc, insider, outsider) |
| `Dockerfile`, `web.conf` | 실습 이미지와 웹 서버 설정(80 평문, 443 TLS) |
| `watch.sh` | 선택한 위치에서 로그인 통신을 캡처해 보이는 정보를 출력한다 |
| `flows.sh`, `allow.txt` | 라우터를 지나간 새 연결을 모아 허용할 통신 목록과 비교한다 |
| `threats.csv`, `risk.py` | 위협 목록, 위험도(가능성 × 영향) 순으로 정렬 |

## 실행 순서

### 1단계: 실습 VM 준비

```bash
sudo apt-get update && sudo apt-get install -y docker.io docker-compose-v2 git
sudo usermod -aG docker $USER      # 로그아웃한 뒤 다시 로그인한다
```

### 2단계: 실습 파일 받고 네트워크 실행하기

```bash
git clone https://github.com/nam-jaehyun/network-security-labs
cp -r network-security-labs/ch01-threat-model ~/ch01 && cd ~/ch01
docker compose up -d --build
```

### 3단계: 주소와 경로 확인하기

```bash
docker compose exec pc ip -br addr
docker compose exec pc ip route
docker compose exec pc traceroute -n 172.16.10.10
docker compose exec rt ip -br addr
```

### 4단계: 격리 확인하기

```bash
docker compose exec pc ping -c 1 -W 1 8.8.8.8
```

### 5단계: 위치별로 보이는 정보 (HTTP)

```bash
for w in insider outsider rt; do ./watch.sh $w http; done
```

### 6단계: 위치별로 보이는 정보 (HTTPS)

```bash
for w in insider outsider rt; do ./watch.sh $w https; done
```

### 7단계: 실제 통신을 허용 목록과 비교하기

```bash
cat allow.txt
./flows.sh
```

### 8단계: 위험도 점수로 우선순위 정하기

```bash
python3 risk.py
```

### 9단계: 실습 환경 정리

```bash
docker compose down
cd ~ && rm -rf ~/ch01
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `permission denied ... docker.sock` | docker 그룹이 아직 적용되지 않음 | 로그아웃한 뒤 다시 로그인 |
| `Pool overlaps with other one` | 같은 주소를 쓰는 다른 실습이 실행 중 | 그 폴더에서 `docker compose down` |
| `service "pc" is not running` | 컨테이너가 중지됨 | `docker compose up -d` |
| `packets=0`이 rt에서도 나옴 | 로그인 요청 전에 캡처가 끝남 | 한 번 더 실행 |

## 주의

이 폴더의 관찰과 시험은 직접 만든 격리된 컨테이너 안에서만 합니다. 허가 없이 다른 사람의 통신을 도청하면 법에 어긋납니다. docker 그룹은 root와 같은 수준의 권한을 주므로 실습 VM에서만 씁니다.
