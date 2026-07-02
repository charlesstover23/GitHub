# Download HunyuanVideo model files for a given VRAM tier into ComfyUI's model folders.
# Usage:  .\download_models.ps1 -Vram 24        (allowed: 24 16 12 8)
param(
  [Parameter(Mandatory=$true)][ValidateSet("24","16","12","8")][string]$Vram
)
$ErrorActionPreference = "Stop"

$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$ComfyDir = if ($env:COMFY_DIR) { $env:COMFY_DIR } else { Join-Path $Here "ComfyUI" }

$Quant = switch ($Vram) {
  "24" { "Q8_0" }
  "16" { "Q6_K" }
  "12" { "Q5_K_M" }
  "8"  { "Q4_K_M" }
}
Write-Host "==> VRAM tier ${Vram}GB  ->  diffusion model quant: $Quant"

$Py  = Join-Path $ComfyDir "venv\Scripts\python.exe"
$Hf  = Join-Path $ComfyDir "venv\Scripts\huggingface-cli.exe"
if (-not (Test-Path $Hf)) {
  Write-Host "==> Installing huggingface_hub CLI"
  & $Py -m pip install "huggingface_hub[cli]"
}

$UnetDir = Join-Path $ComfyDir "models\unet"
$TeDir   = Join-Path $ComfyDir "models\text_encoders"
$VaeDir  = Join-Path $ComfyDir "models\vae"
New-Item -ItemType Directory -Force -Path $UnetDir,$TeDir,$VaeDir | Out-Null

function Dl($repo, $file, $dest) {
  Write-Host "==> Downloading $file"
  & $Hf download $repo $file --local-dir $dest --local-dir-use-symlinks False
}

# 1) Diffusion model (GGUF)
Dl "city96/HunyuanVideo-gguf" "hunyuan-video-t2v-720p-$Quant.gguf" $UnetDir

# 2) Text encoders + VAE
Dl "Comfy-Org/HunyuanVideo_repackaged" "split_files/text_encoders/clip_l.safetensors"                $TeDir
Dl "Comfy-Org/HunyuanVideo_repackaged" "split_files/text_encoders/llava_llama3_fp8_scaled.safetensors" $TeDir
Dl "Comfy-Org/HunyuanVideo_repackaged" "split_files/vae/hunyuan_video_vae_bf16.safetensors"           $VaeDir

# Flatten split_files/... so ComfyUI sees the files directly
foreach ($d in @($TeDir,$VaeDir)) {
  $sf = Join-Path $d "split_files"
  if (Test-Path $sf) {
    Get-ChildItem -Path $sf -Recurse -File | ForEach-Object { Move-Item -Force $_.FullName $d }
    Remove-Item -Recurse -Force $sf
  }
}

Write-Host ""
Write-Host "==> Model files installed. Next: .\run_comfyui.ps1  then open http://127.0.0.1:8188 (see USAGE.md)"
