FROM ubuntu:24.04
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      iproute2 iputils-ping tshark netcat-openbsd traceroute tcpdump curl nginx-light openssl ca-certificates \
    && rm -rf /var/lib/apt/lists/*
COPY web.conf /etc/nginx/conf.d/web.conf
RUN rm -f /etc/nginx/sites-enabled/default \
    && openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 3650 \
       -subj "/CN=www.market.example.com" -addext "subjectAltName=DNS:www.market.example.com" \
       -keyout /etc/nginx/web.key -out /etc/nginx/web.crt 2>/dev/null
CMD ["sleep", "infinity"]
