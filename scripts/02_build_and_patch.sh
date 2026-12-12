#!/usr/bin/env bash
set -euo pipefail

# Reference lab build script: clones MiaAI-Lab/Qwen4-35B-FP8-DGX-Spark, applies
# patches 0001..0007, and builds the RoCE-enabled cyberfrost-tp2:r7 image on spark-1.

WORKDIR="${WORKDIR:-$HOME/cyberfrost-tp2-lab}"
IMAGE="${IMAGE:-cyberfrost-tp2:r7}"
RECIPE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

mkdir -p "$WORKDIR"
cd "$WORKDIR"

if [ ! -d Qwen4-35B-FP8-DGX-Spark ]; then
  git clone https://github.com/MiaAI-Lab/Qwen4-35B-FP8-DGX-Spark.git
fi

echo "=== Applying patches 0001..0007 onto TensorFold source ==="
if [ ! -d TensorFold-work ]; then
  echo "Extract TensorFold source tree from upstream build context into $WORKDIR/TensorFold-work first,"
  echo "then re-run this script to apply $RECIPE_DIR/patches/0001..0007 and build $IMAGE."
  exit 1
fi

git -C TensorFold-work am --3way "$RECIPE_DIR"/patches/000*.patch || {
  echo "Patch application halted; resolve manually or check if already applied." >&2
  exit 1
}

echo "=== Building Docker image $IMAGE (with rdma-core/libmlx5 for ConnectX-7 RoCE) ==="
docker build -t "$IMAGE" -f Dockerfile.cyberfrost-tp2 "$WORKDIR"
echo "Build complete. Sync $IMAGE to spark-2 via: docker save $IMAGE | ssh \$SPARK2_SSH docker load"
