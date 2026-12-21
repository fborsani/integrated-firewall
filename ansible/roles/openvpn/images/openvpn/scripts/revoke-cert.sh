#!/bin/bash
set -euo pipefail

CLIENT="${1:-}"

if [[ ! "$CLIENT" =~ ^[a-zA-Z0-9_-]+$ ]]; then
    echo "Usage: revoke-client.sh CLIENT_NAME"
    exit 1
fi

echo "Revoking client: $CLIENT"

"$EASYRSA" --batch revoke "$CLIENT"
"$EASYRSA" gen-crl

mv "$EASYRSA_PKI/crl.pem" "$CERTS_DIR/crl.pem"

echo "Certificate revoked."
echo "Restart OpenVPN to apply the updated CRL."