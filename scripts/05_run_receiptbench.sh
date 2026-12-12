#!/usr/bin/env bash
set -euo pipefail

# Official ReceiptBench 0.2.14 certification run for Cyber-Frost-35B TP=2 Speed-Max Overdrive (r7) on 2x DGX Spark.
# Ensure spark-1:8000 is warm, idle, and all competing local ports are closed before running.

uvx --from "receiptbench[hub]==0.2.14" receiptbench run \
  --base-url "http://127.0.0.1:8000/v1" \
  --model-repo "Blackfrost-AI/Cyber-Frost-35B-NVFP4" \
  --revision "76320649fcbedf1171f1e39b0e21367f014c260e" \
  --served-model "Cyber-Frost-35B-TP2" \
  --tokenizer-repo "Qwen/Qwen3.5-35B-A3B" \
  --engine "tensorfold" \
  --engine-version "flashnext-cyberfrost-r7" \
  --quant "NVFP4-FP8Spine-RoCE" \
  --hardware-class "spark-2x" \
  --nodes 2 \
  --parallelism "TP=2" \
  --interconnect "200GbE ConnectX-7 RoCE (Dual-HCA tp_roce)" \
  --context-window 1048576 \
  --spec-decoding "mtp" \
  --cooling "Stock active air cooling (3.0 GHz Cortex-X925 cap)" \
  --cable "Dual 100GbE ConnectX-7 RoCE DAC" \
  --recipe-url "https://github.com/random-llama/dgx-spark-cyberfrost-tp2-recipe" \
  --submit
