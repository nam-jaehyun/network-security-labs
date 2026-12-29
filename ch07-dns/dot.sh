#!/bin/bash
# DoT(DNS over TLS)로 질의한다. 인증서의 이름이 기대한 이름과 다르면 연결을 끊는다. usage: ./on.sh pc ./dot.sh <기대하는 서버 이름>
exec kdig +short +tls-ca=keys/ns1.crt +tls-hostname=$1 @172.16.20.53 www.market.example.com
