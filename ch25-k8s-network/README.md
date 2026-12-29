# 25강 쿠버네티스 네트워크

Docker 안에 작은 쿠버네티스(kind)를 만들고, 상점의 웹, 앱, 데이터베이스를 올립니다. 처음에는 모든 Pod가 서로 접속된다는 것을 확인하고, NetworkPolicy로 모두 막은 뒤 필요한 통신만 허용합니다. 라벨을 바꿔 정책을 우회해 보고, 클러스터 설정을 점검하는 방법도 실습합니다.

## 필요한 것

- 1강에서 준비한 실습 VM (Docker 포함, 메모리 4GB 이상)
- `kind`와 `kubectl`은 이 폴더의 `bin/`에 받습니다. 시스템에 설치하지 않습니다

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| `cluster.sh` | 도구 받기, 클러스터와 외부 결제 회사 역할의 컨테이너 만들기, 지우기 |
| `k.sh` | 이 클러스터에 `kubectl` 명령을 실행한다 |
| `shop.yaml` | 상점(market)의 web, app, db와 다른 팀(dev)의 probe |
| `deny.yaml` | market의 기본 거부 |
| `allow.yaml.in` | 필요한 통신만 허용하는 정책. `PAY`를 결제 회사의 주소로 바꿔 쓴다 |
| `helper.yaml` | 7단계에서 만드는 임시 Pod. 라벨은 `app: tool` |
| `reach.sh` | Pod마다 어디에 접속되는지 시험해 표로 보여 준다 |
| `audit.py` | 기본 거부, 외부 노출, API 토큰을 점검한다. 설정은 바꾸지 않는다 |

## 실행 순서

### 1~2단계: 클러스터 만들기와 상점 배포

```bash
cd ~/network-security-labs && git pull && cd ~
cp -r network-security-labs/ch25-k8s-network ~/ch25 && cd ~/ch25
./cluster.sh tools
./cluster.sh up
./k.sh apply -f shop.yaml | tail -1; ./k.sh wait --for=condition=Available deploy --all -A --timeout=180s
./k.sh get pods -n market -o wide | cut -c1-68
```

### 3~4단계: 정책이 없을 때의 접속 시험과 설정 점검

```bash
./reach.sh
python3 audit.py
```

### 5~6단계: 기본 거부와 필요한 통신만 허용하기

```bash
./k.sh apply -f deny.yaml; sleep 2; ./reach.sh
sed "s/PAY/$(cat pay.ip)/" allow.yaml.in > allow.yaml; ./k.sh apply -f allow.yaml; sleep 2; ./reach.sh
```

### 7단계: 라벨을 바꿔 정책 우회하기

```bash
./k.sh apply -f helper.yaml; ./k.sh wait -n market --for=condition=Ready pod/helper --timeout=60s
./k.sh exec -n market helper -- /agnhost connect db.market:5432 --timeout=2s; echo "종료 코드 $?"
./k.sh label -n market pod helper app=app --overwrite; sleep 2; ./k.sh exec -n market helper -- /agnhost connect db.market:5432 --timeout=2s; echo "종료 코드 $?"
```

### 8~9단계: 노출된 Service와 토큰을 찾아 없애기

```bash
./k.sh expose -n dev deploy probe --name=probe-out --type=NodePort --port=8080; python3 audit.py
./k.sh delete -n dev svc probe-out; ./k.sh delete -n market pod helper --now; ./k.sh apply -f <(sed 's/market/dev/' deny.yaml); python3 audit.py
./reach.sh
```

### 10단계: 실습 환경 정리

```bash
./cluster.sh down
cd ~ && rm -rf ~/ch25
```

## 자주 만나는 오류

| 증상 | 원인 | 해결 |
|---|---|---|
| `bin/kubectl: No such file or directory` | 도구를 받지 않았다 | `./cluster.sh tools` |
| `./k.sh`에서 `The connection to the server … was refused` | VM을 다시 켜는 등으로 노드 컨테이너가 멈췄다 | `sudo docker ps -a`로 상태를 확인한다. `./cluster.sh down`, `./cluster.sh up`으로 다시 만들고 2단계부터 진행한다 |
| `ImagePullBackOff` | 이미지 이름, 레지스트리 인증, 연결 문제로 이미지를 받지 못했다 | `./k.sh describe pod -n market`의 Events에서 원인을 확인한다. 연결 문제였다면 해결된 뒤 자동으로 다시 받는다 |
| 표가 정책과 다르다 | 정책이 반영되는 데 몇 초가 걸린다 | `./reach.sh`를 다시 실행한다 |

## 주의

`kc` 파일은 이 클러스터의 관리자 권한이 든 kubeconfig입니다. 실제 클러스터의 kubeconfig를 저장소에 올리거나 다른 사람에게 보내지 않습니다.
