#!/bin/bash
# 남은 기간이 기준보다 적으면 새로 발급하고, 체인·이름·키 쌍을 확인한 뒤 교체한다. 매일 실행해도 된다. usage: sudo ./renew.sh <며칠>
P=/run/ns19; h=api.market.example.com; cd "$(dirname "$0")"
ip netns exec app python3 watch_exp.py $h $1 && { echo "할 일 없음"; exit; }
mkdir -p $P/old; cp -p $P/api.crt $P/api.key $P/api.full.pem $P/old/        # 확인에 실패하면 되돌릴 인증서와 키
./ca.sh server $h 90d
openssl verify -verify_hostname $h -CAfile $P/root.crt -untrusted $P/mid.crt $P/api.crt \
  && [ "$(openssl x509 -in $P/api.crt -noout -pubkey)" = "$(openssl pkey -in $P/api.key -pubout)" ] \
  || { cp -p $P/old/* $P/; echo "확인 실패: 이전 인증서로 되돌렸다"; exit 1; }
ip netns exec api nginx -c $P/api.conf -s reload 2>/dev/null; sleep 0.5; ip netns exec app python3 watch_exp.py $h $1
