# 17강 이상 탐지

8일 치 연결 기록과 DNS 기록에서 이상 네 가지(새벽의 연결 급증, 비콘, DNS 터널링, 대량 업로드)를 찾습니다. 시간대별 기준선, 연결 간격, DNS 이름의 특징, 업로드 양을 차례로 분석하고, 같은 기록을 Isolation Forest에도 넣어 무엇을 찾고 무엇을 놓치는지 비교합니다.

## 필요한 것

- 1강에서 준비한 실습 VM
- 추가 도구: `python3-sklearn` (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `mklog.py` | 8일 치 기록 `conn.csv`, `dns.csv`를 만든다. 네트워크로는 아무것도 보내지 않는다 |
| `hourly.py` | 시간대별 연결 수를 하루 전체의 평균(`mean`) 또는 같은 시각의 평균(`hour`)과 비교한다. z-score의 절댓값이 3을 넘은 시간을 출력한다 |
| `beacon.py` | 간격이 일정한 연결을 찾는다. `--new`는 처음 보는 목적지만 고른다. 변동 계수는 간격의 표준편차 ÷ 평균이다 |
| `dnslen.py` | DNS 질의를 기기와 도메인으로 묶어 이름의 길이, 엔트로피, 고유한 이름 수를 본다 |
| `upload.py` | PC마다 외부로 보낸 양을 자신의 평일 평균, 동료의 중앙값과 비교한다 |
| `forest.py` | PC의 하루를 특징 다섯 개로 바꾸어 Isolation Forest로 이상 점수를 계산한다. 인자는 이상 비율(contamination)이고 기본값은 0.05다 |

## 실행 순서

### 1~2단계: 준비, 기록의 형식 확인

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch17-anomaly ~/ch17 && cd ~/ch17
sudo apt install -y python3-sklearn
python3 mklog.py
head -4 conn.csv; head -3 dns.csv
```

### 3~4단계: 하루 평균, 같은 시각의 평균과 비교하기

```bash
python3 hourly.py mean
python3 hourly.py hour
```

### 5~7단계: 비콘, DNS 터널링, 대량 업로드 찾기

```bash
python3 beacon.py
python3 beacon.py --new
python3 dnslen.py
python3 upload.py
```

### 8단계: Isolation Forest로 이상 PC 찾기

```bash
python3 forest.py
python3 forest.py 0.2
```

### 9단계: 실습 폴더 정리

```bash
cd ~ && rm -rf ~/ch17
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `No module named 'sklearn'` | 패키지가 설치되지 않았다 | `sudo apt install python3-sklearn` |
| `No such file ... conn.csv` | 기록을 만들지 않았다 | `python3 mklog.py` |
| `forest.py`의 점수가 조금 다르다 | 라이브러리 버전이 다르다 | 정상이다. 순위와 가장 다른 특징을 비교한다 |

## 주의

실습의 기록은 모두 만들어 낸 것입니다. 실제 직원의 기록을 이렇게 살펴볼 때는 목적과 볼 수 있는 사람을 미리 정하고 알려야 합니다.
