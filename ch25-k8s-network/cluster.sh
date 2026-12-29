#!/bin/bash
# 도커 안에 작은 쿠버네티스(kind)를 만들고 지운다. usage: ./cluster.sh tools | up | down
#   tools: kind와 kubectl을 ~/ch25/bin 에 받는다(시스템에 설치하지 않는다)
cd "$(dirname "$0")"; B=$PWD/bin; KIND=v0.33.0; KUBE=v1.37.0; C=ch25
case $1 in
tools) mkdir -p bin; curl -fsSLo bin/kind https://kind.sigs.k8s.io/dl/$KIND/kind-linux-amd64; curl -fsSLo bin/kubectl https://dl.k8s.io/release/$KUBE/bin/linux/amd64/kubectl; chmod +x bin/*; bin/kind version; bin/kubectl version --client | head -1;;
up) sudo $B/kind create cluster --name $C --kubeconfig $PWD/kc >kind.log 2>&1 || { tail -5 kind.log; exit 1; }; sudo chown $(id -u) kc; chmod 600 kc; $B/kubectl --kubeconfig kc wait --for=condition=Ready node --all --timeout=120s
sudo docker run -d --rm --name ch25-pay --network kind registry.k8s.io/e2e-test-images/agnhost:2.53 netexec --http-port=80 >/dev/null 2>&1; sudo docker inspect -f '{{.NetworkSettings.Networks.kind.IPAddress}}' ch25-pay > pay.ip; echo "외부 결제 회사 역할: $(cat pay.ip):80";;
down) sudo docker rm -f ch25-pay >/dev/null 2>&1; sudo $B/kind delete cluster --name $C 2>&1; rm -f kc pay.ip kind.log;;
*) echo "usage: $0 tools|up|down"; exit 1;; esac
