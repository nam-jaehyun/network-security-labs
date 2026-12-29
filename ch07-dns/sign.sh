#!/bin/bash
# 두 존에 서명하고, 상위 존에 하위 존 KSK의 해시값(DS)을 넣는다. usage: ./sign.sh
set -e; cd "$(dirname "$0")"; mkdir -p keys; cd keys; rm -f K* dsset* anchor
for z in market.example.com example.com; do
  dnssec-keygen -q -a ECDSAP256SHA256 -f KSK $z >/dev/null; dnssec-keygen -q -a ECDSAP256SHA256 $z >/dev/null
  cat ../zones/$z K$z.+*.key > $z.tmp; [ $z = example.com ] && cat dsset-market.example.com. >> $z.tmp
  dnssec-signzone -o $z -f ../zones/$z.signed $z.tmp >/dev/null 2>&1; rm $z.tmp
done
grep -h ' 257 ' Kexample.com.+*.key > anchor
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 30 -subj /CN=ns1.market.example.com -addext subjectAltName=DNS:ns1.market.example.com -keyout ns1.key -out ns1.crt 2>/dev/null
echo "두 존에 서명했다"; cat dsset-market.example.com. | tr -s ' \t' ' '
