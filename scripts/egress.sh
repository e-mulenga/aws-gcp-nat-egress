#!/usr/bin/env bash
# Switch the NATs on or off for one environment (the count switches), then apply.
# Usage: scripts/egress.sh <dev|test|prod> <on|off> [aws|gcp|both]
# "off" removes the default routes first, then the gateway and its address, so you stop paying (docs/WHEN-TO-DEPLOY.md).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ENV="${1:?env: dev|test|prod}"
MODE="${2:?on|off}"
WHICH="${3:-both}"

case "$MODE" in on) V=true ;; off) V=false ;; *) echo "mode must be on or off" >&2; exit 2 ;; esac
ARGS=()
case "$WHICH" in
  aws)  ARGS+=(-var "deploy_aws_nat=$V") ;;
  gcp)  ARGS+=(-var "deploy_gcp_nat=$V") ;;
  both) ARGS+=(-var "deploy_aws_nat=$V" -var "deploy_gcp_nat=$V") ;;
  *) echo "which must be aws, gcp or both" >&2; exit 2 ;;
esac

"$ROOT/scripts/tf.sh" "$ENV" init
exec "$ROOT/scripts/tf.sh" "$ENV" apply "${ARGS[@]}"
