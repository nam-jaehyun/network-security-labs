#!/bin/bash
# 규칙을 안전하게 바꾼다: 문법 검사 → 현재 규칙 백업 → 적용 → 5초 안에 ok를 입력하지 않으면 복구한다. usage: ./apply.sh firewall.nft [ok]
trap '' HUP                                       # 터미널 연결이 끊겨도 끝까지 실행해 복구한다
B=/tmp/ns11-before.nft
./on.sh fw nft -c -f $1 || { echo "문법 오류가 있어 적용하지 않았다"; exit 1; }
{ echo "flush ruleset"; ./on.sh fw nft list ruleset; } > $B || exit 1
./on.sh fw nft -f $1 || { echo "적용하지 못했다. 이전 규칙이 그대로 남아 있다"; exit 1; }
a=$2; [ "$a" = ok ] || { echo "적용했다. 유지하려면 5초 안에 ok를 입력한다"; read -t 5 a; }
if [ "$a" = ok ]; then echo "확인했다. 새 규칙을 유지한다"; else ./on.sh fw nft -f $B && echo "확인이 없어 이전 규칙으로 복구했다"; fi
