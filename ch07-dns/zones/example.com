$ORIGIN example.com.
$TTL 60
@       IN SOA ns.example.com. admin.example.com. 1 3600 600 86400 60
        IN NS  ns
ns      IN A   172.16.10.51
market  IN NS  ns.market
ns.market IN A 172.16.10.53
