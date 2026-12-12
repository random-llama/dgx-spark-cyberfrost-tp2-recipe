# Credits & Attribution

This work builds directly on the open local-AI ecosystem:

- **Blackfrost-AI (`Cyber-Frost-35B`):** Creators of the Cyber-Frost-35B (310-LoRA Cyber-Heal) BF16, FP8, NVFP4 (`W4A4 gs=16`), and on-policy DFlash2 checkpoints, plus `hyperflare-recipes` telemetry.
- **Qwen / Alibaba:** Base `Qwen4-35B-A3B` hybrid Gated DeltaNet (`30` GDN) + QSA (`10` Attention) MoE architecture (`E=256`, `K=8`).
- **MiaAI-Lab (`Qwen4-35B-FP8-DGX-Spark`):** Upstream Docker & TensorFold `flashnext` build foundation for DGX Spark.
- **TensorFold (`ashhart/TensorFold`):** Native Zig + CUDA `sm_121a` inference engine (`flashnext`, native NVFP4/FP8G kernels, MTP & DFlash2 speculative decoding).
- **drowzeys (`keys-TF-Qwen4-35B-NVFP4-DFlash2-DGX-Spark`):** Apache-2.0 reference patches for TensorFold NVFP4 + DFlash2 on GB10.
- **Turboderp (`ExLlamaV3`) & `local-inference-lab/b12x`:** Prior art on Blackwell GB10 MoE quantization and low-latency collectives.
- **Random Llama Software, LLC:** `spark-1000gbs-moe` primitives (`R1`–`R6`), `18x` BF16 RoCE AllReduce patch, `HotBP` router-energy dual-plane, `W8A8` Prefill Shadow, templated `moe_coupled_routing.cuh` (`<384,6>`, `<288,8>`, `<256,8>`), `headk4_shadow.cuh`, empirical ratchet receipts, and `router-cyber-max` Best-of-2 consensus.
