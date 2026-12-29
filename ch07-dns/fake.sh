#!/bin/bash
# 권한 서버로 가는 라우터의 경로를 가짜 서버로 바꾼다(경로 중간에서 응답을 위조하는 상황). usage: sudo ./fake.sh on|off
case $1 in
on) ip -n rt route replace 172.16.10.53/32 via 172.16.10.66 && echo "권한 서버 대신 fake가 응답한다";;
off) ip -n rt route del 172.16.10.53/32 && echo "경로를 되돌렸다";;
*) echo "usage: sudo $0 on|off"; exit 1;;
esac
