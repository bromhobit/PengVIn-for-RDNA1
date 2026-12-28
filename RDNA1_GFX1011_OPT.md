# PengVIn RDNA 1 (Navi 12 / gfx1011) Optimization & Live RT Toggle Fork

Public fork of [`bit-twins/PengVIn-for-RDNA1`](https://github.com/bit-twins/PengVIn-for-RDNA1) based on **`v0.3.0-rdna1.4`**, adding verified lossless RDNA 1 (`gfx1011` / AMD BC-160 8 GiB HBM2) performance optimizations, selected upstream post-1.4 bugfixes, and live ray-tracing toggle support on `RayNodes::Lowered`.

## What's Included

### 1. Upstream Base (`v0.3.0-rdna1.4` + 7 clean post-1.4 bugfixes)
- Full `v0.3.0-rdna1.4`: warm-cache startup scan skip (`192-cache`), optional `PR95` pool-7 split (`PENGVIN_RDNA1_PR95_SPLIT=1`), hardened optional FSR FG vehicle disocclusion (`vehdis` H1+H2), and Spotify custom-radio coexistence fixes.
- Selected clean post-1.4 upstream fixes:
  - `RENDER_SCALE` sync on live FSR resize for world sampler mip bias
  - `encode_buffer_view` null base address guard
  - `dstorage` `EINTR` retry + executable BLAKE3 mismatch warning
  - `gather_copy_ranges` fix for non-contiguous ended query slots (`vkCmdCopyQueryPoolResults(..., WAIT)`)
  - Terminal WSI device-loss state ordering
  - Exclude retired images from raw readback discovery
  - Preserve shader-stage scope when pruning dirty stages

### 2. RDNA 1 (`gfx1011`) Lossless Performance Optimizations (Waves 1–7)
- **CPU & Vulkan Submission**: `FastMap` hot sync/submit tables, 16-way sharded `sync.rs` (`RECORDING_CLEANUP` / `OPEN` / `KEPT`), lock-free `slot_map` non-image fast paths & `non_image_spill` split, `Bound::bind_diff()` stage-delta `vkCmdBindShadersEXT`, `Execute+Signal` micro-batching & `drain`/`qflush` host-thread folding, AVX-512 `native_jobs` dependency release.
- **8 GiB VRAM & Texture Streaming**: 8 MiB texture heap blocks, cross-class packing & idle staging trim, `VkMemoryPriorityAllocateInfoEXT` hints, FG-aware HBM2 reserve (896 MiB base / 1280 MiB with FG), `Pressure::Open` HBM2 retention, and >=3 `dstorage` workers (2 at `nice=0`, overflow at `nice=5`) to prevent high-speed texture streaming blur.
- **Mesh-to-Compute & SPIR-V (`Gfx10_1`)**: tight `MeshStream` packing, LDS order-preserving primitive compaction + `atomicUMax` draw count, single-chunk `PrimCompact` fast path, exact `umulhi / 3` vertex reader, direct `Dispatch` on direct-only batches, `variable_compute` subgroup sizing, `Gfx10_1` lane elision & typed V#, hoisted null-T# checks, native RDNA 1 allowlist (`final_gather`, `irradiance_cache_shade_verify`, vehicle PS, skinning CS) with OOB/null-T# guards, and lowered ray-node inlining.
- **Barriers & FSR Compose**: exact D3D12 subresource barriers, narrowed mesh/clock/gather/pager/compose barriers, and idle async compute prologue offload on `Gfx10_1`.

### 3. Live RDNA 1 Ray-Tracing Toggle Fix (`RayNodes::Lowered`)
Enables live `rq_null_tlas::PARTS_OFF` switching on `RayNodes::Lowered` with exact `RayNodes::Structures` parity (one-time compile of the 54 RT shaders; **zero** recompile on live pause-menu toggles):
- **`Load ray tracing = On`, `Ray Tracing = On`**: all 3 RT parts active (`Reflections + Lighting + Shadows`).
- **`Load ray tracing = On`, `Ray Tracing = Off`**: disables RT `Shadows` only + lowers title GI, keeping `Reflections` and `Lighting` hitting interior geometry so indoors do **not** leak daytime sky on ray misses.
- **`Load ray tracing = On`, `Ray Tracing = Custom`**: live individual toggles for `Reflections`, `Lighting`, and `Shadows`.
- **`Load ray tracing = Off`**: disables all 3 RT parts (`0b111`, matching an empty 0-instance TLAS).

## Build & Run

```bash
cargo build --release --locked -p pengvin
chmod +x scripts/launch-rdna1-opt.sh
PENGVIN_BIN=./target/release/pengvin \
PENGVIN_GAME_DIR="/path/to/game" \
  ./scripts/launch-rdna1-opt.sh
```

Set `PENGVIN_ICD=/path/to/radeon_icd.x86_64.json` to use an isolated Mesa build without touching system Mesa, and `PENGVIN_DRI_PRIME=...` if needed to select the GPU.
