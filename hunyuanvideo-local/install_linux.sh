#!/usr/bin/env bash
# HunyuanVideo local setup — Linux installer (NVIDIA/CUDA).
# Installs ComfyUI + Manager + the custom nodes needed for HunyuanVideo GGUF workflows.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMFY_DIR="${COMFY_DIR:-$HERE/ComfyUI}"

echo "==> HunyuanVideo / ComfyUI installer"
echo "    Install target: $COMFY_DIR"

# --- Sanity checks ---------------------------------------------------------
if ! command -v git >/dev/null 2>&1; then
  echo "!! git not found. Install it (e.g. 'sudo apt install git') and re-run." >&2
  exit 1
fi
if ! command -v python3 >/dev/null 2>&1; then
  echo "!! python3 not found. Install Python 3.10–3.12 and re-run." >&2
  exit 1
fi
if command -v nvidia-smi >/dev/null 2>&1; then
  echo "==> GPU detected:"
  nvidia-smi --query-gpu=name,memory.total --format=csv,noheader || true
else
  echo "!! WARNING: nvidia-smi not found — no NVIDIA GPU visible."
  echo "   HunyuanVideo needs a CUDA GPU. Continuing anyway (install will work, generation won't)."
fi

# --- Clone ComfyUI ---------------------------------------------------------
if [ ! -d "$COMFY_DIR" ]; then
  git clone https://github.com/comfyanonymous/ComfyUI.git "$COMFY_DIR"
else
  echo "==> ComfyUI already present, pulling latest"
  git -C "$COMFY_DIR" pull --ff-only || true
fi

# --- Python venv -----------------------------------------------------------
if [ ! -d "$COMFY_DIR/venv" ]; then
  python3 -m venv "$COMFY_DIR/venv"
fi
# shellcheck disable=SC1091
source "$COMFY_DIR/venv/bin/activate"
python -m pip install --upgrade pip wheel

# --- PyTorch (CUDA 12.1 wheels) -------------------------------------------
echo "==> Installing PyTorch (CUDA 12.1 build)"
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121

# --- ComfyUI requirements --------------------------------------------------
pip install -r "$COMFY_DIR/requirements.txt"
# huggingface CLI for the model download step
pip install "huggingface_hub[cli]"

# --- Custom nodes ----------------------------------------------------------
CN="$COMFY_DIR/custom_nodes"
mkdir -p "$CN"
clone_node () { # $1 = repo url, $2 = dir name
  if [ ! -d "$CN/$2" ]; then
    git clone "$1" "$CN/$2"
  else
    git -C "$CN/$2" pull --ff-only || true
  fi
}
echo "==> Installing custom nodes"
clone_node https://github.com/ltdrdata/ComfyUI-Manager.git            ComfyUI-Manager
clone_node https://github.com/city96/ComfyUI-GGUF.git                 ComfyUI-GGUF
clone_node https://github.com/Kosinkadink/ComfyUI-VideoHelperSuite.git ComfyUI-VideoHelperSuite

# Install each custom node's own requirements, if any
for req in "$CN"/*/requirements.txt; do
  [ -f "$req" ] && pip install -r "$req" || true
done

# --- Convenience launcher --------------------------------------------------
cat > "$HERE/run_comfyui.sh" <<EOF
#!/usr/bin/env bash
set -e
cd "$COMFY_DIR"
source venv/bin/activate
# --lowvram / --normalvram is auto-chosen; add flags as needed
exec python main.py "\$@"
EOF
chmod +x "$HERE/run_comfyui.sh"

echo ""
echo "==> Done."
echo "   Next: download the model for your GPU:   ./download_models.sh <24|16|12|8>"
echo "   Then start ComfyUI:                       ./run_comfyui.sh"
echo "   Open in browser:                          http://127.0.0.1:8188"
