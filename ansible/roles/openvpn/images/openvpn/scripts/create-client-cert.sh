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

echo "Generating certificate for ${CLIENT}..."

"$EASYRSA" --batch gen-req "$CLIENT" nopass
"$EASYRSA" --batch sign-req client "$CLIENT"


{
    cat <<EOF
client
dev tun
proto ${PROTO}
remote ${ENDPOINT} ${PORT}

resolv-retry infinite
nobind
persist-key
persist-tun

remote-cert-tls server
verify-x509-name server name

data-ciphers AES-256-GCM:AES-128-GCM:CHACHA20-POLY1305
verb 3

<ca>
EOF

    cat /data/pki/ca.crt

    echo "</ca>"
    echo "<cert>"
    cat "/data/pki/issued/${CLIENT}.crt"
    echo "</cert>"
    echo "<key>"
    cat "/data/pki/private/${CLIENT}.key"
    echo "</key>"
    echo "<tls-crypt>"

    cat "$CERTS_DIR/pfs.key"

    echo "</tls-crypt>"
} > "$OUTPUT"

chmod 600 "$OUTPUT"

echo "Client configuration created:"
echo "$OUTPUT"