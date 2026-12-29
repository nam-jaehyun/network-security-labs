#!/bin/bash
# isp에서 other에 적용한 Prefix 필터를 제거한다. usage: ./unfilter.sh
./vt.sh isp 'conf t' 'router bgp 65001' 'address-family ipv4 unicast' 'no neighbor 10.0.3.2 prefix-list OTHER-IN in'; echo "필터를 제거했다"; sleep 3
