#!/bin/bash
# CA(인증 기관) 둘을 만든다: 외부 사이트의 인증서를 발급한 공인 CA 역할(world)과 회사의 TLS 검사용(company). usage: ./certs.sh
cd /run/ns13; for c in world company; do openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 30 -subj "/CN=$c CA" -addext basicConstraints=critical,CA:TRUE -keyout $c.key -out $c.crt 2>/dev/null; done
openssl req -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -subj /CN=example.org -keyout ext.key -out ext.csr 2>/dev/null
printf 'subjectAltName=DNS:news.example.org,DNS:bank.example.org,DNS:game.example.org' > ext.cnf; openssl x509 -req -in ext.csr -CA world.crt -CAkey world.key -CAcreateserial -days 20 -extfile ext.cnf -out ext.crt 2>/dev/null
cat ext.crt ext.key > ext.pem; cat company.crt company.key > company.pem; cat world.crt > trust-plain.crt; cat world.crt company.crt > trust-company.crt; chmod 644 *
