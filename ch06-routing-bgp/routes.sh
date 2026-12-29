#!/bin/bash
# 고른 라우터의 BGP 테이블에서 경로만 보여 준다. usage: ./routes.sh isp
./vt.sh ${1:-isp} 'show ip bgp' | sed -n '/Network/,/^$/p' | grep .
