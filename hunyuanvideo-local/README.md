# HunyuanVideo — Local Setup Kit

Everything you need to run **Tencent HunyuanVideo** (open-source 13B text-to-video model)
on your own machine, via **ComfyUI**.

> ⚠️ **Why this is a kit and not an auto-install.** It was generated in an ephemeral
> cloud container that has **no GPU** and is **not your machine** — so it couldn't detect
> your hardware or install onto your PC directly. Run the scripts below on your actual
> machine.

---

## 0. Can my GPU run it?

HunyuanVideo is a **CUDA-first** model. It runs best on an **NVIDIA GPU**. VRAM is the
single most important factor — it decides which model file you download and what
resolution / clip length is realistic.

| Your VRAM | Feasible? | Model file to use | Realistic output |
|-----------|-----------|-------------------|------------------|
| **24 GB** (3090/4090) | ✅ Great | `Q8_0` GGUF (or fp8 safetensors) | 720p-ish, ~5 s (129 frames) |
| **16 GB** (4080/4070 Ti S) | ✅ Good | `Q6_K` GGUF + block-swap | 544×960, ~3–5 s |
| **12 GB** (3080/4070) | ⚠️ OK | `Q5_K_M` GGUF + block-swap | lower res, short clips, slower |
| **8–10 GB** (3060/4060) | ⚠️ Slow | `Q4_K_M` GGUF, low res | ~480p, 2–3 s, long renders |
| **< 8 GB** | ❌ Not practical | — | use a cloud GPU instead |
| **AMD / Apple** | 🧪 Experimental | see notes below | expect friction |

You also need roughly **60 GB free disk** (models + ComfyUI + Python env) and 16 GB+ system RAM.

**Check your GPU:**
- Windows: press `Win`, type *Task Manager* → Performance → GPU (VRAM shown as "Dedicated memory"), or run `nvidia-smi` in a terminal.
- Linux: `nvidia-smi`

---

## 1. Install ComfyUI + dependencies

Pick your OS. Both scripts install ComfyUI, ComfyUI-Manager, and the two custom nodes
needed for HunyuanVideo (**GGUF loader** and **VideoHelperSuite** for saving MP4s).

### Linux
```bash
cd hunyuanvideo-local
chmod +x install_linux.sh
./install_linux.sh
```

### Windows (PowerShell)
```powershell
cd hunyuanvideo-local
# If scripts are blocked the first time:
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\install_windows.ps1
```

> Prefer the **ComfyUI Desktop / portable** build on Windows if you're not comfortable with
> Python venvs — see `USAGE.md` for that route. The script above sets up a clean venv install.

---

## 2. Download the model for YOUR GPU

Pass your VRAM tier (`24`, `16`, `12`, or `8`). The script downloads the right diffusion
model quant plus the shared text-encoders and VAE into ComfyUI's model folders.

### Linux
```bash
./download_models.sh 24        # ← replace 24 with your VRAM tier
```

### Windows
```powershell
.\download_models.ps1 -Vram 24
```

This pulls (via `huggingface-cli`):
- **Diffusion model** — `hunyuan-video-t2v-720p-<QUANT>.gguf` from `city96/HunyuanVideo-gguf`
- **Text encoders** — `clip_l.safetensors` + `llava_llama3_fp8_scaled.safetensors`
- **VAE** — `hunyuan_video_vae_bf16.safetensors`

(encoders + VAE come from `Comfy-Org/HunyuanVideo_repackaged`.)

---

## 3. Generate a video

See **[USAGE.md](USAGE.md)** for the full walkthrough (loading the workflow, prompt tips,
resolution/frame settings, and troubleshooting OOM errors).

Quick version:
1. Start ComfyUI (`./run_comfyui.sh` on Linux, or `python main.py` in the ComfyUI folder).
2. Open `http://127.0.0.1:8188`.
3. **Workflow → Browse Templates → Video → HunyuanVideo** (ComfyUI ships an official template).
4. In the loaders, select the GGUF model + encoders + VAE you downloaded.
5. Type a prompt, hit **Queue**.

---

## Notes for AMD / Apple Silicon
- **AMD (Linux + ROCm):** install the ROCm build of PyTorch instead of CUDA; ComfyUI runs
  but HunyuanVideo GGUF support on ROCm is hit-or-miss. Expect to troubleshoot.
- **Apple Silicon (MPS):** ComfyUI runs on Mac, but HunyuanVideo is very heavy and MPS
  support for these ops is incomplete. A 24 GB+ unified-memory Mac *might* manage tiny clips
  slowly; realistically, use a cloud GPU.
- If your card can't do it, a rented cloud GPU (e.g. an A100/L40S/RTX-4090 instance) with
  the exact same ComfyUI setup is the pragmatic path.

## License
HunyuanVideo weights are governed by Tencent's HunyuanVideo Community License — review it
before any commercial use: https://github.com/Tencent/HunyuanVideo
