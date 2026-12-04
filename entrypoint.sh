#!/bin/sh
set -eu
umask 077
: "${VNT_TOKEN:?Set a private VNT_TOKEN in Fly secrets before deployment}"
if [ "${#VNT_TOKEN}" -lt 16 ]; then
  echo "VNT_TOKEN must be at least 16 characters" >&2
  exit 1
fi
if [ -n "${VNT_RSA_PRIVATE_KEY_B64:-}" ]; then
  printf '%s' "$VNT_RSA_PRIVATE_KEY_B64" | base64 -d > /opt/vnts/key/private_key.pem
fi
exec /opt/vnts/vnts --port "${VNT_PORT:-29872}" --gateway "${VNT_GATEWAY:-10.28.0.1}" --netmask "${VNT_NETMASK:-255.255.255.0}" --log-path /opt/vnts/log
