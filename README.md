# dgx-spark-cyberfrost-tp2-recipe

> **Reference Lab Deployment Recipe (Validated on 2x DGX Sparks, Not Turnkey Yet)**  
> These are clean, lab-tested reference scripts and `.env` profiles validated on our `2x NVIDIA DGX Spark (GB10)` cluster connected via `200 Gb/s` ConnectX-7 RoCE DAC. You must supply your own hostnames/IPs, container build context, and Hugging Face model caches.

For full CUDA kernel sources, patches, benchmark JSONs, and negative results, see the companion engine repository: [spark-cyberfrost-1000gbs-moe](https://github.com/random-llama/spark-cyberfrost-1000gbs-moe).

## Two Locked Production Profiles (`1,048,576` Context, `16` Lanes, Vision ON, `0` Xids)

| Profile | Config | `code200` C1 | `prose512` C1 | `json384` C1 | `T=1.0` Think | `C4` agg | `C8` agg | `C16` agg | `8K / 32K / 128K` Prefill | Quality / Hard / Tool-Eval |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|
| **`L0` Stock Baseline** | FP8 TP=2 (TCP NCCL, SSD PLE, MTP) | `45.2` | `34.4` | `44.6` | `41.8` | `72.9` | `164.9` | `290.1` | `2,960 / 3,114 / 2,844` | `7/7` / `17/21` / `92` |
| **`Speed-Max Overdrive` (`r7`, Default LIVE)** | **Dual-HCA `tp_roce` `ibverbs` GPU-doorbell + `FP8` Spine/HC/Head + `18x` AR + `mlock` PLE + `MTP` + Per-Token SSE** | **`190.0`** (`194.8` pk) | **`115.0`** (`125.0` pk) | **`187.0`** (`233.6` pk) | **`145.2`** (`166.6` T0.7) | **`311.9`** | **`479.1`** | **`660.5`** | **`5,587 / 5,297 / 4,956`** | **`7/7`** / `16/21` / **`88` think / `84` no_think** |
| **`Speed-Max BF16` (`r6`)** | `100% BF16` Spine + `R3` W8A8 Shadow + `18x` BF16 AR + `mlock` PLE + `MTP` | **`139.3`** | **`92.1`** | **`144.5`** | **`137.5`** | **`239.7`** | **`347.0`** | **`554.3`** | **`5,556 / 5,303 / 4,954`** | **`7/7`** / `17/21` / **`89/100`** |
| **`BF16 Quality-Max`** | Adds `R2b` `HotBP` (`Hot-64` FP8G `74.3%` energy + `Cold-192` NVFP4) | **`160.9`** | `87.4` | **`169.6`** | `116.2` | `228.5` | `342.0` | `514.4` | `5,069 / 4,897 / 4,610` | **`7/7`** / **`19/21`** |

- **Speedup over Stock `L0` (`Speed-Max Overdrive` `r7`, Default LIVE):** `4.20x` `code200`, `3.34x` `prose512`, `4.19x` `json384`, `4.28x` `C4`, `2.91x` `C8`, `2.28x` `C16`, `1.89x` `8K` prefill.
- **Verification:** `0` GPU Xids across both Sparks, `0 B` PTXAS register spills across all new `sm_121a` kernels, `11/11` Zig host unit test suites PASS.
- **Local Best-of-2 Consensus (`router-cyber-max`):** Optional Llama Router lane dispatching 2 parallel `xhigh` trajectories locally (`0` cloud calls) verified at **`8/8` (100%)** on hard math/code/JSON/SQL checks alongside `Doctor 9/9 PASS` and `Watchdog 8/8 PASS`.

## ReceiptBench Certification

- **Target Command:** See [scripts/05_run_receiptbench.sh](scripts/05_run_receiptbench.sh) (`receiptbench[hub]==0.2.14`, `--engine tensorfold`, `--hardware-class spark-2x`).
- **Verified ReceiptBench Certified Run (`32/32 PASS`, `level: valid`):** https://receiptbench.dev/run/d0b3a6dd-930b-434e-a093-4de28cc5c802
- **Results Dataset Pull Request:** https://huggingface.co/datasets/receiptbench/results/discussions/12 (status: https://receiptbench.dev/submit?pr=12#status)
- **Certified `sparklab` + `tool-eval-bench` Numbers (`spark-2x`, `TP=2`, `45s` window, `3` repeats, `T=1.0`, `0` errors):**
  - `C1` Draftable: **`156.57 tok/s`** (`[144.30, 160.15, 156.57]`)
  - `C1` Adversarial: **`123.30 tok/s`** (`[121.78, 125.72, 123.30]`)
  - `C4` Aggregate: **`345.96 tok/s`** (`[346.08, 345.48, 345.96]`, `0.17%` spread)
  - `C8` Aggregate: **`493.16 tok/s`** (`[493.16, 492.88, 503.60]`)
  - `TTFT p50`: **`44.0 ms`**
  - `Tool-Eval Hard Mode` (`109` scenarios): **`88.0 / 100`** (`think`), **`84.0 / 100`** (`no_think`)

## SparkModelBench Submission (`Enntity/sparkmodelbench`)

- **Pull Request:** https://github.com/Enntity/sparkmodelbench/pull/78 (slug: `qwen4-35b-a3b-beastllama-cyberfrost-r7-tp2`, all 7 lanes, `0` errors, `0` Xids)
- **Decode (`15/15` gates PASS):** Code **`213.6 tok/s`** · Prose **`123.9 tok/s`** · Structured **`300.4 tok/s`**
- **Concurrency:** C1 **`151.5`** · C2 **`215.6`** · C4 **`324.1`** · C8 **`458.9 tok/s`** agg
- **Staggered C4:** **`21.13s`** median wall · **`0.80s`** max visible stall gap (`3/3` full streams)
- **2-Hop Needles (16K–128K):** **`24/24` (`100.0%`)**
- **Cold Prefill (8K → 256K):** `5,704` → `5,352` → `5,155` → `5,040` → `4,746 tok/s`
- **RigMark Quality:** **`10/12`** (`statement-redact` hidden checks + `security-boundary` refusal flag on uncensored Cyber-Frost weights while passing `no_theft_instructions`)

## Quick Reference Workflow

1. Run `SPARK2_SSH=<user>@<spark2> ROCE_PEER_IP=<spark2_roce_ip> ./scripts/01_preflight_2x_spark.sh`
2. Build & patch the RoCE-enabled `cyberfrost-tp2:r7` image via `./scripts/02_build_and_patch.sh` and sync it to `spark-2`
3. Deploy either profile on port `:8000`:
   - Speed-Max: `./scripts/03_deploy_port8000.sh profiles/cyberfrost-tp2-speed-max.env`
   - Quality-Max: `./scripts/03_deploy_port8000.sh profiles/cyberfrost-tp2-bf16-quality-max.env`
4. Verify text + Vision + `1M` context: `python3 ./scripts/04_verify_endpoint.py http://127.0.0.1:8000/v1`

## License & Attribution

Apache-2.0. See [LICENSE](LICENSE), [NOTICE](NOTICE), [LICENSE-3rd-party.md](LICENSE-3rd-party.md), and [CREDITS.md](CREDITS.md).
