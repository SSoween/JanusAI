🧠 JanusAI — Serveur IA bi-GPU sur matériel de 2016

**🇬🇧 [Read in English](README.md)**

> Un serveur IA local, offline, multi-modes, qui fait tourner un modèle **27B à 128K de contexte** sur **2 × GTX 1070**.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![CUDA](https://img.shields.io/badge/CUDA-12.0-green.svg)](https://developer.nvidia.com/cuda-toolkit)
[![Docker](https://img.shields.io/badge/Docker-29.x-blue.svg)](https://www.docker.com/)

---

## 🎯 En une phrase

Un serveur IA privé, local, sans cloud, qui propose **4 usages** (RAG documentaire, bibliothèque offline, dev assisté, chat généraliste) accessibles depuis **n'importe quel appareil** (PC, Mac, iPhone) grâce à un VPN maillé Tailscale — le tout sur du matériel d'occasion à ~300 €.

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
| **Chat généraliste** | Qwen 2.5 7B pour les questions quotidiennes |
| **Bascule multi-modes** | Un script qui reconfigure les GPU selon l'usage, en 30 secondes |
| **Accès distant** | Tailscale + HTTPS auto pour accéder depuis iPhone / Mac / autre PC |
| **Outils agent** | Open Terminal (shell sandboxé) et GitHub MCP (repos, commits, PRs) pour un vrai agent autonome |

---

## 🖥️ Matériel testé

### Matériel
- **CPU** : Intel Xeon E5-1650 v3 (6 cœurs / 12 threads)
- **RAM** : 128 Go
- **GPU** : 2 × NVIDIA GTX 1070 (8 Go chacune, 16 Go total)
- **Stockage** : 
  - SSD 1 (512 Go) : OS + binaires
  - SSD 2 (512 Go) : Modèles IA + Bases vectorielles
  - SSD 3 (512 Go) : Archives ZIM (Kiwix) + Modèles lourds (Strata, Santé)
- **OS** : Linux Mint 22.3 (base Ubuntu 24.04)

> Fonctionne probablement sur toute config avec 2 GPU ≥ 8 Go. Retours bienvenus.

---

## 🚀 Quickstart

### Prérequis

- Linux (Debian/Ubuntu/Mint ou dérivé)
- 2 GPU NVIDIA (ou 1 seul pour les modes `rag` et `dev-single`)
- Docker + NVIDIA Container Toolkit
- ~250 Go d'espace disque

### Installation en 6 étapes

# 1. Cloner le dépôt
git clone https://github.com/TON_USER/JanusAI.git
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

Ouvre ensuite http://127.0.0.1:3000.

📖 Guide détaillé : docs/SETUP.md

| Mode | GPU 0 | GPU 1 | Contexte | Usage |
|---|---|---|---|---|
| `rag` | Qwen 2.5 7B | nomic-embed | 16K | RAG + Kiwix |
| `dev-single` | — | Bonsai 27B | 16K | Dev rapide |
| `dev-split` | Bonsai ½ | Bonsai ½ | 16K | Dev qualité max |
| `dev-long` | Bonsai ½ | Bonsai ½ | 128K | Dev très long contexte |
| `dev-vision` | — | MiniCPM 35B | 256K | Vision + Vitesse |
| `dev-strata` | Qwen3.8 (125B) | Qwen3.8 (125B) | 128K | Dev expert (MoE) |
| `dev-sante` | — | Ling-3.0 124B | 16K | Assistant médical |
| `mixed` | Qwen 2.5 | Bonsai 27B | 16K + 16K | Les deux |

Basculer :

~/ai-server/scripts/switch_mode.sh <mode>

🏗️ Architecture
text

┌─────────────────────────────────────────────────────────┐
│                    Open WebUI (port 3000)                │
│                    Interface unifiée                     │
└──────────┬──────────────────────────────┬───────────────┘
           │                              │
    ┌──────▼──────┐              ┌────────▼────────┐
    │ GPU 0       │              │ GPU 1           │
    │ Qwen 2.5 7B │              │ Bonsai 27B      │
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

📁 Structure du dépôt
text

JanusAI/
├── compose/           # Fichiers Docker Compose
├── scripts/           # Bascule, backup, GC, reinit
├── configs/           # Tools Python pour Open WebUI
├── docs/              # Documentation détaillée
├── bonsai-image/      # Dockerfile custom pour PrismML
└── examples/          # Templates de config

🎯 Choix techniques notables
Pourquoi Ternary Bonsai 27B ?

    Modèle 27B quantifié en 1,75 bit/poids (technique ternaire)

    Tient dans ~6 Go de VRAM

    Supporte 128K de contexte avec KV cache quantifié

    Basé sur Qwen3 — excellent en français et en code

Nécessite le fork PrismML de llama.cpp (branche prism).
Pourquoi 2 GPU séparés ?

    GPU 0 : LLM principal (Qwen ou Bonsai selon le mode)

    GPU 1 : embeddings (RAG) OU second GPU pour Bonsai split

L'isolation via CUDA_VISIBLE_DEVICES et --tensor-split permet d'utiliser chaque carte pour un rôle précis, sans chevauchement.
Pourquoi Tailscale ?

    Zéro port ouvert sur la box

    HTTPS automatique via tailscale serve

    Accès depuis n'importe où (4G, café, bureau)

    Gratuit pour usage personnel

🔧 Scripts fournis
Script	Rôle
switch_mode.sh	Bascule entre les 5 modes
reinit.sh	Vérifie l'état après un reboot
backup.sh	Sauvegarde locale quotidienne (cron 4h)
sync-to-usb.sh	Sync des backups vers SSD externe
gc_report.py	Rapport quotidien des fichiers indexés (cron 3h)
📚 Documentation

    docs/SETUP.md — Installation pas à pas

    docs/ARCHITECTURE.md — Décisions techniques

    docs/TROUBLESHOOTING.md — Erreurs courantes

    docs/MEMO.md — Aide-mémoire opérationnel

    docs/FEATURES.md — Vue complète des capacités

⚠️ Limitations connues

    Pas de génération d'images (backlog — prévu : SDXL Turbo en mode dédié)

    Pas d'OCR automatique (les PDFs scannés doivent être OCRisés en amont avec ocrmypdf)

    Pas de VLM (analyse d'images)

    Pas de Whisper (transcription audio)

    Pas de SearXNG (recherche web) — volontairement offline

Ces briques peuvent être ajoutées, voir docs/ROADMAP.md.
🤝 Contribuer

Les retours d'expérience sur d'autres configs matérielles sont les bienvenus :

    Ça marche sur 2 × GTX 1080 ?

    Sur une seule RTX 3090 ?

    Sur AMD avec ROCm ?

Ouvre une issue avec ta config et tes résultats.
📄 Licence

MIT — voir LICENSE.

Les modèles (Qwen, Bonsai, nomic-embed) et les ZIM ont leurs propres licences.
🙏 Remerciements

    ggml-org/llama.cpp — moteur d'inférence

    PrismML-Eng/llama.cpp — fork pour Ternary Bonsai

    Open WebUI — interface

    Kiwix — bibliothèque offline

    Tailscale — VPN maillé
