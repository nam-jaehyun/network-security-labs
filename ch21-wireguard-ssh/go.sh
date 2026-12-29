#!/bin/bash
# 노트북에서 SSH로 접속한다. usage: ./on.sh laptop ./go.sh gw | jump     jump: 점프 호스트를 거쳐 db로
P=/opt/ns21; o="-F none -i $P/id -o UserKnownHostsFile=$P/known -o GlobalKnownHostsFile=/dev/null -o StrictHostKeyChecking=accept-new -o ConnectTimeout=3 -o BatchMode=yes -o IdentitiesOnly=yes"; c='echo "$(whoami) @ $(ip -4 -o addr show eth0 | tr -s " " | cut -d" " -f4)"'
case $1 in gw) ssh $o student@203.0.113.10 "$c";; jump) ssh $o -o "ProxyCommand=ssh $o -W %h:%p student@203.0.113.10" student@172.16.12.10 "$c";; esac 2>&1 | grep -vE 'Permanently added|^@@|post-quantum|^$' | head -6
