#!/bin/bash
set -euo pipefail

CLIENT="${1:-}"

if [[ ! "$CLIENT" =~ ^[a-zA-Z0-9_-]+$ ]]; then
    echo "Usage: create-client.sh CLIENT_NAME"
    exit 1
fi

OUTPUT="{CLIENT_DIR}/${CLIENT}.ovpn"

if [ -f "$OUTPUT" ]; then
    echo "Client already exists: $CLIENT"
    exit 1
fi

echo "[*] Generating certificate for ${CLIENT}..."

"$EASYRSA" build-client-full "$CLIENT" nopass
cp "$EASYRSA_PKI/issued/$CLIENT.crt" "${CLIENT_DIR}/${CLIENT}.crt"

echo "[+] Done"