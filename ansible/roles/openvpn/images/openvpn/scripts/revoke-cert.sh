#!/bin/bash
set -euo pipefail

CLIENT="${1:-}"

if [[ ! "$CLIENT" =~ ^[a-zA-Z0-9_-]+$ ]]; then
    echo "Usage: revoke-client.sh CLIENT_NAME"
    exit 1
fi

echo "[*] Revoking $CLIENT..."

"$EASYRSA" --batch revoke "$CLIENT"
"$EASYRSA" gen-crl

install -m 644 -o root -g "${VPN_GROUP}" "$EASYRSA_PKI/crl.pem" "$CERTS_DIR/crl.pem"

echo "[+] Certificate revoked"