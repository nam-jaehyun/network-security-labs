#!/bin/bash
# 실습용 인증 기관. 인증서는 /run/ns19 에 만든다.
# usage: sudo ./ca.sh init | server <이름> <기간> | client <이름> <기간> | revoke <이름>      기간 예: 90d, 60s
P=/run/ns19; cd $P || exit 1; u=${3//[0-9]/}; n=${3//[a-z]/}; q="openssl ca -batch -config $P/ca.cnf -notext"
to() { case $u in s) date -u -d "+$n seconds" +%Y%m%d%H%M%SZ;; *) date -u -d "+$n days" +%Y%m%d%H%M%SZ;; esac; }
case $1 in
init) mkdir -p db; : > db/index.txt; : > db/root.txt; echo 1000 > db/serial; echo 01 > db/crlnumber
cat > ca.cnf <<C
[ca]
default_ca = d
[d]
dir = $P
database = $P/db/index.txt
serial = $P/db/serial
crlnumber = $P/db/crlnumber
new_certs_dir = $P/db
certificate = $P/mid.crt
private_key = $P/mid.key
default_md = sha256
default_crl_days = 1
policy = any
copy_extensions = none
unique_subject = no
[any]
commonName = supplied
[root]
basicConstraints = critical,CA:true
keyUsage = critical,keyCertSign,cRLSign
[mid]
basicConstraints = critical,CA:true,pathlen:0
keyUsage = critical,keyCertSign,cRLSign
C
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -keyout root.key -out root.crt -days 3650 -subj "/CN=Market Practice Root" -config ca.cnf -extensions root 2>/dev/null || openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -keyout root.key -out root.crt -days 3650 -subj "/CN=Market Practice Root" 2>/dev/null
openssl req -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -keyout mid.key -out mid.csr -subj "/CN=Market Practice Issuing CA" 2>/dev/null; openssl x509 -req -in mid.csr -CA root.crt -CAkey root.key -days 365 -out mid.crt -extfile ca.cnf -extensions mid 2>/dev/null
$q -gencrl -out crl.pem 2>/dev/null; cat mid.crt root.crt > chain.pem; chmod 644 *.crt *.pem; echo "루트와 중간 인증 기관을 만들었다";;
server|client) [ $1 = server ] && x=serverAuth || x=clientAuth; b=${2%%.*}
openssl req -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -keyout $b.key -out $b.csr -subj "/CN=$2" 2>/dev/null
$q -in $b.csr -out $b.crt -enddate $(to) -extfile <(printf "basicConstraints=critical,CA:false\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=$x\nsubjectAltName=DNS:$2\n") 2>/dev/null; cat $b.crt mid.crt > $b.full.pem; chmod 600 $b.key; echo "$2 ($1) 유효: $(date -d "$(openssl x509 -in $b.crt -noout -enddate | cut -d= -f2)" '+%m-%d %H:%M:%S')까지";;
revoke) $q -revoke ${2%%.*}.crt 2>/dev/null; $q -gencrl -out crl.pem 2>/dev/null; openssl crl -in $P/crl.pem -noout -text | grep -c 'Serial Number' | sed 's/^/폐기 목록에 있는 인증서: /';;
esac
