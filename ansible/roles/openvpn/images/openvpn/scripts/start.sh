#!/bin/bash
set -euo pipefail

: "${EASYRSA:?Missing EASYRSA}"
: "${EASYRSA_PKI:?Missing EASYRSA_PKI}"
: "${SERVER_CONF:?Missing SERVER_CONF}"
: "${SERVER_NAME:?Missing SERVER_NAME}"
: "${SERVER_KEY_DIR:?Missing SERVER_KEY_DIR}"
: "${CERTS_DIR:?Missing CERTS_DIR}"
: "${CLIENT_DIR:?Missing CLIENT_DIR}"
: "${VPN_USER_UID:?Missing VPN_USER_UID}"
: "${SUBNET:?Missing SUBNET}"

cd "$(dirname "$EASYRSA")"

echo "[+] Script started"

echo "[*] Verifying permissions..."
mkdir -p "$EASYRSA_PKI" "$CLIENT_DIR" "$CERTS_DIR" "$SERVER_KEY_DIR"
chown root:root "$EASYRSA_PKI"
chmod 700 "$EASYRSA_PKI"
chown "root:${VPN_USER_UID}" "$CERTS_DIR" 
chmod 750 "$CERTS_DIR"  
chown "${VPN_USER_UID}:${VPN_USER_UID}" -R "$SERVER_KEY_DIR"
find "$SERVER_KEY_DIR" -type f -exec chmod 600 {} \;

echo "[*] Verifying certificates..."
if [ ! -f "$CERTS_DIR/ca.crt" ]; then
    echo "[*] Initializing PKI..."

    TEMP_PKI="$(mktemp -d)"
    ORIGINAL_PKI="$EASYRSA_PKI"
    export EASYRSA_PKI="$TEMP_PKI/pki"
    echo "[+] Created temp folder $EASYRSA_PKI"

    "$EASYRSA" init-pki
    "$EASYRSA" --batch build-ca nopass
    "$EASYRSA" --batch gen-req "$SERVER_NAME" nopass
    "$EASYRSA" --batch sign-req server "$SERVER_NAME"
    "$EASYRSA" gen-dh
    "$EASYRSA" gen-crl
    
    install -m 644 -o root -g "${VPN_USER_UID}" "$EASYRSA_PKI/ca.crt" "$CERTS_DIR/ca.crt"
    install -m 644 -o root -g "${VPN_USER_UID}" "$EASYRSA_PKI/issued/${SERVER_NAME}.crt" "$CERTS_DIR/${SERVER_NAME}.crt"
    install -m 644 -o root -g "${VPN_USER_UID}" "$EASYRSA_PKI/crl.pem" "$CERTS_DIR/crl.pem"
    install -m 644 -o root -g "${VPN_USER_UID}" "$EASYRSA_PKI/dh.pem" "$CERTS_DIR/dh.pem"
    install -m 600 -o "${VPN_USER_UID}" -g "${VPN_USER_UID}" "$EASYRSA_PKI/private/${SERVER_NAME}.key" "$SERVER_KEY_DIR/${SERVER_NAME}.key"

    export EASYRSA_PKI="$ORIGINAL_PKI"
    rm -rf "$EASYRSA_PKI/*"
    cp -a "$TEMP_PKI/pki/." "$EASYRSA_PKI"
    echo "[+] Certificates moved to permanent folder $EASYRSA_PKI"
    rm -rf "$TEMP_PKI"

    TLS_KEY="$SERVER_KEY_DIR/ta.key"

    openvpn --genkey secret "$TLS_KEY"
    chmod 600 "$TLS_KEY"
    chown "${VPN_USER_UID}:${VPN_USER_UID}" "$TLS_KEY"

    echo "[+] PKI configured"
else
    echo "[+] Valid CA found, certificate generation skipped"
fi

echo "[*] Configuring network forwarding..."
iptables -t nat -C POSTROUTING -s "$SUBNET" -o eth0 -j MASQUERADE 2>/dev/null || \
    iptables -t nat -A POSTROUTING -s "$SUBNET" -o eth0 -j MASQUERADE

echo "[*] Starting server..."
exec openvpn --config "$SERVER_CONF"
