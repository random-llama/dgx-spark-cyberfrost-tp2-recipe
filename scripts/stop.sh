#!/usr/bin/env bash
set -euo pipefail

SPARK2_SSH="${SPARK2_SSH:?Set SPARK2_SSH}"
docker rm -f cyberfrost-tp2-r0 >/dev/null 2>&1 || true
ssh -o BatchMode=yes "$SPARK2_SSH" "docker rm -f cyberfrost-tp2-r1 >/dev/null 2>&1 || true"
echo "Stopped Cyber-Frost-35B TP=2 on both Sparks."
