# Third-Party Licenses & Weight Separation

This repository contains **only original Apache-2.0 reference deployment scripts, profiles, patches, and sanitized configuration examples**. No model weights, checkpoints, or drafter binaries are included or redistributed.

| Component | Source | License | Notes |
|---|---|---|---|
| Deployment scripts, profiles, patches `0001..0006` | Random Llama Software, LLC | Apache-2.0 | Original work |
| `Blackfrost-AI/Cyber-Frost-35B-NVFP4` | Hugging Face (user-fetched) | Upstream model card license | Required for both profiles |
| `Blackfrost-AI/Cyber-Frost-35B-FP8` | Hugging Face (user-fetched) | Upstream model card license | Optional (only for `Quality-Max` `HotBP` plane) |
| `Blackfrost-AI/Cyber-Frost-35B-DFlash2` | Hugging Face (user-fetched) | Upstream model card license | Optional (`DFLASH=1` mode) |
| TensorFold (`flashnext`) + `Qwen4-35B-FP8-DGX-Spark` | MiaAI-Lab / ashhart | Upstream repo license | Built locally from source |
