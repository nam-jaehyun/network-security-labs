#!/bin/bash
# 노트북의 공개 키에 짧은 인증서를 발급한다. usage: sudo ./sign.sh <이름> <역할> <기간>     예: sudo ./sign.sh kim db-admin 5m
P=/opt/ns21; ssh-keygen -q -s $P/user_ca -I "$1" -n "$2" -V "+$3" -O clear -O permit-pty -O permit-port-forwarding $P/id.pub; ssh-keygen -L -f $P/id-cert.pub | grep -A1 -E 'Key ID|Valid|Principals' | grep -vE 'Serial|Critical|^--' | sed 's/^ *//' | paste -sd' ' | sed 's/ Valid/\nValid/; s/ Principals/\nPrincipals/'
