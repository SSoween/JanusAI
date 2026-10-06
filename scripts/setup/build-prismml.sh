#!/bin/bash
#
# build-prismml.sh — Clone and build the PrismML fork of llama.cpp
# Usage: bash scripts/setup/build-prismml.sh [cuda_arch]
#
# Default CUDA arch is 61 (GTX 1070/1080).
# Override with: bash build-prismml.sh 86   (for RTX 3090)
#

set -e

CUDA_ARCH="${1:-61}"
LLAMA_DIR="$HOME/ai-server/llama.cpp"

echo "=== JanusAI — Build PrismML fork ==="
echo "CUDA arch : $CUDA_ARCH"
echo "Target    : $LLAMA_DIR"
echo ""

# 1. Clone
if [ ! -d "$LLAMA_DIR" ]; then
    echo "→ Cloning PrismML fork..."
    git clone https://github.com/PrismML-Eng/llama.cpp "$LLAMA_DIR"
fi

cd "$LLAMA_DIR"
git checkout prism
git pull || true

# 2. Build
echo "→ Configuring build..."
mkdir -p build && cd build

cmake .. \
    -DGGML_CUDA=ON \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_CUDA_ARCHITECTURES="$CUDA_ARCH"

echo "→ Compiling llama-server (this takes 15-25 minutes)..."
make -j"$(nproc)" llama-server

# 3. Verify
if [ -x bin/llama-server ]; then
    echo ""
    echo "✔ Build complete."
    echo "  Binary: $LLAMA_DIR/build/bin/llama-server"
    bin/llama-server --version
else
    echo "❌ Build failed — check the output above."
    exit 1
fi
