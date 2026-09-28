#!/usr/bin/env bash
set -Eeuo pipefail

CERT="$HOME/.config/bootcamp-gitlab/certs/gitlab.crt"
FAILED=0

command -v curl >/dev/null || {
  echo "curl is not installed."
  exit 1
}

check_http() {
  local name="$1"
  local url="$2"
  shift 2
  local code

  if code=$(curl --silent --show-error \
    --connect-timeout 5 --max-time 20 \
    --output /dev/null --write-out '%{http_code}' \
    "$@" "$url"); then

    if [[ "$code" == "200" ]]; then
      echo "[OK] $name: HTTP $code"
    else
      echo "[FAIL] $name: HTTP $code"
      FAILED=1
    fi
  else
    echo "[FAIL] $name: connection or TLS error"
    FAILED=1
  fi
}

echo "Connect the VPN before running this check."

if [[ -s "$CERT" ]]; then
  check_http "GitLab login" \
    "https://10.0.1.10/users/sign_in" \
    --cacert "$CERT"
else
  echo "[FAIL] GitLab certificate missing: $CERT"
  FAILED=1
fi

check_http "Grafana health" \
  "http://10.0.3.10:3000/api/health"

if BODY=$(curl --fail --silent --show-error \
  --connect-timeout 5 --max-time 20 \
  "http://10.0.2.10:8081/health.txt"); then

  if [[ "$BODY" == "ok" ]]; then
    echo "[OK] Staging: health.txt = ok"
  else
    echo "[FAIL] Staging: unexpected health response"
    FAILED=1
  fi
else
  echo "[FAIL] Staging: connection or HTTP error"
  FAILED=1
fi

if [[ "$FAILED" -eq 0 ]]; then
  echo "All service checks passed."
else
  echo "Some checks failed. Check VPN, VMs and containers."
fi

exit "$FAILED"
