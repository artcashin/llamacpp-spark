#!/usr/bin/env bash
# Downloads unsloth's Qwen3.6-35B-A3B UD-Q4_K_XL GGUF (~20 GB) into ./models
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p models

if ! command -v hf >/dev/null 2>&1; then
    echo "Installing the Hugging Face CLI..."
    pip3 install -U "huggingface_hub[cli]" --break-system-packages 2>/dev/null \
        || pip3 install -U "huggingface_hub[cli]"
fi

hf download unsloth/Qwen3.6-35B-A3B-GGUF \
    --include "*UD-Q4_K_XL*" \
    --local-dir models

echo
echo "Done. Files in ./models:"
ls -lh models/
