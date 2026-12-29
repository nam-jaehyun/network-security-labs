$ORIGIN market.example.com.
$TTL 60
@       IN SOA ns admin 1 3600 600 86400 60
        IN NS  ns
        IN MX  10 mail
ns      IN A   172.16.10.53
www     IN A   203.0.113.66
mail    IN A   172.16.10.25
