#!/bin/bash
# isp와 market 사이의 BGP 세션에 비밀번호(TCP MD5)를 설정한다. 한쪽에만 설정하면 세션이 끊긴다. usage: ./pass.sh isp | market
case $1 in
  isp) ./vt.sh isp 'conf t' 'router bgp 65001' 'neighbor 10.0.1.2 password Spring2027' 'end' 'clear ip bgp 10.0.1.2';;
  market) ./vt.sh market 'conf t' 'router bgp 65010' 'neighbor 10.0.1.1 password Spring2027';;
esac; echo "$1 쪽에 비밀번호를 설정했다"; sleep 15
