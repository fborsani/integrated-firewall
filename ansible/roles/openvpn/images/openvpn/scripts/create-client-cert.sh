#!/bin/bash
set -euo pipefail

: "${EASYRSA:?Missing EASYRSA}"
: "${EASYRSA_PKI:?Missing EASYRSA_PKI}"
: "${CLIENT_DIR:?Missing CLIENT_DIR}"
: "${ENDPOINT:?Missing ENDPOINT}"
: "${PORT:?Missing PORT}"
: "${PROTO:?Missing PROTO}"
: "${SERVER_NAME:?Missing SERVER_NAME}"
: "${SERVER_KEY_DIR:?Missing SERVER_KEY_DIR}"

CLIENT="${1:-}"

if [[ ! "$CLIENT" =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]*$ ]]; then
    echo "Usage: create-client.sh CLIENT_NAME"
    exit 1
fi

OUTPUT_FILE="${CLIENT_DIR}/${CLIENT}.ovpn"

if [ -e "$OUTPUT_FILE" ] || [ -f "$EASYRSA_PKI/issued/${CLIENT}.crt" ]; then
    echo "[!] Client already exists: $CLIENT"
    exit 1
fi

echo "[*] Generating certificate for ${CLIENT}..."

cd "$(dirname "$EASYRSA")"
"$EASYRSA" --batch build-client-full "$CLIENT" nopass

echo "[*] Generating OpenVPN profile..."

TEMP_FILE="$(mktemp "${CLIENT_DIR}/.${CLIENT}.XXXXXXXXXX")"
trap 'rm -f "$TEMP_FILE"' EXIT

cat > "$TEMP_FILE" <<EOF
client
dev tun
proto ${PROTO}
remote ${ENDPOINT} ${PORT}

resolv-retry infinite
nobind
persist-key
persist-tun

remote-cert-tls server
verify-x509-name ${SERVER_NAME} name

auth-nocache
verb 3

<ca>
$(cat "$EASYRSA_PKI/ca.crt")
</ca>

<cert>
$(cat "$EASYRSA_PKI/issued/${CLIENT}.crt")
</cert>

<key>
$(cat "$EASYRSA_PKI/private/${CLIENT}.key")
</key>

<tls-crypt>
$(cat "$SERVER_KEY_DIR/ta.key")
</tls-crypt>
EOF

chmod 600 "$TEMP_FILE"
mv "$TEMP_FILE" "$OUTPUT_FILE"

echo "[+] Client profile generated successfully"
echo "[+] Profile: ${OUTPUT_FILE}"