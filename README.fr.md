# 🧠 JanusAI — Serveur IA bi-GPU sur matériel de 2016

**🇬🇧 [Read in English](README.md)** · **🌐 [Site visuel](https://ssoween.github.io/JanusAI/)**

> Un serveur IA local, offline, multi-modes, qui fait tourner un modèle **27B à 128K de contexte** sur **2 × GTX 1070**.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![CUDA](https://img.shields.io/badge/CUDA-12.0-green.svg)](https://developer.nvidia.com/cuda-toolkit)
[![Docker](https://img.shields.io/badge/Docker-29.x-blue.svg)](https://www.docker.com/)

---

## 🎯 En une phrase

Un serveur IA privé, local, sans cloud, qui propose **6 usages** (RAG documentaire, bibliothèque offline, dev assisté, vision, assistant médical, chat généraliste) accessibles depuis **n'importe quel appareil** (PC, Mac, iPhone) grâce à un VPN maillé Tailscale — le tout sur du matériel d'occasion à ~300 €.

> **Pourquoi « JanusAI » ?**
> Janus est le dieu romain aux **deux visages** — un qui regarde le passé, un qui regarde l'avenir.
> Métaphore parfaite pour cette architecture **bi-GPU** : un GPU pour le RAG/documentaire (mémoire),
> un GPU pour le dev/génération (création), et un seul esprit qui orchestre les deux.

---

## ✨ Ce que ça fait

| Fonction | Description |
|---|---|
| **RAG documentaire** | Upload tes PDFs/TXT/MDs, pose des questions dessus, l'IA répond en citant ses sources |
| **Bibliothèque hors-ligne** | Kiwix sert une archive ZIM (Wikipédia, Survivor Library, Stack Overflow…) |
| **Dev assisté** | Ternary Bonsai 27B (quantifié en 1,75 bit/poids) pour générer, expliquer, refactoriser du code |
| **Dev expert (MoE)** | Qwen3.8-Coder 125B via le moteur Strata, avec décodage spéculatif (MTP) |
| **Vision** | MiniCPM-V 4.7 35B (contexte 256K) pour analyser des images |
| **Assistant médical** | Ling-3.0 124B (variante « Santé ») |
| **Chat généraliste** | Qwen 3.5 9B pour les questions quotidiennes |
| **Bascule multi-modes** | Un script (ou un panneau web) qui reconfigure les GPU selon l'usage, en 30 secondes |
| **Panneau de contrôle** | Janus-Control : interface Flask pour changer de mode d'un clic, depuis un iPhone par exemple |
| **Accès distant** | Tailscale + HTTPS auto pour accéder depuis iPhone / Mac / autre PC |
| **Outils agent** | Open Terminal (shell sandboxé) et GitHub MCP (repos, commits, PRs) pour un vrai agent autonome |

---

## 🖥️ Matériel testé

- **Serveur** : Lenovo ThinkStation P500
- **CPU** : Intel Xeon E5-1650 v3 (6 cœurs / 12 threads)
- **RAM** : 128 Go
- **GPU** : 2 × NVIDIA GTX 1070 (8 Go chacune, 16 Go total)
- **Stockage** :
  - SSD 1 (512 Go) : OS + binaires
  - SSD 2 (512 Go) : modèles IA + bases vectorielles
  - SSD 3 (512 Go) : archives ZIM (Kiwix) + modèles lourds (Strata, Santé)
- **OS** : Linux Mint 22.3 (base Ubuntu 24.04)

> Fonctionne probablement sur toute config avec 2 GPU ≥ 8 Go. Retours bienvenus.
> Photos du montage : [`docs/hardware/`](docs/hardware/).

---

## 🚀 Quickstart

### Prérequis

- Linux (Debian/Ubuntu/Mint ou dérivé)
- 2 GPU NVIDIA (ou 1 seul pour les modes `rag` et `dev-single`)
- Docker + NVIDIA Container Toolkit
- ~250 Go d'espace disque

### Installation en 6 étapes

```bash
# 1. Cloner le dépôt
git clone https://github.com/SSoween/JanusAI.git
cd JanusAI

# 2. Adapter les variables (IPs, chemins, tailnet)
cp examples/.env.example .env
nano .env

# 3. Installer les prérequis système (CUDA toolkit, Docker, PrismML)
bash scripts/setup/install-prereqs.sh

# 4. Compiler le fork PrismML (obligatoire pour Ternary Bonsai)
bash scripts/setup/build-prismml.sh

# 5. Télécharger les modèles
bash scripts/setup/download-models.sh

# 6. Démarrer en mode RAG
~/ai-server/scripts/switch_mode.sh rag
```

Ouvre ensuite `http://127.0.0.1:3000`.

📖 **Guide détaillé** : [`docs/SETUP.md`](docs/SETUP.md)

---

## 🎛️ Modes

| Mode | GPU 0 | GPU 1 | Contexte | Port | Usage |
|---|---|---|---|---|---|
| `rag` | Qwen 3.5 9B | nomic-embed | 16K | 8080 / 8081 | RAG + Kiwix |
| `dev-single` | — | Bonsai 27B | 16K | 8083 | Dev rapide |
| `dev-split` | Bonsai ½ | Bonsai ½ | 16K | 8083 | Dev qualité max |
| `dev-long` | Bonsai ½ | Bonsai ½ | **128K** | 8083 | Dev très long contexte |
| `dev-vision` | — | MiniCPM 35B | 256K | 8090 | Vision + vitesse |
| `dev-strata` | Qwen3.8-Coder 125B (MoE) | idem (`GPU=all`) | 128K–256K | 8092 | Dev expert |
| `dev-sante` | — | Ling-3.0 124B | 16K | 8095 | Assistant médical |
| `mixed` | Qwen 3.5 | Bonsai 27B | 16K + 16K | 8080 / 8081 / 8083 | Les deux à la fois |

> ⚠️ Dans le dépôt actuel, `dev-split` et `dev-long` lancent le même `bonsai-split.yml`, configuré en `--ctx-size 131072` (128K) : le contexte « 16K » de `dev-split` n'est donc pas appliqué tant que ce fichier n'est pas dupliqué/paramétré.

Basculer :

```bash
~/ai-server/scripts/switch_mode.sh <mode>
```

Ou depuis le navigateur via **Janus-Control** (`https://<ton-tailnet>/control`, voir [`control/`](control/)).

---

## 🏗️ Architecture

```text
┌─────────────────────────────────────────────────────────┐
│                    Open WebUI (port 3000)                │
│                    Interface unifiée                     │
└──────────┬──────────────────────────────┬───────────────┘
           │                              │
    ┌──────▼──────┐              ┌────────▼────────┐
    │ GPU 0       │              │ GPU 1           │
    │ Qwen 3.5 9B │              │ Bonsai 27B      │
    │             │              │ nomic-embed     │
    └─────────────┘              └─────────────────┘
           │                              │
    ┌──────▼──────────────────────────────▼───────┐
    │              Réseau Docker `ai-net`          │
    └──────┬───────────────────────┬───────────────┘
           │                       │
    ┌──────▼──────┐         ┌──────▼──────┐
    │  Kiwix      │         │  Tailscale  │
    │  233 Go ZIM │         │  Accès      │
    │             │         │  distant    │
    └─────────────┘         └─────────────┘
```

### Conteneurs

| Conteneur | Fichier compose | Port | Rôle |
|---|---|---|---|
| `open-webui` | `open-webui.yml` | 3000 | Interface unique (chat, RAG, tools) |
| `llama-server` | `llama-server.yml` | 8080 | Qwen (RAG, chat) |
| `embeddings-server` | `embeddings.yml` | 8081 | nomic-embed-text (RAG) |
| `kiwix-serve` | `kiwix.yml` | 8082 | Bibliothèque ZIM |
| `bonsai-server` | `bonsai-single.yml`, `bonsai-split.yml` | 8083 | Ternary Bonsai 27B |
| `minicpm-server` | `minicpm.yml` (`test-minicpm.yml` : essais) | 8090 | MiniCPM-V 4.7 (vision) |
| `strata-server` | `strata.yml` | 8092 | Qwen3.8-Coder 125B (Strata) |
| `sante-server` | `sante.yml` | 8095 | Ling-3.0 124B (santé) |
| `open-terminal` | `open-terminal.yml` | 8000 | Sandbox d'exécution de code |
| `mcp-github` | `mcp-github.yml` | 11002 | Connecteur GitHub MCP |
| `janus-control` | `control.yml` | (réseau hôte) | Panneau de bascule web |

`mixed.yml` regroupe Qwen + Bonsai + embeddings dans un seul fichier.

---

## 📁 Structure du dépôt

```text
JanusAI/
├── compose/           # Fichiers Docker Compose (un par service / mode) + setup_host.sh
├── scripts/           # Bascule, backup, GC, reinit, sync USB
│   └── setup/         # install-prereqs, build-prismml, download-models
├── configs/           # Tools Python pour Open WebUI (kiwix_tool.py)
├── control/           # Janus-Control : app Flask + Dockerfile
├── bonsai-image/      # Dockerfile custom pour PrismML
├── docs/              # Documentation détaillée
│   └── hardware/      # Photos du montage
├── examples/          # Templates de config (.env.example)
├── index.html, sw.js, manifest.webmanifest, img/, icons/   # Site GitHub Pages (PWA)
└── JanusAI-FONCTIONS.html   # Présentation visuelle des fonctions
```

---

## 🎯 Choix techniques notables

### Pourquoi Ternary Bonsai 27B ?

- Modèle **27B** quantifié en **1,75 bit/poids** (technique ternaire)
- Tient dans **~6 Go** de VRAM
- Supporte **128K de contexte** avec KV cache quantifié
- Basé sur Qwen3 — excellent en français et en code

**Nécessite le [fork PrismML de llama.cpp](https://github.com/PrismML-Eng/llama.cpp)** (branche `prism`).

### Pourquoi 2 GPU séparés ?

- **GPU 0** : LLM principal (Qwen ou Bonsai selon le mode)
- **GPU 1** : embeddings (RAG) OU second GPU pour Bonsai split

L'isolation via `CUDA_VISIBLE_DEVICES` et `--tensor-split` permet d'utiliser chaque carte pour un rôle précis, sans chevauchement.

### Pourquoi Strata plutôt que Colibri ?

Pour le 125B MoE, Strata atteint ~23 tok/s contre 5–8 pour Colibri, pensé pour des modèles > 300B sur très peu de RAM. Détails dans [`docs/EXPERIMENTS.md`](docs/EXPERIMENTS.md).

### Pourquoi Tailscale ?

- **Zéro port ouvert** sur la box
- **HTTPS automatique** via `tailscale serve`
- **Accès depuis n'importe où** (4G, café, bureau)
- **Gratuit** pour usage personnel

---

## 🔧 Scripts fournis

| Script | Rôle |
|---|---|
| `scripts/switch_mode.sh` | Bascule entre les modes (voir tableau ci-dessus) |
| `scripts/reinit.sh` | Vérifie l'état après un reboot (conteneurs, VRAM, Tailscale) |
| `scripts/backup.sh` | Sauvegarde locale quotidienne (cron 4h), rotation de 7 archives |
| `scripts/sync-to-usb.sh` | Sync des backups vers SSD externe |
| `scripts/gc_report.py` | Rapport quotidien des fichiers indexés (cron 3h) |
| `scripts/setup/install-prereqs.sh` | Prérequis système (CUDA, Docker…) |
| `scripts/setup/build-prismml.sh` | Compilation du fork PrismML (`[cuda_arch]`, 61 par défaut) |
| `scripts/setup/download-models.sh` | Téléchargement des modèles GGUF |
| `compose/setup_host.sh` | Installation côté hôte du dépôt `canar-ai-n-the-mine` (idempotent, demande confirmation) |

---

## 📚 Documentation

- [`docs/SETUP.md`](docs/SETUP.md) — Installation pas à pas
- [`docs/MEMO.md`](docs/MEMO.md) — Aide-mémoire opérationnel
- [`docs/FEATURES.md`](docs/FEATURES.md) — Vue complète des capacités (12 fonctions)
- [`docs/TOOLS.md`](docs/TOOLS.md) — Open Terminal et GitHub MCP
- [`docs/JOURNAL.md`](docs/JOURNAL.md) — Journal de bord et décisions d'architecture
- [`docs/CONTEXT.md`](docs/CONTEXT.md) — Contexte complet à coller dans un nouveau chat
- [`docs/EXPERIMENTS.md`](docs/EXPERIMENTS.md) — Expériences (Colibri vs Strata)
- [`docs/hardware/`](docs/hardware/) — Photos du matériel

---

## ⚠️ Limitations connues

- **Pas de génération d'images** (backlog — prévu : SDXL Turbo en mode dédié)
- **Pas d'OCR automatique** (les PDFs scannés doivent être OCRisés en amont avec `ocrmypdf`)
- **Pas de Whisper** (transcription audio)
- **Pas de SearXNG** (recherche web) — volontairement offline

La vision est couverte par le mode `dev-vision` (MiniCPM). Ces briques manquantes peuvent être ajoutées plus tard.

---

## 🤝 Contribuer

Les retours d'expérience sur d'autres configs matérielles sont les bienvenus :

- Ça marche sur 2 × GTX 1080 ?
- Sur une seule RTX 3090 ?
- Sur AMD avec ROCm ?

Ouvre une issue avec ta config et tes résultats.

---

## 📄 Licence

MIT — voir [LICENSE](LICENSE).

Les modèles (Qwen, Bonsai, MiniCPM, Ling, nomic-embed) et les ZIM ont leurs propres licences.

---

## 🙏 Remerciements

- [ggml-org/llama.cpp](https://github.com/ggml-org/llama.cpp) — moteur d'inférence
- [PrismML-Eng/llama.cpp](https://github.com/PrismML-Eng/llama.cpp) — fork pour Ternary Bonsai
- [Open WebUI](https://github.com/open-webui/open-webui) — interface
- [Kiwix](https://www.kiwix.org/) — bibliothèque offline
- [Tailscale](https://tailscale.com/) — VPN maillé
