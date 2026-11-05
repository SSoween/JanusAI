# 🧠 JanusAI — Bi-GPU AI Server on 2016 Hardware

> A local, offline, multi-mode AI server running a **27B model at 128K context** on **2 × GTX 1070**.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![CUDA](https://img.shields.io/badge/CUDA-12.0-green.svg)](https://developer.nvidia.com/cuda-toolkit)
[![Docker](https://img.shields.io/badge/Docker-29.x-blue.svg)](https://www.docker.com/)

**🇫🇷 [Lire en français](README.fr.md)**

---

## 🎯 In one sentence

A private, local, cloud-free AI server that provides **4 use cases** (document RAG, offline library, assisted development, general chat) accessible from **any device** (PC, Mac, iPhone) via a Tailscale mesh VPN — all running on ~$300 worth of second-hand hardware.

> **Why "JanusAI"?**
> Janus is the Roman god with **two faces** — one looking to the past, one to the future.
> A perfect metaphor for this **bi-GPU** architecture: one GPU for RAG/documentary (memory),
> one GPU for dev/generation (creation), and a single mind orchestrating both.

---

## ✨ What it does

| Feature | Description |
|---|---|
| **Document RAG** | Upload your PDFs/TXTs/MDs, ask questions, the AI answers with cited sources |
| **Offline library** | Kiwix serves a ZIM archive (Wikipedia, Survivor Library, Stack Overflow…) |
| **Assisted development** | Ternary Bonsai 27B (1.75 bit/weight quantization) for generating, explaining, refactoring code |
| **General chat** | Qwen 2.5 7B for everyday questions |
| **Multi-mode switch** | A script that reconfigures GPUs per use case, in 30 seconds |
| **Remote access** | Tailscale + auto HTTPS to reach it from iPhone / Mac / another PC |
| **Agent tools** | Open Terminal (sandboxed shell) and GitHub MCP (repos, commits, PRs) for a true autonomous agent |

---

## 🖥️ Tested hardware

- **CPU**: Intel Xeon E5-1650 v3 (6 cores / 12 threads)
- **RAM**: 128 GB
- **GPU**: 2 × NVIDIA GTX 1070 (8 GB each, 16 GB total)
- **Storage**: 2 × 512 GB SSD (OS + AI data separated)
- **OS**: Linux Mint 22.3 (Ubuntu 24.04 base)

> Should work on any config with 2 GPUs ≥ 8 GB. Feedback welcome.

---

## 🚀 Quickstart

### Prerequisites

- Linux (Debian/Ubuntu/Mint or derivative)
- 2 NVIDIA GPUs (or 1 for `rag` and `dev-single` modes only)
- Docker + NVIDIA Container Toolkit
- ~250 GB free disk space

### 6-step install

    # 1. Clone the repo
    git clone https://github.com/SSoween/JanusAI.git
    cd JanusAI

    # 2. Customize your environment (IPs, paths, tailnet)
    cp examples/.env.example .env
    nano .env

    # 3. Install system prerequisites
    bash scripts/setup/install-prereqs.sh

    # 4. Build the PrismML fork
    bash scripts/setup/build-prismml.sh

    # 5. Download models
    bash scripts/setup/download-models.sh

    # 6. Start in RAG mode
    ~/ai-server/scripts/switch_mode.sh rag

Then open `http://127.0.0.1:3000`.

📖 **Full guide**: [`docs/SETUP.md`](docs/SETUP.md)

---

## 🎛️ Modes

| Mode | GPU 0 | GPU 1 | Context | Use case |
|---|---|---|---|---|
| `rag` | Qwen 2.5 7B | nomic-embed | 16K | RAG + Kiwix |
| `dev-single` | — | Bonsai 27B | 16K | Fast dev |
| `dev-split` | Bonsai ½ | Bonsai ½ | 16K | Best quality dev |
| `dev-long` | Bonsai ½ | Bonsai ½ | **128K** | Very long context dev |
| `dev-vision` | — | MiniCPM 35B | 16K | Vision + Speed |
| `mixed` | Qwen 2.5 | Bonsai 27B | 16K + 16K | Both at once |

Switch:

    ~/ai-server/scripts/switch_mode.sh <mode>

---

## 🏗️ Architecture

    ┌─────────────────────────────────────────────────────────┐
    │                    Open WebUI (port 3000)                │
    │                    Unified interface                     │
    └──────────┬──────────────────────────────┬───────────────┘
               │                              │
        ┌──────▼──────┐              ┌────────▼────────┐
        │ GPU 0       │              │ GPU 1           │
        │ Qwen 2.5 7B │              │ Bonsai 27B      │
        │             │              │ nomic-embed     │
        └─────────────┘              └─────────────────┘
               │                              │
        ┌──────▼──────────────────────────────▼───────┐
        │              Docker network `ai-net`         │
        └──────┬───────────────────────┬───────────────┘
               │                       │
        ┌──────▼──────┐         ┌──────▼──────┐
        │  Kiwix      │         │  Tailscale  │
        │  233 GB ZIM │         │  Remote     │
        │             │         │  access     │
        └─────────────┘         └─────────────┘

---

## 📁 Repository layout

    JanusAI/
    ├── compose/           # Docker Compose files
    ├── scripts/           # Switch, backup, GC, reinit
    ├── configs/           # Python tools for Open WebUI
    ├── docs/              # Detailed documentation
    ├── bonsai-image/      # Custom Dockerfile for PrismML
    └── examples/          # Config templates

---

## 🎯 Notable design choices

### Why Ternary Bonsai 27B?

- **27B** model quantized at **1.75 bit/weight** (ternary technique)
- Fits in **~6 GB** of VRAM
- Supports **128K context** with quantized KV cache
- Based on Qwen3 — excellent in both French and code

**Requires the [PrismML fork of llama.cpp](https://github.com/PrismML-Eng/llama.cpp)** (`prism` branch).

### Why 2 separate GPUs?

- **GPU 0**: main LLM (Qwen or Bonsai depending on mode)
- **GPU 1**: embeddings (RAG) OR second GPU for Bonsai split

Isolation via `CUDA_VISIBLE_DEVICES` and `--tensor-split` lets each card play a specific role without overlap.

### Why Tailscale?

- **Zero open ports** on the router
- **Auto HTTPS** via `tailscale serve`
- **Access from anywhere** (4G, café, office)
- **Free** for personal use

---

## 🔧 Provided scripts

| Script | Purpose |
|---|---|
| `switch_mode.sh` | Switch between the 5 modes |
| `reinit.sh` | State check after reboot |
| `backup.sh` | Daily local backup (cron 4am) |
| `sync-to-usb.sh` | Sync backups to external SSD |
| `gc_report.py` | Daily report of indexed files (cron 3am) |

---

## 📚 Documentation

- [`docs/SETUP.md`](docs/SETUP.md) — Step-by-step install
- [`docs/MEMO.md`](docs/MEMO.md) — Operational cheat-sheet
- [`docs/FEATURES.md`](docs/FEATURES.md) — Full capability overview

---

## ⚠️ Known limitations

- **No image generation** (backlog — planned: SDXL Turbo in a dedicated mode)
- **No automatic OCR** (scanned PDFs must be OCR'd upstream with `ocrmypdf`)
- **No VLM** (image analysis)
- **No Whisper** (audio transcription)
- **No SearXNG** (web search) — deliberately offline

These bricks can be added later — see `docs/ROADMAP.md`.

---

## 🤝 Contributing

Feedback on other hardware configs is **very welcome**:

- Does it work on 2 × GTX 1080?
- On a single RTX 3090?
- On AMD with ROCm?

Open an issue with your config and results.

---

## 📄 License

MIT — see [LICENSE](LICENSE).

Models (Qwen, Bonsai, nomic-embed) and ZIM archives have their own licenses.

---

## 🙏 Credits

- [ggml-org/llama.cpp](https://github.com/ggml-org/llama.cpp) — inference engine
- [PrismML-Eng/llama.cpp](https://github.com/PrismML-Eng/llama.cpp) — fork for Ternary Bonsai
- [Open WebUI](https://github.com/open-webui/open-webui) — interface
- [Kiwix](https://www.kiwix.org/) — offline library
- [Tailscale](https://tailscale.com/) — mesh VPN
