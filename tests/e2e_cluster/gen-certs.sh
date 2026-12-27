#!/usr/bin/env bash
set -euo pipefail

# Generate a self-signed CA + server certificate for the Tier 2 redis-hub container.
CERTS_DIR="${1:-${CERTS_DIR:-}}"
if [ -z "$CERTS_DIR" ]; then
  echo "Usage: $0 <output-certs-dir>" >&2
  exit 1
fi

mkdir -p "$CERTS_DIR"

CA_KEY="$CERTS_DIR/ca.key"
CA_CRT="$CERTS_DIR/ca.crt"
SRV_KEY="$CERTS_DIR/server.key"
SRV_CSR="$CERTS_DIR/server.csr"
SRV_CRT="$CERTS_DIR/server.crt"
SRV_EXT="$CERTS_DIR/server.ext"

openssl genrsa -out "$CA_KEY" 2048 >/dev/null 2>&1
openssl req -x509 -new -nodes -key "$CA_KEY" -sha256 -days 7 \
  -subj "/CN=garden-e2e-ca" -out "$CA_CRT" >/dev/null 2>&1

openssl genrsa -out "$SRV_KEY" 2048 >/dev/null 2>&1
openssl req -new -key "$SRV_KEY" -subj "/CN=redis-hub" -out "$SRV_CSR" >/dev/null 2>&1

cat > "$SRV_EXT" <<'EOF'
authorityKeyIdentifier=keyid,issuer
basicConstraints=CA:FALSE
keyUsage = digitalSignature, keyEncipherment
extendedKeyUsage = serverAuth
subjectAltName = DNS:redis-hub,DNS:localhost,IP:127.0.0.1
EOF

openssl x509 -req -in "$SRV_CSR" -CA "$CA_CRT" -CAkey "$CA_KEY" -CAcreateserial \
  -out "$SRV_CRT" -days 7 -sha256 -extfile "$SRV_EXT" >/dev/null 2>&1

rm -f "$SRV_CSR" "$SRV_EXT" "$CERTS_DIR/ca.srl"
chmod 644 "$CA_CRT" "$SRV_CRT" "$SRV_KEY"
echo "Generated TLS certs in $CERTS_DIR"
