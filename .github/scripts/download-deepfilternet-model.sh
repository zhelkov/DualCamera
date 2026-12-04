#!/usr/bin/env bash
set -euo pipefail

revision="dfc12319b3a62d09e9d51aace480c981067b9d7b"
base_url="https://huggingface.co/iky1e/DeepFilterNet3-Streaming-CoreML/resolve/${revision}"
model_dir="DualCamera/Resources/DeepFilterNetModels"
mkdir -p "${model_dir}/DeepFilterNet3-Streaming.mlpackage/Data/com.apple.CoreML/weights"

files=(
  "DeepFilterNet3-Streaming.mlpackage/Manifest.json"
  "DeepFilterNet3-Streaming.mlpackage/Data/com.apple.CoreML/model.mlmodel"
  "DeepFilterNet3-Streaming.mlpackage/Data/com.apple.CoreML/weights/weight.bin"
  "auxiliary.npz"
  "config.json"
  "model.safetensors"
  "LICENSE-APACHE"
  "LICENSE-MIT"
  "README.md"
  "SHA256SUMS"
)

for file in "${files[@]}"; do
  destination="${model_dir}/${file}"
  mkdir -p "$(dirname "${destination}")"
  curl --fail --location --retry 3 "${base_url}/${file}" --output "${destination}"
done

(
  cd "${model_dir}"
  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 --check SHA256SUMS
  elif command -v sha256sum >/dev/null 2>&1; then
    sha256sum --check SHA256SUMS
  else
    echo "Neither shasum nor sha256sum is available to verify the model." >&2
    exit 1
  fi
)
