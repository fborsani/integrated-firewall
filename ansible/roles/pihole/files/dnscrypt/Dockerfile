FROM alpine:3.24

LABEL maintainer="integrated-firewall"
LABEL description="DNSCrypt Proxy resolver"

RUN apk add --no-cache \
    dnscrypt-proxy \
    bind-tools \
    && apk cache clean

RUN mkdir -p /etc/dnscrypt-proxy

EXPOSE 5053/udp
EXPOSE 5053/tcp

ENTRYPOINT ["/bin/sh", "-c"]

CMD ["\
echo '[*] Validating DNSCrypt configuration...' && \
if dnscrypt-proxy -config /etc/dnscrypt-proxy/dnscrypt-proxy.toml -check; then \
    echo '[+] Configuration validation successful.'; \
else \
    echo '[-] ERROR: Configuration validation failed!'; \
    exit 1; \
fi && \
echo '[*] Starting DNSCrypt proxy...' && \
exec dnscrypt-proxy -config /etc/dnscrypt-proxy/dnscrypt-proxy.toml"]