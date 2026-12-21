#!/bin/bash
set -euo pipefail

if [ ! -f "$CERTS_DIR/ca.crt" ]; then
    echo "Initializing PKI..."

    "$EASYRSA" init-pki
    "$EASYRSA" --batch build-ca nopass

    "$EASYRSA" --batch gen-req "$SERVER_NAME" nopass
    "$EASYRSA" --batch sign-req server "$SERVER_NAME"
    "$EASYRSA" gen-crl
    
    mv "$EASYRSA_PKI/ca.crt" "$CERTS_DIR/ca.crt"
    mv "$EASYRSA_PKI/issued/server.crt" "$CERTS_DIR/server.crt"
    mv "$EASYRSA_PKI/private/server.key" "$SERVER_KEY"
    mv "$EASYRSA_PKI/crl.pem" "$CERTS_DIR/crl.pem"

    openvpn --genkey secret "$CERTS_DIR/ta.key"

    chmod 644 -R "$CERTS_DIR"

    chown nobody:nobody "$SERVER_KEY"
    chmod 600 "$SERVER_KEY"

    echo "PKI initialization completed."
fi

iptables -t nat -C POSTROUTING -s 10.8.0.0/24 -o eth0 -j MASQUERADE 2>/dev/null || \
iptables -t nat -A POSTROUTING -s 10.8.0.0/24 -o eth0 -j MASQUERADE
openvpn --config "$SERVER_CONF"
