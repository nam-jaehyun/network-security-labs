#!/bin/bash
# 앱이 서버의 공개키를 미리 저장해 둔 경우(인증서 고정, Certificate Pinning)를 흉내 낸다. usage: ./pin.sh
p=$(openssl x509 -in /run/ns13/ext.crt -pubkey -noout | openssl pkey -pubin -outform der | openssl dgst -sha256 -binary | base64)
./visit.sh https://news.example.org/ trust-company --pinnedpubkey sha256//$p
