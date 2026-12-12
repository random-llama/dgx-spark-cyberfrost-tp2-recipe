#!/usr/bin/env bash
set -euo pipefail

# Reference lab TP=2 deployment script for Cyber-Frost-35B on port :8000.
# Usage:
#   SPARK2_SSH=user@spark-2 ROCE_IFACE=enp1s0f1np1 ROCE_RANK0_IP=<IP1> ROCE_RANK1_IP=<IP2> \
#   ./scripts/03_deploy_port8000.sh profiles/cyberfrost-tp2-speed-max.env

PROFILE="${1:-profiles/cyberfrost-tp2-speed-max.env}"
RECIPE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1090
source "${RECIPE_DIR}/${PROFILE}"

SPARK2_SSH="${SPARK2_SSH:?Set SPARK2_SSH}"
ROCE_IFACE="${ROCE_IFACE:-enp1s0f1np1}"
ROCE_RANK0_IP="${ROCE_RANK0_IP:?Set ROCE_RANK0_IP}"
ROCE_RANK1_IP="${ROCE_RANK1_IP:?Set ROCE_RANK1_IP}"
HF_CACHE="${HF_CACHE:-$HOME/.cache/huggingface}"
TF_CACHE="${TF_CACHE:-$HOME/.cache/tensorfold-cyberfrost-tp2}"
RANK_SECRET_FILE="${RANK_SECRET_FILE:-$TF_CACHE/.rank_secret}"

mkdir -p "$TF_CACHE"
if [ ! -f "$RANK_SECRET_FILE" ]; then
  openssl rand -hex 20 > "$RANK_SECRET_FILE"
  chmod 600 "$RANK_SECRET_FILE"
fi
RANK_SECRET="$(cat "$RANK_SECRET_FILE")"

echo "=== Stopping any prior cyberfrost-tp2 containers on both Sparks ==="
docker rm -f cyberfrost-tp2-r0 >/dev/null 2>&1 || true
ssh -o BatchMode=yes "$SPARK2_SSH" "docker rm -f cyberfrost-tp2-r1 >/dev/null 2>&1 || true"

COMMON_ENV=(
  -e "NCCL_SOCKET_IFNAME=${ROCE_IFACE}"
  -e "NCCL_IB_DISABLE=0"
  -e "TF_BEAST_PLE_PIN=${TF_BEAST_PLE_PIN:-1}"
  -e "TF_BEAST_DFLASH_GRAPH=${TF_BEAST_DFLASH_GRAPH:-1}"
  -e "TF_BEAST_NVFP4_BF16_AR=${TF_BEAST_NVFP4_BF16_AR:-1}"
  -e "TF_BEAST_PREFILL_SHADOW=${TF_BEAST_PREFILL_SHADOW:-1}"
  -e "TF_FLASHNEXT_SHARD_HEAD=${TF_FLASHNEXT_SHARD_HEAD:-1}"
  -e "TF_FLASHNEXT_DENSE_FP8=${TF_FLASHNEXT_DENSE_FP8:-0}"
  -e "TF_FLASHNEXT_HEAD_FP8=${TF_FLASHNEXT_HEAD_FP8:-0}"
  -e "TF_FLASHNEXT_GRAPH_TAIL=${TF_FLASHNEXT_GRAPH_TAIL:-1}"
  -e "TF_FLASHNEXT_CHUNK_SOLO=${TF_FLASHNEXT_CHUNK_SOLO:-16384}"
)

if [ -n "${TF_BEAST_HOTBP_FP8_DIR:-}" ]; then
  COMMON_ENV+=(
    -e "TF_BEAST_HOTBP_FP8_DIR=${TF_BEAST_HOTBP_FP8_DIR}"
    -e "TF_BEAST_HOTBP_MAP=${TF_BEAST_HOTBP_MAP:-/tfcache/hotbp_top64.map}"
    -e "TF_FLASHNEXT_FACT_ROWS=${TF_FLASHNEXT_FACT_ROWS:-0}"
  )
fi

echo "=== Starting Rank 1 on ${SPARK2_SSH} ==="
ssh -o BatchMode=yes "$SPARK2_SSH" docker run -d --name cyberfrost-tp2-r1   --gpus all --network host --ipc host --ulimit memlock=-1   --device /dev/infiniband:/dev/infiniband   -v "${HF_CACHE}:/huggingface:ro" -v "${TF_CACHE}:/tfcache"   "${COMMON_ENV[@]}"   -e "TF_RANK=1" -e "TF_WORLD_SIZE=2"   -e "TF_MASTER_ADDR=${ROCE_RANK0_IP}" -e "TF_RANK_SECRET=${RANK_SECRET}"   "${IMAGE}" --model "${MODEL_ID}" --context "${CONTEXT}" --parallel "${PARALLEL}"   --prompt-cache-gib "${PROMPT_CACHE_GIB}" --rank 1 --world-size 2

echo "=== Starting Rank 0 on local spark-1 (port :${PORT}) ==="
docker run -d --name cyberfrost-tp2-r0   --gpus all --network host --ipc host --ulimit memlock=-1   --device /dev/infiniband:/dev/infiniband   -v "${HF_CACHE}:/huggingface:ro" -v "${TF_CACHE}:/tfcache"   "${COMMON_ENV[@]}"   -e "TF_RANK=0" -e "TF_WORLD_SIZE=2"   -e "TF_MASTER_ADDR=${ROCE_RANK0_IP}" -e "TF_RANK_SECRET=${RANK_SECRET}"   "${IMAGE}" --model "${MODEL_ID}" --served-model-name "${SERVED_NAME}"   --port "${PORT}" --context "${CONTEXT}" --parallel "${PARALLEL}"   --prompt-cache-gib "${PROMPT_CACHE_GIB}" --rank 0 --world-size 2

echo "Waiting for http://127.0.0.1:${PORT}/v1/models ..."
for _ in $(seq 1 120); do
  if curl -sf "http://127.0.0.1:${PORT}/v1/models" >/dev/null 2>&1; then
    echo "LIVE: ${SERVED_NAME} ready on port :${PORT}"
    exit 0
  fi
  sleep 2
done
echo "ERROR: Timed out waiting for port :${PORT}" >&2
exit 1
