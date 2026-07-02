# HunyuanVideo local setup - Windows installer (NVIDIA/CUDA).
# Installs ComfyUI + Manager + custom nodes needed for HunyuanVideo GGUF workflows.
# Run from PowerShell:  Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass ; .\install_windows.ps1
$ErrorActionPreference = "Stop"

$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$ComfyDir = if ($env:COMFY_DIR) { $env:COMFY_DIR } else { Join-Path $Here "ComfyUI" }

Write-Host "==> HunyuanVideo / ComfyUI installer"
Write-Host "    Install target: $ComfyDir"

function Need($cmd, $hint) {
  if (-not (Get-Command $cmd -ErrorAction SilentlyContinue)) {
    Write-Error "$cmd not found. $hint"
  }
}
Need git    "Install Git for Windows: https://git-scm.com/download/win"
Need python "Install Python 3.10-3.12 (tick 'Add to PATH'): https://www.python.org/downloads/"

if (Get-Command nvidia-smi -ErrorAction SilentlyContinue) {
  Write-Host "==> GPU detected:"
  nvidia-smi --query-gpu=name,memory.total --format=csv,noheader
} else {
  Write-Host "!! WARNING: nvidia-smi not found - no NVIDIA GPU visible. HunyuanVideo needs a CUDA GPU."
}

# --- Clone ComfyUI ---
if (-not (Test-Path $ComfyDir)) {
  git clone https://github.com/comfyanonymous/ComfyUI.git $ComfyDir
} else {
  Write-Host "==> ComfyUI already present, pulling latest"
  git -C $ComfyDir pull --ff-only
}

# --- venv ---
$Venv = Join-Path $ComfyDir "venv"
if (-not (Test-Path $Venv)) { python -m venv $Venv }
$Py = Join-Path $Venv "Scripts\python.exe"

& $Py -m pip install --upgrade pip wheel

# --- PyTorch (CUDA 12.1) ---
Write-Host "==> Installing PyTorch (CUDA 12.1 build)"
& $Py -m pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121

# --- requirements ---
& $Py -m pip install -r (Join-Path $ComfyDir "requirements.txt")
& $Py -m pip install "huggingface_hub[cli]"

# --- custom nodes ---
$CN = Join-Path $ComfyDir "custom_nodes"
New-Item -ItemType Directory -Force -Path $CN | Out-Null
function CloneNode($url, $name) {
  $dst = Join-Path $CN $name
  if (-not (Test-Path $dst)) { git clone $url $dst } else { git -C $dst pull --ff-only }
}
Write-Host "==> Installing custom nodes"
CloneNode "https://github.com/ltdrdata/ComfyUI-Manager.git"             "ComfyUI-Manager"
CloneNode "https://github.com/city96/ComfyUI-GGUF.git"                  "ComfyUI-GGUF"
CloneNode "https://github.com/Kosinkadink/ComfyUI-VideoHelperSuite.git" "ComfyUI-VideoHelperSuite"

Get-ChildItem -Path $CN -Directory | ForEach-Object {
  $req = Join-Path $_.FullName "requirements.txt"
  if (Test-Path $req) { & $Py -m pip install -r $req }
}

# --- launcher ---
$Runner = Join-Path $Here "run_comfyui.ps1"
@"
`$ErrorActionPreference = "Stop"
Set-Location "$ComfyDir"
& "$Py" main.py `$args
"@ | Set-Content -Encoding ASCII $Runner

Write-Host ""
Write-Host "==> Done."
Write-Host "   Next: download the model for your GPU:   .\download_models.ps1 -Vram 24"
Write-Host "   Then start ComfyUI:                       .\run_comfyui.ps1"
Write-Host "   Open in browser:                          http://127.0.0.1:8188"
