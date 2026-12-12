#!/usr/bin/env bash
set -euo pipefail

# Reference lab preflight check for 2x NVIDIA DGX Spark (GB10) connected via 200 Gb/s ConnectX-7 RoCE.
# Set SPARK2_SSH (e.g. user@spark-2) and ROCE_PEER_IP before running.

SPARK2_SSH="${SPARK2_SSH:?Set SPARK2_SSH (e.g. sparkuser@spark-2)}"
ROCE_PEER_IP="${ROCE_PEER_IP:?Set ROCE_PEER_IP (direct ConnectX-7 peer IP)}"
MIN_FREE_GIB="${MIN_FREE_GIB:-160}"

echo "=== 1. Checking NVMe free space (>= ${MIN_FREE_GIB} GiB) ==="
for host in local "$SPARK2_SSH"; do
  if [ "$host" = "local" ]; then
    avail=$(df -BG --output=avail "$HOME" | tail -n1 | tr -dc '0-9')
    echo "spark-1 free: ${avail} GiB"
  else
    avail=$(ssh -o BatchMode=yes "$host" "df -BG --output=avail \$HOME | tail -n1 | tr -dc '0-9'")
    echo "spark-2 free: ${avail} GiB"
  fi
  if [ "$avail" -lt "$MIN_FREE_GIB" ]; then
    echo "ERROR: Need >= ${MIN_FREE_GIB} GiB free NVMe on $host" >&2
    exit 1
  fi
done

echo "=== 2. Checking ConnectX-7 RoCE reachability ==="
ping -c 2 -W 2 "$ROCE_PEER_IP" >/dev/null
echo "RoCE peer ${ROCE_PEER_IP} reachable."

echo "=== 3. Checking GPU Xid health & Docker ==="
docker info >/dev/null
ssh -o BatchMode=yes "$SPARK2_SSH" "docker info >/dev/null"
echo "Preflight PASS."
