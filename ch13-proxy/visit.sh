#!/bin/bash
# 직원 PC가 프록시를 거쳐 접속한다. usage: ./visit.sh <주소> [trust-plain|trust-company] [curl 옵션…]
u=$1; t=${2:-trust-company}; shift; [ $# -gt 0 ] && shift; ./on.sh pc curl -sS -m 5 -x http://proxy.market.example.com:3128 --cacert /run/ns13/$t.crt "$@" "$u"
