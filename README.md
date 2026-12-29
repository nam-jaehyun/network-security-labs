# network-security-labs

「네트워크 보안」 강의의 "따라 해 보기" 실습 파일 저장소입니다. 슬라이드에는 명령과 확인할 출력만 싣고, 전체 파일과 실행 순서는 이 저장소에 둡니다. 폴더 번호는 강의 번호와 같습니다.

가상의 온라인 식품 쇼핑몰 하늘마켓(market.example.com)의 네트워크를 실습 VM 한 대 안에 만들어 씁니다. 1~2강은 Docker 컨테이너를, 3강부터는 주로 리눅스 네트워크 네임스페이스를 씁니다. 관찰과 공격 실습은 **내가 만든 격리된 실습 환경 안에서만** 실행합니다(아래 "주의").

실습 VM의 홈 디렉터리에서 받아 `~/network-security-labs`에 둡니다.

```bash
cd ~
git clone https://github.com/nam-jaehyun/network-security-labs
```

## 강의별 폴더

| 폴더 | 강의 | 내용 | 환경 |
|---|---|---|---|
| [ch01-threat-model](ch01-threat-model/) | 1강 위협 모델과 실습 네트워크 | 라우터, 웹 서버, 직원 PC, 공격자 둘로 된 실습 네트워크, 공격자의 위치마다 보이는 통신 비교(HTTP와 HTTPS), 실제 통신과 허용 목록 비교, 위험도 계산(`risk.py`) | sec-1 (Docker) |
| [ch02-packet-analysis](ch02-packet-analysis/) | 2강 패킷 분석 | 라우터에서 캡처한 파일(`office.pcap`)을 tcpdump와 tshark로 분석, 캡처 필터와 표시 필터, TCP 흐름, 왕복 시간과 재전송, 이상 트래픽 세 가지 찾기(`top.sh`, `ports.sh`, `beat.sh`) | sec-1 (Docker) |
| [ch03-link-layer](ch03-link-layer/) | 3강 링크 계층 보안 | 네임스페이스로 만든 스위치에서 MAC 주소 테이블과 ARP 캐시 확인, ARP 스푸핑과 가짜 DHCP 서버 확인, 스위치 검사 규칙(`guard.nft`)으로 차단, VLAN 분리, 포트 보안 | sec-1 |
| [ch04-ip-layer](ch04-ip-layer/) | 4강 IP 계층 보안 | IP 스푸핑과 역경로 검사(uRPF), 단편화와 경로 MTU 탐색(PMTUD), ICMP 허용 목록(`icmp.nft`), IPv6 링크 로컬 주소, 위조 라우터 광고(Rogue RA)와 RA Guard(`ra-guard.nft`) | sec-1 |
| [ch05-transport](ch05-transport/) | 5강 TCP와 UDP 보안 | 3-way Handshake와 ISN, 포트 상태별 응답, 반개방 연결과 SYN Cookie, DNS 응답의 증폭 배율 측정과 축소 | sec-1 |
| [ch06-routing-bgp](ch06-routing-bgp/) | 6강 라우팅 보안과 BGP | FRRouting으로 만든 AS 네 개, 다른 AS의 대역을 잘못 광고했을 때의 영향, Prefix 필터, RPKI 캐시(`rtr.py`)와 경로 출처 검증(ROV), BGP 세션 인증(TCP MD5) | sec-1 (FRR) |
| [ch07-dns](ch07-dns/) | 7강 DNS 보안 | DNS 위임과 캐시, 위조 응답이 캐시에 남는 과정, DNSSEC 서명과 검증, DNS over TLS(DoT), 질의 로그에서 DNS 터널링 탐지와 차단 | sec-1 |
| [ch08-scan-assets](ch08-scan-assets/) | 8강 스캐닝과 자산 파악 | nmap으로 호스트, 포트, 버전, 인증서 확인, 자산 목록과 비교해 미등록 호스트 찾기, 출발지별 포트 수로 스캔 탐지, 노출 줄이기 | sec-1 |
| [ch09-dos](ch09-dos/) | 9강 DoS와 DDoS | 웹 서버의 처리 한계 측정, 무거운 요청과 회선 포화가 다른 사용자에게 주는 영향, Flow 기록(`flows.csv`)과 서버 지표에서 세 가지 공격 구분하기 | sec-1 |
| [ch10-ddos-defense](ch10-ddos-defense/) | 10강 DDoS 완화 설계 | 앞단 프록시의 속도 제한과 캐시, 원본 서버 접근 제한, 라우터 규칙(`shield.nft`), 블랙홀 라우팅의 부작용 | sec-1 |
| [ch11-nftables](ch11-nftables/) | 11강 패킷 필터와 nftables | 상태 비저장 필터의 허점, 상태 추적 규칙(`firewall.nft`), 규칙 추적(nftrace), 규칙 순서 오류 찾기, 자동으로 복구되는 규칙 적용 | sec-1 |
| [ch12-segmentation](ch12-segmentation/) | 12강 방화벽 설계와 망 분리 | 구역별 규칙표(`policy.csv`)를 nftables 규칙으로 변환, 한 구역이 침해됐을 때의 도달 범위 비교, 규칙 점검, 망 연계의 파일 검사 | sec-1 |
| [ch13-proxy](ch13-proxy/) | 13강 프록시와 TLS 검사 | 정방향 프록시(squid)로 웹 접속 통제, 도메인 차단, 회사 CA를 쓰는 TLS 검사와 예외, 인증서 고정, 웹 방화벽(ModSecurity, OWASP CRS)과 오탐 처리 | sec-1 |
| [ch14-ids-ips](ch14-ids-ips/) | 14강 IDS와 IPS의 원리 | 미러링한 트래픽 사본으로 탐지(Suricata), 나눠 보낸 요청과 스트림 재조립, 인코딩한 요청과 오탐, 정밀도 계산, 인라인 차단, 센서가 멈췄을 때의 동작 | sec-1 |
| [ch15-rules](ch15-rules/) | 15강 탐지 규칙 작성 | 시험용 PCAP 만들기, Suricata 규칙을 v1부터 v5까지 개선, 횟수와 상태, 경고와 로그 연결, 규칙 자동 시험 | sec-1 |
| [ch16-zeek-netflow](ch16-zeek-netflow/) | 16강 Zeek과 NetFlow | Zeek 로그와 Flow 기록 읽기, 어제와 비교해 처음 관찰된 연결 찾기, 새벽에 일어난 사고 조사, 샘플링과 로그 용량 비교 | sec-1 (Docker) |
| [ch17-anomaly](ch17-anomaly/) | 17강 이상 탐지 | 시간대별 기준선, 비콘의 간격, DNS 터널링에 쓰인 이름의 특징, 대량 업로드, Isolation Forest와 비교 | sec-1 |
| [ch18-tls13](ch18-tls13/) | 18강 TLS 1.3 | TLS 1.2와 1.3의 핸드셰이크 비교, 연결 시간 측정, 캡처한 통신을 서버의 개인 키로 복호화하기(순방향 비밀성), 0-RTT, 서버 설정 점검 | sec-1 |
| [ch19-cert-mtls](ch19-cert-mtls/) | 19강 인증서 운영과 mTLS | 실습용 인증 기관(CA), 중간 인증서 누락, 인증서 만료와 자동 갱신, mTLS, 클라이언트 이름별 권한, 인증서 폐기(CRL) | sec-1 |
| [ch20-ipsec](ch20-ipsec/) | 20강 IPsec과 IKEv2 | 본사와 매장을 연결하는 IPsec 터널, 터널이 끊겼을 때의 평문 유출, 연결 실패의 원인 진단, NAT Traversal, MTU 문제와 MSS Clamping | sec-1 |
| [ch21-wireguard-ssh](ch21-wireguard-ssh/) | 21강 WireGuard와 SSH | WireGuard 원격 접속 VPN, 공개 키와 Allowed IPs, 로밍, 점프 호스트, SSH 인증서와 접속 기록 | sec-1 |
| [ch22-wireless](ch22-wireless/) | 22강 무선과 802.1X | 가상 무선 장치로 WPA2와 WPA3 접속, 802.1X와 RADIUS, 사용자별 VLAN, 계정 비활성화, 비인가 AP 탐지와 서버 인증서 검증 | sec-1 |
| [ch23-zero-trust](ch23-zero-trust/) | 23강 NAC·Zero Trust·SASE | 네트워크 전체를 여는 VPN 방식과 게이트웨이(PEP) 방식 비교, 사용자·기기·기기 상태에 따른 판단(PDP), 다중 인증, 계정 비활성화, 접근 기록 | sec-1 |
| [ch24-cloud-network](ch24-cloud-network/) | 24강 클라우드 네트워크 | 설정 파일로 만드는 모의 VPC, 보안 그룹 점검, 메타데이터 서비스와 IMDSv2, NACL의 응답 차단, 흐름 로그 | sec-1 |
| [ch25-k8s-network](ch25-k8s-network/) | 25강 쿠버네티스 네트워크 | kind로 만드는 작은 쿠버네티스 클러스터, NetworkPolicy의 기본 거부와 허용, 라벨 변경으로 정책 우회, 공개된 Service와 토큰 점검 | sec-1 (Docker) |
| [ch26-incident](ch26-incident/) | 26강 종합: 침입 트래픽 분석 | 증거 보존과 해시, 침해지표로 침입 경로 추적, 타임라인과 침해 범위, 탐지와 차단 규칙, 침해사고 보고서 | sec-1 (Docker) |

## 실습 환경

- Ubuntu 24.04 LTS, 4 vCPU, 메모리 8GB, 디스크 60GB인 VM 한 대
- Docker와 Compose (1강 1단계에서 설치)

## 주의

- 실습 네트워크는 VM 외부와 연결되지 않게 만들었습니다(컨테이너는 `internal`, 네임스페이스는 외부 연결 없음). 이 설정을 바꾸지 않습니다.
- 허가 없이 다른 사람의 네트워크를 스캔하거나 통신을 도청하면 정보통신망법, 통신비밀보호법 등에 따라 처벌받을 수 있습니다.

## 라이선스

[MIT License](LICENSE)
