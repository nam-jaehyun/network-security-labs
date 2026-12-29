#!/bin/bash
# 실습 클러스터에 kubectl을 쓴다. usage: ./k.sh get pods -A
cd "$(dirname "$0")"; exec bin/kubectl --kubeconfig kc "$@"
