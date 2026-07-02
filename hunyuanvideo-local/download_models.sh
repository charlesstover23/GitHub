#!/usr/bin/env bash
# Download HunyuanVideo model files for a given VRAM tier into ComfyUI's model folders.
# Usage: ./download_models.sh <24|16|12|8>
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMFY_DIR="${COMFY_DIR:-$HERE/ComfyUI}"

TIER="${1:-}"
if [ -z "$TIER" ]; then
  echo "Usage: $0 <24|16|12|8>   (your GPU VRAM in GB)" >&2
  exit 1
fi

# Map VRAM tier -> GGUF quantization. Higher quant = better quality + more VRAM.
case "$TIER" in
  24) QUANT="Q8_0"   ;;
  16) QUANT="Q6_K"   ;;
  12) QUANT="Q5_K_M" ;;
  8)  QUANT="Q4_K_M" ;;
  *) echo "!! Unknown tier '$TIER'. Use one of: 24 16 12 8" >&2; exit 1 ;;
esac
echo "==> VRAM tier ${TIER}GB  ->  diffusion model quant: ${QUANT}"

# Prefer the venv's huggingface-cli if present
if [ -f "$COMFY_DIR/venv/bin/activate" ]; then
  # shellcheck disable=SC1091
  source "$COMFY_DIR/venv/bin/activate"
fi
if ! command -v huggingface-cli >/dev/null 2>&1; then
  echo "==> Installing huggingface_hub CLI"
  pip install "huggingface_hub[cli]"
fi

UNET_DIR="$COMFY_DIR/models/unet"
TE_DIR="$COMFY_DIR/models/text_encoders"
VAE_DIR="$COMFY_DIR/models/vae"
mkdir -p "$UNET_DIR" "$TE_DIR" "$VAE_DIR"

dl () { # $1=repo  $2=file-in-repo  $3=dest-dir
  echo "==> Downloading $2"
  huggingface-cli download "$1" "$2" --local-dir "$3" --local-dir-use-symlinks False
}

# 1) Diffusion model (GGUF)  — city96/HunyuanVideo-gguf
dl city96/HunyuanVideo-gguf "hunyuan-video-t2v-720p-${QUANT}.gguf" "$UNET_DIR"

# 2) Text encoders + VAE  — Comfy-Org/HunyuanVideo_repackaged (split_files)
dl Comfy-Org/HunyuanVideo_repackaged "split_files/text_encoders/clip_l.safetensors"                "$TE_DIR"
dl Comfy-Org/HunyuanVideo_repackaged "split_files/text_encoders/llava_llama3_fp8_scaled.safetensors" "$TE_DIR"
dl Comfy-Org/HunyuanVideo_repackaged "split_files/vae/hunyuan_video_vae_bf16.safetensors"           "$VAE_DIR"

# The repackaged repo nests files under split_files/... — flatten them so ComfyUI sees them.
find "$TE_DIR/split_files" -type f -exec mv -f {} "$TE_DIR"/ \; 2>/dev/null || true
find "$VAE_DIR/split_files" -type f -exec mv -f {} "$VAE_DIR"/ \; 2>/dev/null || true
rm -rf "$TE_DIR/split_files" "$VAE_DIR/split_files" 2>/dev/null || true

echo ""
echo "==> Model files installed:"
echo "    UNet (GGUF): $UNET_DIR/hunyuan-video-t2v-720p-${QUANT}.gguf"
echo "    Encoders:    $TE_DIR/{clip_l,llava_llama3_fp8_scaled}.safetensors"
echo "    VAE:         $VAE_DIR/hunyuan_video_vae_bf16.safetensors"
echo "    Next: ./run_comfyui.sh   then open http://127.0.0.1:8188  (see USAGE.md)"
