#!/bin/bash
# 직원 PC가 받은 인증서를 누가 발급했는지 본다. usage: ./issuer.sh news.example.org
./on.sh pc curl -sv -m 5 -o /dev/null -x http://proxy.market.example.com:3128 --cacert /run/ns13/trust-company.crt https://$1/ 2>&1 | grep -E 'subject:|issuer:' | sed 's/^\*  *//'
