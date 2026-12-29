#!/bin/bash
# 하늘마켓 앞의 역방향 프록시(nginx)와 웹 방화벽(ModSecurity, OWASP CRS)을 켠다. usage: sudo ./waf.sh [DetectionOnly|On] [except]
#   except를 붙이면 경로 /search의 검색어(q)만 SQL Injection 규칙에서 제외한다
d=/run/ns13/waf; m=${1:-DetectionOnly}; mkdir -p $d; X=; [ "$2" = except ] && X='SecRule REQUEST_FILENAME "@streq /search" "id:1000,phase:1,pass,nolog,ctl:ruleRemoveTargetByTag=attack-sqli;ARGS:q"'; [ -f $d/pid ] && kill $(cat $d/pid) 2>/dev/null && sleep 0.5
cat > $d/modsec.conf <<C
SecRuleEngine $m
SecRequestBodyAccess On
SecAuditEngine RelevantOnly
SecAuditLogRelevantStatus "^(?:5|4)"
SecAuditLogParts AHZ
SecAuditLogType Serial
SecAuditLog $d/audit.log
Include /etc/modsecurity/crs/crs-setup.conf
$X
Include /usr/share/modsecurity-crs/rules/*.conf
C
cat > $d/nginx.conf <<C
load_module /usr/lib/nginx/modules/ngx_http_modsecurity_module.so;
user root; worker_processes 1; pid $d/pid; error_log $d/error.log notice;
events {}
http { access_log $d/access.log; server { listen 80; server_name www.market.example.com; modsecurity on; modsecurity_rules_file $d/modsec.conf; location / { proxy_set_header X-Forwarded-For \$remote_addr; proxy_pass http://172.16.11.10:8080; } } }
C
ip netns exec waf nginx -c $d/nginx.conf 2>/dev/null && echo "waf: $m${2:+ (/search의 검색어 q는 SQL Injection 규칙 제외)}"
