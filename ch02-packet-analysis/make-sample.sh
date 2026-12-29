#!/bin/bash
# samples/office.pcap을 새로 만든다(약 60초). 사무실 쪽에서 본 평소 통신에 이상한 통신 세 가지를 섞는다.
# usage: ./make-sample.sh
x() { docker compose exec -T "$@"; }
nic() { x rt sh -c "ip -o -4 addr | grep ' $1/' | cut -d' ' -f2"; }
lan=$(nic 172.16.20.254); dmz=$(nic 172.16.10.254)
x rt rm -f /samples/office.pcap
x rt sh -c "timeout 60 tcpdump -i $lan -U -w /samples/office.pcap 2>/dev/null" &
sleep 2
x outsider sh -c 'timeout 58 nc -lk 9000 >/dev/null' &
sleep 1
x pc curl -s -d 'id=kim&pw=Spring2027' http://www.market.example.com/login >/dev/null       # 평문 로그인
for i in 1 2 3; do x pc curl -sk https://www.market.example.com/ >/dev/null; sleep 1; done      # 평소 접속
( for i in $(seq 8); do x insider sh -c 'echo ping | timeout 1 nc -w1 203.0.113.50 9000'; sleep 4; done ) &    # 일정한 간격의 접속
x insider sh -c 'for p in 21 22 23 25 53 80 110 135 139 443 445 3306 3389 8080; do nc -z -w1 172.16.10.10 $p; done' 2>/dev/null    # 포트 스캔
x rt tc qdisc add dev $dmz root netem loss 15%                                                # 라우터와 웹 서버 사이에서 패킷이 유실되는 구간
x pc sh -c 'head -c 60000 /dev/zero | curl -s -m 20 --data-binary @- http://www.market.example.com/ >/dev/null'
x rt tc qdisc del dev $dmz root
x pc sh -c 'head -c 600000 /dev/urandom | timeout 5 nc -N -w2 203.0.113.50 9000'                  # 외부로 대량 전송
wait
x rt sh -c 'chmod 644 /samples/office.pcap; ls -l /samples/office.pcap'
