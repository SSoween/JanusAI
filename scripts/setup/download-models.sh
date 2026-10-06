#!/bin/bash
#
# download-models.sh — Download the 3 required GGUF models
# Usage: bash scripts/setup/download-models.sh
#

set -e

MODELS_DIR="/mnt/ai_data/models"

echo "=== JanusAI — Download models ==="
echo "Target: $MODELS_DIR"
echo ""

if [ ! -d "$MODELS_DIR" ]; then
    echo "❌ $MODELS_DIR does not exist."
    echo "   Make sure the AI data disk is mounted (see docs/SETUP.md, step 4)."
    exit 1
fi

cd "$MODELS_DIR"

# 1. Qwen 2.5 7B Instruct
if [ ! -f qwen2.5-7b-instruct.Q4_K_M.gguf ]; then
    echo "→ Downloading Qwen 2.5 7B (~4.4 GB)..."
    wget -O qwen2.5-7b-instruct.Q4_K_M.gguf \
        https://huggingface.co/bartowski/Qwen2.5-7B-Instruct-GGUF/resolve/main/Qwen2.5-7B-Instruct-Q4_K_M.gguf
else
    echo "✔ Qwen 2.5 7B already present"
fi

# 2. nomic-embed-text v1.5
if [ ! -f nomic-embed-text-v1.5.Q8_0.gguf ]; then
    echo "→ Downloading nomic-embed-text v1.5 (~140 MB)..."
    wget -O nomic-embed-text-v1.5.Q8_0.gguf \
        https://huggingface.co/nomic-ai/nomic-embed-text-v1.5-GGUF/resolve/main/nomic-embed-text-v1.5.Q8_0.gguf
else
    echo "✔ nomic-embed-text already present"
fi

# 3. Ternary Bonsai 27B
if [ ! -f Ternary-Bonsai-2-27B-PTQ1_0.gguf ]; then
    echo "→ Downloading Ternary Bonsai 27B (~5.6 GB)..."
    wget -O Ternary-Bonsai-2-27B-PTQ1_0.gguf \
        https://huggingface.co/prism-ml/Ternary-Bonsai-2-27B-gguf/resolve/main/Ternary-Bonsai-2-27B-PTQ1_0.gguf
else
    echo "✔ Ternary Bonsai already present"
fi

echo ""
echo "✔ All models downloaded."
ls -lh "$MODELS_DIR"
