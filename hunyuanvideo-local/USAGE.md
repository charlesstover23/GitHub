# Using HunyuanVideo in ComfyUI

This guide assumes you ran `install_*` and `download_models.*` from the [README](README.md)
so ComfyUI, the custom nodes, and the model files are all in place.

---

## 1. Start ComfyUI

**Linux**
```bash
cd hunyuanvideo-local
./run_comfyui.sh
```
**Windows**
```powershell
cd hunyuanvideo-local
.\run_comfyui.ps1
```

Then open **http://127.0.0.1:8188** in your browser.

Low on VRAM? Add a flag when launching:
```bash
./run_comfyui.sh --lowvram      # aggressive offloading (12 GB and under)
./run_comfyui.sh --novram       # last resort, very slow
```

---

## 2. Load the HunyuanVideo workflow

ComfyUI ships an **official HunyuanVideo template** — the easiest starting point:

1. Top menu → **Workflow → Browse Templates** (or the **Templates** button).
2. Open the **Video** category → click **HunyuanVideo Text-to-Video**.
3. The graph loads with all the right nodes wired up.

> If you don't see the template, update ComfyUI (the `install` script pulls latest) or
> use **ComfyUI-Manager → Update All**, then restart.

### Point the loaders at your downloaded files
Because you downloaded **GGUF**, swap the default model loader for the GGUF one:

- **Unet Loader (GGUF)** node → select `hunyuan-video-t2v-720p-<QUANT>.gguf`
  *(if the template uses a normal "Load Diffusion Model" node, right-click → replace with
  "Unet Loader (GGUF)" from the ComfyUI-GGUF pack, or add it and rewire the MODEL output).*
- **DualCLIPLoader** → set:
  - clip_name1 = `clip_l.safetensors`
  - clip_name2 = `llava_llama3_fp8_scaled.safetensors`
  - type = `hunyuan_video`
- **Load VAE** → `hunyuan_video_vae_bf16.safetensors`

---

## 3. Set resolution & length for your VRAM

HunyuanVideo cost scales with **width × height × frames**. Start small, then push up.

| VRAM | Start here (W×H, frames) | Push toward |
|------|--------------------------|-------------|
| 24 GB | 960×544, 73 frames | 1280×720, 129 frames (~5 s) |
| 16 GB | 848×480, 61 frames | 960×544, 97 frames |
| 12 GB | 640×368, 49 frames | 848×480, 61 frames |
| 8 GB  | 512×320, 33 frames | 640×368, 45 frames |

- **Frame rate:** the model targets ~24 fps. Frames ÷ 24 ≈ clip length in seconds.
  Frame count should be `4n+1` (e.g. 33, 49, 61, 73, 97, 129).
- **Steps:** 20–30 is a good range. More steps = slower, marginally better.
- **Sampler/scheduler:** the template's defaults (often `euler` + a HunyuanVideo-tuned
  scheduler with a flow/shift value ~7–9) work well; leave them until you're comfortable.

---

## 4. Prompt tips

HunyuanVideo responds well to **descriptive, cinematic** prompts that name the subject,
action, setting, camera motion, and style. Example:

```
A cinematic close-up of a red fox trotting through a snowy pine forest at golden hour,
soft depth of field, slow dolly-in camera movement, volumetric light, photorealistic, 4k.
```

Guidelines:
- Describe **motion** explicitly ("slow pan", "walking toward camera", "leaves falling").
- One clear subject/scene per clip beats a cluttered prompt.
- Add style anchors: *photorealistic, cinematic, anime, claymation, 35mm film,* etc.

Hit **Queue** (or `Ctrl+Enter`). The first run is slow — the model loads into VRAM and
the text encoder compiles. Later runs are faster.

---

## 5. Where the video comes from

The **Video Combine** node (from VideoHelperSuite) assembles frames into an `.mp4`.
Output lands in `ComfyUI/output/`. You can tweak fps and format on that node.

---

## 6. Troubleshooting

| Symptom | Fix |
|---------|-----|
| **CUDA out of memory** | Lower resolution/frames first. Add `--lowvram`. Use a smaller GGUF quant (Q6→Q5→Q4). Enable block-swap if the template exposes it. |
| **"Unet Loader (GGUF)" node missing** | ComfyUI-Manager → Install Missing Custom Nodes, or re-run the install script. Restart ComfyUI. |
| **Model not in dropdown** | Confirm the file is in `ComfyUI/models/unet` (GGUF), `models/text_encoders`, `models/vae`. Click the refresh icon or restart. |
| **Encoder files nested in `split_files/`** | The download script flattens these automatically; if a file is still nested, move it up into the parent `text_encoders`/`vae` folder. |
| **Black / garbled output** | Usually wrong VAE or encoder mismatch — re-check the loader selections in step 2. |
| **Very slow but working** | Normal on ≤12 GB. Reduce frames; consider a cloud GPU for longer clips. |
| **`nvidia-smi` not found / running on CPU** | HunyuanVideo needs an NVIDIA CUDA GPU. It will not run at usable speed on CPU. |

---

## 7. Full-precision / official CLI route (optional)

If you have a **very large GPU (45–80 GB)** and want maximum fidelity, use Tencent's
official repo instead of GGUF:

```bash
git clone https://github.com/Tencent/HunyuanVideo
cd HunyuanVideo
# follow their README: conda env, flash-attention, then:
python sample_video.py --video-size 720 1280 --video-length 129 \
  --prompt "your prompt" --save-path ./results
```
Weights: `huggingface-cli download tencent/HunyuanVideo --local-dir ./ckpts`.
This needs far more VRAM than the ComfyUI GGUF path — only worth it on datacenter cards.
