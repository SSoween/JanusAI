# 🧠 JanusAI — Bi-GPU AI Server on 2016 Hardware

> A local, offline, multi-mode AI server running a **27B model at 128K context** on **2 × GTX 1070**.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![CUDA](https://img.shields.io/badge/CUDA-12.0-green.svg)](https://developer.nvidia.com/cuda-toolkit)
[![Docker](https://img.shields.io/badge/Docker-29.x-blue.svg)](https://www.docker.com/)

**🇫🇷 [Lire en français](README.fr.md)** · **🌐 [Visual site](https://ssoween.github.io/JanusAI/)**

---

## 🎯 In one sentence

A private, local, cloud-free AI server that provides **6 use cases** (document RAG, offline library, assisted development, vision, medical assistant, general chat) accessible from **any device** (PC, Mac, iPhone) via a Tailscale mesh VPN — all running on ~$300 worth of second-hand hardware.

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
| **Expert dev (MoE)** | Qwen3.8-Coder 125B through the Strata engine, with speculative decoding (MTP) |
| **Vision** | MiniCPM-V 4.7 35B (256K context) to analyze images |
| **Medical assistant** | Ling-3.0 124B ("Santé" variant) |
| **General chat** | Qwen 3.5 9B for everyday questions |
| **Multi-mode switch** | A script (or web panel) that reconfigures GPUs per use case, in 30 seconds |
| **Control panel** | Janus-Control: a Flask UI to switch modes in one click, e.g. from an iPhone |
| **Remote access** | Tailscale + auto HTTPS to reach it from iPhone / Mac / another PC |
| **Agent tools** | Open Terminal (sandboxed shell) and GitHub MCP (repos, commits, PRs) for a true autonomous agent |

---

## 🖥️ Tested hardware

- **Server**: Lenovo ThinkStation P500
- **CPU**: Intel Xeon E5-1650 v3 (6 cores / 12 threads)
- **RAM**: 128 GB
- **GPU**: 2 × NVIDIA GTX 1070 (8 GB each, 16 GB total)
- **Storage**:
  - SSD 1 (512 GB): OS + binaries
  - SSD 2 (512 GB): AI models + vector databases
  - SSD 3 (512 GB): ZIM archives (Kiwix) + heavy models (Strata, Santé)
- **OS**: Linux Mint 22.3 (Ubuntu 24.04 base)

> Should work on any config with 2 GPUs ≥ 8 GB. Feedback welcome.
> Build photos: [`docs/hardware/`](docs/hardware/).

---

## 🚀 Quickstart

### Prerequisites

- Linux (Debian/Ubuntu/Mint or derivative)
- 2 NVIDIA GPUs (or 1 for `rag` and `dev-single` modes only)
- Docker + NVIDIA Container Toolkit
- ~250 GB free disk space

### 6-step install

```bash
# 1. Clone the repo
git clone https://github.com/SSoween/JanusAI.git
cd JanusAI

# 2. Customize your environment (IPs, paths, tailnet)
cp examples/.env.example .env
nano .env

# 3. Install system prerequisites (CUDA toolkit, Docker, PrismML)
bash scripts/setup/install-prereqs.sh

# 4. Build the PrismML fork (required for Ternary Bonsai)
bash scripts/setup/build-prismml.sh

# 5. Download models
bash scripts/setup/download-models.sh

# 6. Start in RAG mode
~/ai-server/scripts/switch_mode.sh rag
```

Then open `http://127.0.0.1:3000`.

📖 **Full guide**: [`docs/SETUP.md`](docs/SETUP.md)

---

## 🎛️ Modes

| Mode | GPU 0 | GPU 1 | Context | Port | Use case |
|---|---|---|---|---|---|
| `rag` | Qwen 3.5 9B | nomic-embed | 16K | 8080 / 8081 | RAG + Kiwix |
| `dev-single` | — | Bonsai 27B | 16K | 8083 | Fast dev |
| `dev-split` | Bonsai ½ | Bonsai ½ | 16K | 8083 | Best quality dev |
| `dev-long` | Bonsai ½ | Bonsai ½ | **128K** | 8083 | Very long context dev |
| `dev-vision` | — | MiniCPM 35B | 256K | 8090 | Vision + speed |
| `dev-strata` | Qwen3.8-Coder 125B (MoE) | same (`GPU=all`) | 128K–256K | 8092 | Expert dev |
| `dev-sante` | — | Ling-3.0 124B | 16K | 8095 | Medical assistant |
| `mixed` | Qwen 3.5 | Bonsai 27B | 16K + 16K | 8080 / 8081 / 8083 | Both at once |

> ⚠️ In the current repo, `dev-split` and `dev-long` start the same `bonsai-split.yml`, set to `--ctx-size 131072` (128K): the "16K" context of `dev-split` is not applied until that file is duplicated/parameterized.

Switch:

```bash
~/ai-server/scripts/switch_mode.sh <mode>
```

Or from the browser with **Janus-Control** (`https://<your-tailnet>/control`, see [`control/`](control/)).

---

## 🏗️ Architecture

```text
┌─────────────────────────────────────────────────────────┐
│                    Open WebUI (port 3000)                │
│                    Unified interface                     │
└──────────┬──────────────────────────────┬───────────────┘
           │                              │
    ┌──────▼──────┐              ┌────────▼────────┐
    │ GPU 0       │              │ GPU 1           │
    │ Qwen 3.5 9B │              │ Bonsai 27B      │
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
```

### Containers

| Container | Compose file | Port | Role |
|---|---|---|---|
| `open-webui` | `open-webui.yml` | 3000 | Single interface (chat, RAG, tools) |
| `llama-server` | `llama-server.yml` | 8080 | Qwen (RAG, chat) |
| `embeddings-server` | `embeddings.yml` | 8081 | nomic-embed-text (RAG) |
| `kiwix-serve` | `kiwix.yml` | 8082 | ZIM library |
| `bonsai-server` | `bonsai-single.yml`, `bonsai-split.yml` | 8083 | Ternary Bonsai 27B |
| `minicpm-server` | `minicpm.yml` (`test-minicpm.yml`: trials) | 8090 | MiniCPM-V 4.7 (vision) |
| `strata-server` | `strata.yml` | 8092 | Qwen3.8-Coder 125B (Strata) |
| `sante-server` | `sante.yml` | 8095 | Ling-3.0 124B (health) |
| `open-terminal` | `open-terminal.yml` | 8000 | Code execution sandbox |
| `mcp-github` | `mcp-github.yml` | 11002 | GitHub MCP connector |
| `janus-control` | `control.yml` | (host network) | Web mode-switch panel |

`mixed.yml` bundles Qwen + Bonsai + embeddings in a single file.

---

## 📁 Repository layout

```text
JanusAI/
├── compose/           # Docker Compose files (one per service / mode) + setup_host.sh
├── scripts/           # Switch, backup, GC, reinit, USB sync
│   └── setup/         # install-prereqs, build-prismml, download-models
├── configs/           # Python tools for Open WebUI (kiwix_tool.py)
├── control/           # Janus-Control: Flask app + Dockerfile
├── bonsai-image/      # Custom Dockerfile for PrismML
├── docs/              # Detailed documentation
│   └── hardware/      # Build photos
├── examples/          # Config templates (.env.example)
├── index.html, sw.js, manifest.webmanifest, img/, icons/   # GitHub Pages site (PWA)
└── JanusAI-FONCTIONS.html   # Visual overview of the features
```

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

### Why Strata rather than Colibri?

On the 125B MoE, Strata reaches ~23 tok/s versus 5–8 for Colibri, which is designed for models > 300B on very little RAM. Details in [`docs/EXPERIMENTS.md`](docs/EXPERIMENTS.md).

### Why Tailscale?

- **Zero open ports** on the router
- **Auto HTTPS** via `tailscale serve`
- **Access from anywhere** (4G, café, office)
- **Free** for personal use

---

## 🔧 Provided scripts

| Script | Purpose |
|---|---|
| `scripts/switch_mode.sh` | Switch between modes (see table above) |
| `scripts/reinit.sh` | State check after reboot (containers, VRAM, Tailscale) |
| `scripts/backup.sh` | Daily local backup (cron 4am), keeps 7 archives |
| `scripts/sync-to-usb.sh` | Sync backups to external SSD |
| `scripts/gc_report.py` | Daily report of indexed files (cron 3am) |
| `scripts/setup/install-prereqs.sh` | System prerequisites (CUDA, Docker…) |
| `scripts/setup/build-prismml.sh` | Build the PrismML fork (`[cuda_arch]`, default 61) |
| `scripts/setup/download-models.sh` | Download the GGUF models |
| `compose/setup_host.sh` | Host-side setup of the `canar-ai-n-the-mine` repo (idempotent, asks for confirmation) |

---

## 📚 Documentation

- [`docs/SETUP.md`](docs/SETUP.md) — Step-by-step install
- [`docs/MEMO.md`](docs/MEMO.md) — Operational cheat-sheet
- [`docs/FEATURES.md`](docs/FEATURES.md) — Full capability overview (12 features)
- [`docs/TOOLS.md`](docs/TOOLS.md) — Open Terminal and GitHub MCP
- [`docs/JOURNAL.md`](docs/JOURNAL.md) — Build log and architecture decisions
- [`docs/CONTEXT.md`](docs/CONTEXT.md) — Full context to paste into a new chat
- [`docs/EXPERIMENTS.md`](docs/EXPERIMENTS.md) — Experiments (Colibri vs Strata)
- [`docs/hardware/`](docs/hardware/) — Hardware photos

> Note: the documentation under `docs/` is written in French.

---

## ⚠️ Known limitations

- **No image generation** (backlog — planned: SDXL Turbo in a dedicated mode)
- **No automatic OCR** (scanned PDFs must be OCR'd upstream with `ocrmypdf`)
- **No Whisper** (audio transcription)
- **No SearXNG** (web search) — deliberately offline

Vision is covered by the `dev-vision` mode (MiniCPM). The missing bricks can be added later.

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

Models (Qwen, Bonsai, MiniCPM, Ling, nomic-embed) and ZIM archives have their own licenses.

---

## 🙏 Credits

- [ggml-org/llama.cpp](https://github.com/ggml-org/llama.cpp) — inference engine
- [PrismML-Eng/llama.cpp](https://github.com/PrismML-Eng/llama.cpp) — fork for Ternary Bonsai
- [Open WebUI](https://github.com/open-webui/open-webui) — interface
- [Kiwix](https://www.kiwix.org/) — offline library
- [Tailscale](https://tailscale.com/) — mesh VPN
