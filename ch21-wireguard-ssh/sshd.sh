#!/bin/bash
# 점프 호스트(gw)와 내부 서버(db)에 실습용 SSH 서버를 켠다. VM의 SSH 설정과 계정은 건드리지 않는다.
# usage: sudo ./sshd.sh start | rekey | ca
#   start 공개 키로 로그인 / rekey db의 호스트 키를 새로 만든다(서버가 바뀐 것처럼) / ca 인증서로만 로그인
P=/opt/ns21; chmod 755 $P; mkdir -p /run/sshd; key() { [ -f $1 ] || ssh-keygen -q -t ed25519 -N '' -f $1 -C $2; }
run() { for n in gw db; do [ -f $P/sshd_$n.pid ] && kill $(cat $P/sshd_$n.pid) 2>/dev/null; key $P/host_$n $n; done; sleep 0.3
for n in gw db; do cat > $P/sshd_$n.conf <<C
Port 22
PidFile $P/sshd_$n.pid
HostKey $P/host_$n
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
UsePAM yes
AllowUsers student
X11Forwarding no
AllowAgentForwarding no
PrintMotd no
PrintLastLog no
LogLevel VERBOSE
$1
C
[ -n "$2" ] && echo "HostCertificate $P/host_$n-cert.pub" >> $P/sshd_$n.conf; done
cat >> $P/sshd_gw.conf <<C
AllowTcpForwarding local
PermitOpen 172.16.12.10:22
PermitTTY no
ForceCommand echo "점프 호스트에서는 명령을 실행할 수 없다"
C
for n in gw db; do ip netns exec $n /usr/sbin/sshd -f $P/sshd_$n.conf -E $P/sshd_$n.log; done; }
case $1 in
start) key $P/id laptop; cp $P/id.pub $P/authorized; chmod 644 $P/authorized; run "AuthorizedKeysFile $P/authorized"; echo "SSH를 켰다: 공개 키로 로그인";;
rekey) rm -f $P/host_db $P/host_db.pub; run "AuthorizedKeysFile $P/authorized"; echo "db의 호스트 키가 바뀌었다";;
ca) key $P/user_ca user-ca; key $P/host_ca host-ca; for x in gw:203.0.113.10 db:172.16.12.10; do ssh-keygen -q -s $P/host_ca -I ${x%%:*} -h -n ${x#*:} -V +7d $P/host_${x%%:*}.pub; done
echo db-admin > $P/principals; run "TrustedUserCAKeys $P/user_ca.pub
AuthorizedPrincipalsFile $P/principals
AuthorizedKeysFile none" cert; echo "@cert-authority * $(cat $P/host_ca.pub)" > $P/known; echo "SSH를 켰다: 인증서로만 로그인";;
esac
