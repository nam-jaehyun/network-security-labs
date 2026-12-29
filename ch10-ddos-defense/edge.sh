#!/bin/bash
# 앞단 프록시(nginx)를 켠다. usage: sudo ./edge.sh plain | limit | cache
#   plain 그대로 전달 / limit 검색을 출발지당 초당 2번으로 제한 / cache limit에 더해 첫 페이지를 10초 동안 캐시
cd "$(dirname "$0")"; m=$1; d=/run/ns10; mkdir -p $d/cache; [ -f $d/pid ] && kill $(cat $d/pid) 2>/dev/null && sleep 0.5
L=; C=; [ $m != plain ] && L='limit_req zone=search burst=5 nodelay;'; [ $m = cache ] && C='proxy_cache main; proxy_cache_valid 200 10s; proxy_cache_lock on; add_header X-Cache $upstream_cache_status;'
cat > $d/nginx.conf <<C
user root; worker_processes 1; pid $d/pid; error_log $d/error.log warn;
events { worker_connections 1024; }
http {
  access_log $d/access.log; client_header_timeout 5s;
  limit_req_zone \$binary_remote_addr zone=search:1m rate=2r/s; limit_req_status 429;
  proxy_cache_path $d/cache keys_zone=main:1m;
  upstream web { server 172.16.10.10; }
  server {
    listen 80;
    location /search { $L proxy_pass http://web; }
    location /       { $C proxy_pass http://web; }
  }
}
C
ip netns exec edge nginx -c $d/nginx.conf && echo "edge: $m"
