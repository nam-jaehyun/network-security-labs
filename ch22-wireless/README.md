# 22강 무선과 802.1X

실제 전파 없이 리눅스 커널의 가상 무선 장치로 AP와 노트북을 만듭니다. WPA2와 WPA3로 접속해 보고, 기업용 방식인 802.1X에서 RADIUS 서버가 알려 준 VLAN ID에 따라 AP가 사용자를 서로 다른 VLAN에 연결하는 것을 확인합니다. 마지막으로 같은 SSID를 쓰는 비인가 AP를 찾고, 노트북이 서버 인증서를 검증해 접속을 거절하게 합니다.

## 필요한 것

- 1강에서 준비한 실습 VM (커널 모듈 `mac80211_hwsim`을 올릴 수 있어야 합니다)
- 추가 도구: `linux-modules-extra`, `hostapd`, `wpasupplicant`, `iw`, `tcpdump` (1단계에서 설치)

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `net.sh` | AP(ap), 노트북(sta), 비인가 AP(rogue), RADIUS 서버(radius)를 만들고 지운다 |
| `ap.sh` | AP를 켠다: `psk`(WPA2), `sae`(WPA3), `eap`(802.1X), `rogue`, `off` |
| `radius.sh` | RADIUS 서버를 켜고, 한 사용자의 계정을 비활성화한다 |
| `join.sh` | 노트북을 무선 네트워크에 접속시킨다 |
| `handshake.sh`, `state.sh` | 방금 주고받은 Handshake, 현재 무선 연결 상태 |
| `wire.sh` | AP와 RADIUS 서버 사이의 패킷을 캡처하면서 접속하고, AP가 연결한 VLAN 브리지를 보여 준다 |
| `speed.py` | WPA2 비밀번호를 모두 대입하는 데 걸릴 시간을 추정한다 |
| `survey.sh`, `survey_ap.py`, `allowed.csv` | 주변 AP를 스캔해 허용 목록과 비교한다 |

## 실행 순서

### 1단계: 준비

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch22-wireless ~/ch22 && cd ~/ch22
sudo apt install -y linux-modules-extra-$(uname -r) hostapd wpasupplicant iw tcpdump
sudo ./net.sh up
```

### 2~4단계: WPA2와 WPA3

```bash
sudo ./ap.sh psk spring-7421
sudo ./join.sh psk wrong-pass
sudo ./join.sh psk spring-7421
sudo ./handshake.sh
python3 speed.py
sudo ./ap.sh sae spring-7421
sudo ./join.sh sae spring-7421
sudo ./handshake.sh
sudo ./state.sh | grep pmf
```

### 5~7단계: 802.1X와 RADIUS

```bash
sudo ./radius.sh start; sudo ./ap.sh eap
sudo ./join.sh eap kim spring-7421
sudo ./state.sh | grep -E 'key_mgmt|selected|^ssid'
sudo ./wire.sh kim spring-7421
sudo ./wire.sh lee autumn-1138
sudo ./radius.sh off lee; sudo ./join.sh eap lee autumn-1138
sudo ./join.sh eap kim spring-7421
```

### 8~9단계: 비인가 AP 탐지와 서버 인증서 검증

```bash
sudo ./ap.sh rogue
sudo ./survey.sh
cat allowed.csv
sudo ./ap.sh off; sudo ./join.sh eap kim spring-7421
sudo ./join.sh eap kim spring-7421 nocheck
```

### 10단계: 정리

```bash
sudo ./net.sh down
cd ~ && rm -rf ~/ch22
```

실습 프로그램은 네트워크 네임스페이스 안에서만 실행되므로 VM의 `hostapd`, `wpa_supplicant` 서비스 설정은 바뀌지 않습니다. 명령에 넣은 비밀번호는 셸의 명령 기록에 남을 수 있습니다.

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `Module mac80211_hwsim not found` | 커널의 추가 모듈이 없다 | `sudo apt install linux-modules-extra-$(uname -r)` |
| `Cannot open network namespace "ap"` | 실습 네트워크가 없다 | `sudo ./net.sh up` |
| `join.sh`가 아무것도 출력하지 않고 끝난다 | AP가 꺼져 있다 | 그 단계의 `sudo ./ap.sh` 명령(`psk`, `sae`, `eap` 등)을 다시 실행한다 |
| `reason=WRONG_KEY` | 비밀번호가 다르다 | AP에 설정한 비밀번호로 다시 접속한다 |

## 주의

가상 장치라서 전파가 나가지 않습니다. 실제 무선 장비로는 승인받은 곳에서만 시험합니다. 남의 네트워크에 무단으로 접속하거나 통신을 방해하면 불법입니다. 실습에서 쓴 비밀번호를 실제 와이파이에 쓰지 않습니다.
