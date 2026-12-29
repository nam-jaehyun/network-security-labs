#!/bin/bash
# 통신을 캡처해 두었다가, 나중에 서버의 개인 키를 얻었다고 가정하고 복호화해 본다. 키는 이 실습에서 만든 것이다. usage: sudo ./later.sh <암호 스위트>
cd "$(dirname "$0")"; f=/run/ns18/l.pcap; rm -f $f; ip netns exec client tcpdump --immediate-mode -U -i eth0 -w - 'tcp port 8443' >$f 2>/dev/null & sleep 1
ip netns exec client curl -s --cacert /run/ns18/ca.crt --tls-max 1.2 --ciphers "$1" https://www.market.example.com:8443/; sleep 0.5; kill %1; wait 2>/dev/null
echo "캡처한 패킷 $(tshark -r $f 2>/dev/null | wc -l)개. 서버의 개인 키로 복호화한다"
r=$(HOME=/run/ns18 tshark -r $f -d tcp.port==8443,tls -o "uat:rsa_keys:\"/run/ns18/web.key\",\"\"" -Y http.response -T fields -e http.file_data 2>/dev/null | xxd -r -p); echo "복호화한 내용: ${r:-없음}"
