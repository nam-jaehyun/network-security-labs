# 6강 라우팅 보안과 BGP

라우터 네 대로 작은 인터넷을 만들고, 한 라우터가 남의 주소 대역을 잘못 광고했을 때 사용자의 접속이 어디로 가는지 봅니다. Prefix 필터와 RPKI로 막고, BGP 세션에 비밀번호(TCP MD5)를 설정합니다.

## 필요한 것

- 1강에서 준비한 실습 VM
- 추가 도구: `frr`, `frr-rpki-rtrlib` (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `net.sh` | 라우터 isp(65001), market(65010), user(65020), other(65066)를 만들고 지운다 |
| `conf/` | 라우터별 처음 설정과, isp에 추가할 설정 조각(`filter.conf`, `rpki.conf`) |
| `routes.sh`, `vt.sh` | BGP 테이블 보기, 지정한 라우터에서 명령 실행 |
| `visit.sh` | user에서 하늘마켓(198.51.100.10)에 접속하면 어느 라우터가 응답하는지 본다 |
| `wrong.sh` | other가 하늘마켓의 대역을 잘못 광고한다(`24` 또는 `25`, `off`는 광고 중지) |
| `load.sh`, `unfilter.sh`, `pass.sh` | isp에 설정 추가하기, 필터 제거하기, BGP 세션에 비밀번호 설정하기 |
| `rtr.py`, `roa.txt` | 모의 RPKI 캐시 프로그램과 등록된 ROA 목록 |

## 실행 순서

### 1단계: 준비

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch06-routing-bgp ~/ch06 && cd ~/ch06
sudo apt install -y frr frr-rpki-rtrlib
sudo systemctl disable --now frr
sudo ./net.sh up
```

### 2~3단계: BGP 이웃 상태와 BGP 테이블

```bash
./vt.sh isp 'show ip bgp summary' | grep -A3 Neighbor | cut -c1-90
./routes.sh isp
./routes.sh user
./visit.sh
```

### 4~5단계: 같은 대역(/24)과 더 좁은 대역(/25)을 광고하는 경로 탈취

```bash
./wrong.sh 24
./routes.sh isp
./visit.sh
./wrong.sh 25
./routes.sh isp
./visit.sh
```

### 6단계: Prefix 필터 적용하기

```bash
cat conf/filter.conf
./load.sh filter
./routes.sh isp
./visit.sh
```

### 7~8단계: ROV 검증 결과 확인하고 Invalid 경로 버리기

```bash
./unfilter.sh
cat roa.txt
./load.sh rpki
./vt.sh isp 'show rpki prefix-table'
./routes.sh isp
./vt.sh isp 'conf t' 'router bgp 65001' 'address-family ipv4 unicast' \
  'neighbor 10.0.3.2 route-map CHECK in'
./routes.sh isp
./visit.sh
```

### 9단계: BGP 세션에 비밀번호 설정하기 (TCP MD5)

```bash
./pass.sh isp
./vt.sh isp 'show ip bgp summary' | grep 65010 | cut -c1-90
./visit.sh
./pass.sh market
./vt.sh isp 'show ip bgp summary' | grep 65010 | cut -c1-90
./visit.sh
```

### 10단계: 실습 환경 정리

```bash
sudo ./net.sh down
cd ~ && rm -rf ~/ch06
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `failed to connect to any daemons` | FRR이 꺼져 있다 | `sudo ./net.sh up` |
| BGP 테이블이 비어 있다 | 이웃 관계가 아직 없다 | 10초쯤 기다렸다가 다시 본다 |
| `응답이 없다` | 비밀번호를 한쪽에만 설정했다 | `./pass.sh market` |
| V, I, N 표시가 없다 | RPKI 캐시에 연결되지 않았다 | `./vt.sh isp 'show rpki cache-connection'`으로 확인 |

## 주의

주소는 문서용과 사설용, AS 번호는 사설용 값이고, 이 라우터들은 VM 외부와 연결되어 있지 않습니다. 실제 라우터에서 남의 대역을 광고하면 다른 네트워크의 접속이 끊길 수 있습니다.
