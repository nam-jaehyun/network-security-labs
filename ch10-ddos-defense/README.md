# 10강 DDoS 완화 설계

원본 서버 앞에 프록시를 세우고, 속도 제한과 캐시, 원본 접근 제한, 라우터 규칙을 하나씩 더하며 정상 사용자의 응답 시간이 어떻게 달라지는지 측정합니다. 마지막으로 블랙홀 라우팅의 부작용을 확인합니다.

실행 결과의 `pc`는 정상 사용자, `load`는 부하 호스트의 측정값입니다. "중앙값"은 응답 시간의 중앙값이고, "거절(429)"은 속도 제한에 걸린 횟수입니다.

## 필요한 것

- 1강에서 준비한 실습 VM
- 추가 도구: `nginx`, `nftables`, `curl`, `netcat-openbsd` (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `net.sh` | 정상 사용자(pc), 부하 호스트(load), 앞단 프록시(edge), 원본 서버(web)를 만들고 지운다 |
| `shop.py` | 워커가 4개인 원본 서버. 받은 요청 수를 센다 |
| `edge.sh` | 앞단 프록시를 켠다: `plain` 그대로, `limit` 검색을 출발지당 초당 2번으로 제한, `cache` 첫 페이지를 10초 동안 캐시 |
| `measure.py`, `with.sh` | 처리량과 응답 시간 측정, 부하를 주는 동안 정상 사용자의 응답 시간 측정 |
| `shield.nft` | 라우터 규칙: 원본 직접 접속, 반사 공격의 출발지 포트, 너무 많은 새 연결 차단 |
| `reflect.sh`, `blackhole.sh` | UDP 53번에서 한 개 보내기, 블랙홀 라우팅 켜고 끄기 |

## 실행 순서

### 1단계: 준비

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch10-ddos-defense ~/ch10 && cd ~/ch10
sudo apt install -y nginx nftables curl netcat-openbsd
sudo systemctl disable --now nginx      # 실습에서는 edge 안에서 따로 실행한다
sudo ./net.sh up
```

### 2~3단계: 대책이 없을 때의 측정, 검색 속도 제한

```bash
./on.sh pc python3 measure.py / 1 3
./with.sh /search 16
sudo ./edge.sh limit
./with.sh /search 16
```

### 4단계: 첫 페이지 캐시 적용

```bash
./with.sh / 32
sudo ./edge.sh cache
./with.sh / 32
./on.sh pc curl -sI http://198.51.100.10/ | grep X-Cache
```

### 5~6단계: 원본 직접 접속 차단, 라우터 규칙 확인

```bash
./on.sh load curl -s -m 2 http://172.16.10.10/; echo "종료 코드 $?"
sudo ip netns exec rt nft -f shield.nft
./on.sh load curl -s -m 2 http://172.16.10.10/; echo "종료 코드 $?"
./on.sh load curl -s http://198.51.100.10/search
./with.sh / 32
./reflect.sh
./on.sh rt nft list chain inet shield check | grep -o 'counter.*'
```

5단계의 마지막 명령은 캐시하지 않는 `/search`를 요청합니다. `ok`가 나오면 앞단 프록시가 원본 서버에 정상적으로 접속한 것입니다.

### 7단계: 블랙홀 라우팅

```bash
./blackhole.sh on
./on.sh pc curl -s -m 2 http://198.51.100.10/; echo "종료 코드 $?"
./blackhole.sh off
./on.sh pc curl -s -m 2 http://198.51.100.10/
```

### 8단계: 정리

```bash
sudo ./net.sh down
cd ~ && rm -rf ~/ch10
```

숫자는 VM의 성능에 따라 달라집니다. 값이 늘고 줄어드는 방향이 같으면 됩니다.

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `Cannot open network namespace "edge"` | 실습 네트워크가 없다 | `sudo ./net.sh up` |
| `성공한 요청 없음  거절(429)` | 앞선 요청으로 속도 제한에 걸려 있다 | 몇 초 기다렸다가 다시 측정한다 |
| `502 Bad Gateway` | 앞단이 원본에 연결하지 못했다 | `sudo ./net.sh up`으로 새로 만든다 |
| `curl` 종료 코드 28 | 제한 시간 안에 응답이 없었다 | 의도한 차단인지 단계를 확인한다 |

## 주의

`measure.py`는 내가 만든 서버에만 요청합니다. 허가받지 않은 서비스에 부하를 걸지 않습니다.
