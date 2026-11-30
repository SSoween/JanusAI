# 📓 JanusAI — Journal de Bord & Décisions d'Architecture

Ce document retrace les étapes clés, les choix techniques et les obstacles rencontrés lors de la construction de JanusAI sur un ThinkStation P500 (2x GTX 1070, 64 Go puis 128 Go de RAM).

## 🏗️ Phase 1 : Fondations Matérielles et Système
- **OS** : Linux Mint 22.3 (base Ubuntu 24.04).
- **Stockage** : Séparation stricte entre SSD 1 (OS/Docker) et SSD 2 (`/mnt/ai_data` pour les modèles et bases vectorielles).
- **Pilotes** : Installation de NVIDIA 580.178 et CUDA 13. Validation de l'isolation des GPU via `CUDA_VISIBLE_DEVICES`.
- **Docker** : Installation de Docker CE + NVIDIA Container Toolkit. Création du réseau isolé `ai-net` pour la communication inter-conteneurs.

## 🧠 Phase 2 : Le Socle Applicatif (RAG & Kiwix)
- **Open WebUI** : Déployé sur le port 3000, données persistantes sur SSD 2.
- **Moteur RAG** : Déploiement de `nomic-embed-text` sur le GPU 1. SQLite-vec (via ChromaDB) pour le stockage vectoriel.
- **Kiwix** : Mise en place d'une bibliothèque hors-ligne de 233 Go (Survivor Library). Création d'un Tool Python (`kiwix_tool.py`) pour interroger l'API Kiwix depuis Open WebUI.
- **Piège évité** : Open WebUI persiste sa configuration en base SQLite. Les variables d'environnement ne suffisent pas ; il faut configurer les URLs (`host.docker.internal` vs `llama-server`) manuellement dans l'interface Admin.

## 🚀 Phase 3 : Le Breakthrough — Ternary Bonsai 27B
- **Le défi** : Faire tourner un modèle 27B sur des GPU de 8 Go.
- **La solution** : Utilisation du fork **PrismML** de `llama.cpp` (branche `prism`) supportant le format ternaire (PTQ1_0).
- **Compilation** : Build custom avec `-DGGML_CUDA=ON -DCMAKE_CUDA_ARCHITECTURES=61` (spécifique à l'architecture Pascal).
- **Contexte** : Grâce à la quantification du KV Cache (`--cache-type-k q8_0` ou `q4_0`) et au Flash Attention, atteinte d'un contexte de **128K tokens** en mode `dev-long` (split sur les 2 GPU).
- **Performance** : Stable à ~15-17 tokens/seconde.
- **Bascule** : Création du script `switch_mode.sh` permettant de basculer entre les modes (`rag`, `dev-single`, `dev-split`, `dev-long`, `mixed`, puis `dev-vision`, `dev-strata`, `dev-sante`).

## 🌍 Phase 4 : Accès Distant et Sécurité (Tailscale)
- **VPN maillé** : Installation de Tailscale pour un accès sécurisé depuis iOS, Mac et CF-20.
- **HTTPS automatique** : Utilisation de `tailscale serve` pour proxyfier Open WebUI sans ouvrir de port sur la box.
- **Piège évité (iOS)** : Le cache DNS de Tailscale sur iOS bloque parfois la résolution. Solution : déconnecter/reconnecter le VPN.
- **Piège évité (Linux)** : Bug de `systemd-resolved` sur les machines clientes (CF-20). Solution : forcer le DNS Tailscale via un script `@reboot`.

## 🛠️ Phase 5 : Agentivité (MCP & Terminal)
- **Open Terminal** : Conteneur sandboxé permettant à Bonsai d'exécuter du code, de manipuler des fichiers et de tester ses propres scripts.
- **GitHub MCP** : Serveur MCP connecté via Streamable HTTP. Permet à l'IA de lire/écrire des fichiers et de commiter directement sur le dépôt.
- **Coût du contexte** : Les définitions des outils (surtout GitHub MCP) pèsent ~20 000 tokens. Le mode `dev-long` (128K) est obligatoire pour les utiliser confortablement.

## 🔬 Phase 6 : Explorations et Optimisations
- **MTP (Speculative Decoding)** : Testé avec le modèle PQ2_0-MTP. Gain nul sur l'architecture Pascal (le goulot d'étranglement est la bande passante mémoire). Le modèle PQ2_0 a été conservé car il boucle moins que le PTQ1_0.
- **RAM** : Passage à 128 Go. N'affecte pas l'inférence actuelle (tout tient en VRAM) mais ouvre la porte aux modèles MoE avec offload CPU.
- **Techniques écartées** : DeepInfer (datacenter), P/D Split (pas de NVLink), eGPU AMD (trop complexe), Tesla P40 (bricolage refroidissement).

## 🧪 Phase 7 : Nouveaux modes (Novembre 2026)
- **MiniCPM-V 4.7 35B (MoE)** : mode `dev-vision` (`minicpm.yml`, port 8090, contexte 256K, `--n-cpu-moe 41`). Vision + génération de code rapide.
- **Strata + Qwen3.8 125B (MoE)** : mode `dev-strata` (`strata.yml`, port 8092). Contrairement à l'hypothèse initiale (« 12 Go+ de VRAM requis »), il fonctionne grâce au streaming des experts depuis la RAM (128 Go) : ~23 tok/s. Colibri a été comparé et écarté (voir `EXPERIMENTS.md`).
- **Ling-3.0 124B « Santé »** : modèle médical (`sante.yml`, port 8095, contexte 16K).
- **Janus-Control** : panneau web Flask (`control/`, `control.yml`) pour basculer de mode d'un clic.
- **Qwen 3.5 9B** : remplace Qwen 2.5 7B pour le RAG/chat (annoncé dans les README ; les fichiers `compose/llama-server.yml` et `scripts/setup/download-models.sh` référencent encore Qwen 2.5).

## ✅ État Actuel
- **Stabilité** : Système robuste, sauvegardé (locale + SSD externe), documenté.
- **Performances** : Qwen pour le RAG (rapide), Bonsai 27B pour le dev (128K de contexte), Strata/MiniCPM/Santé pour les usages spécialisés.
- **À corriger** : cas `dev-sante` absent de `scripts/switch_mode.sh` ; migration Qwen 2.5 → 3.5 à reporter dans les compose et le script de téléchargement.
