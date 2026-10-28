# 🧠 JanusAI — Contexte Complet pour Nouveau Chat

> Ce document contient tout le contexte nécessaire pour reprendre le projet JanusAI sans perte d'information. Colle-le en début de nouveau chat pour que l'assistant soit immédiatement à jour.

## 1. Matériel & Système
- **Serveur** : Lenovo ThinkStation P500 (Xeon E5-1650 v3, 6c/12t)
- **RAM** : 128 Go (64 Go d'origine + 64 Go ajoutés)
- **GPU** : 2x NVIDIA GTX 1070 (8 Go chacune, Pascal, compute 6.1)
- **OS** : Linux Mint 22.3 (base Ubuntu 24.04)
- **Stockage** : 
  - SSD 1 (512 Go) : `/` (OS, Docker, binaires)
  - SSD 2 (512 Go) : `/mnt/ai_data` (modèles, vector DB, ZIM, sauvegardes)
- **Accès distant** : Tailscale (IP `100.x.y.z`, domaine `<machine>.<tailnet>.ts.net`)
- **Docker** : réseau `ai-net` (external), utilisé par tous les conteneurs.

## 2. Architecture Applicative
### Conteneurs Docker (réseau `ai-net`)
| Conteneur | Image | Port | Rôle |
|-----------|-------|------|------|
| `open-webui` | `ghcr.io/open-webui/open-webui:main` | 3000 | Interface unique (chat, RAG, tools) |
| `llama-server` | `ghcr.io/ggml-org/llama.cpp:server-cuda` | 8080 | Qwen 2.5 7B (RAG, chat) |
| `embeddings-server` | `ghcr.io/ggml-org/llama.cpp:server-cuda` | 8081 | nomic-embed-text (RAG) |
| `bonsai-server` | `bonsai-server:local` (custom) | 8083 | Ternary Bonsai 27B (dev) |
| `kiwix-serve` | `ghcr.io/kiwix/kiwix-serve:latest` | 8082 | Bibliothèque ZIM (Survivor Library 233 Go) |
| `open-terminal` | `ghcr.io/open-webui/open-terminal:latest` | 8000 | Sandbox pour exécution de code |
| `mcp-github` | `ghcr.io/github/github-mcp-server:latest` | 11002 | Connecteur GitHub MCP |

### Modèles (dans `/mnt/ai_data/models/`)
- `qwen2.5-7b-instruct.Q4_K_M.gguf` (~4,4 Go) → Qwen 2.5 7B
- `Ternary-Bonsai-2-27B-PTQ1_0.gguf` (~5,9 Go) → Bonsai 27B (ancien)
- `Bonsai-2-27B-PQ2_0-MTP.gguf` (~7,2 Go) → Bonsai 27B (nouveau, plus stable)
- `nomic-embed-text-v1.5.Q8_0.gguf` (~140 Mo) → embeddings
- `MiniCPM-V-4_7-35B-A3B-Q4_K_M.gguf` (~20 Go, à télécharger)
- `mmproj-MiniCPM-V-4.7-35B-A3B-F16.gguf` (~800 Mo, à télécharger)

### Scripts (`~/ai-server/scripts/`)
- `switch_mode.sh <mode>` : bascule entre les modes (voir §3).
- `reinit.sh` : vérifie l'état après un reboot.
- `backup.sh` : sauvegarde locale quotidienne (cron 4h).
- `sync-to-usb.sh` : sync vers SSD externe (IALOCALESAV).
- `gc_report.py` : rapport quotidien des fichiers indexés (cron 3h).

## 3. Les Modes de Fonctionnement
Script : `~/ai-server/scripts/switch_mode.sh <mode>`

| Mode | GPU 0 | GPU 1 | Contexte | Usage |
|------|-------|-------|----------|-------|
| `rag` | Qwen 2.5 7B | nomic-embed | 16K | RAG, Kiwix |
| `dev-single` | — | Bonsai 27B | 16K | Dev rapide |
| `dev-split` | Bonsai ½ | Bonsai ½ | 16K | Dev qualité max |
| `dev-long` | Bonsai ½ | Bonsai ½ | **128K** | Dev contexte long |
| `mixed` | Qwen 2.5 | Bonsai 27B | 16K + 16K | Les deux |

## 4. Configuration Clé d'Open WebUI
- **URL** : `http://127.0.0.1:3000` (local) ou `https://<machine>.<tailnet>.ts.net` (distant).
- **Authentification** : `WEBUI_AUTH=False` (pas de mot de passe, Tailscale protège l'accès).
- **Modèles configurés** : `qwen2.5` (via `llama-server:8080`) et `bonsai` (via `bonsai-server:8083`).
- **Embeddings RAG** : moteur OpenAI, URL `http://embeddings-server:8081/v1`, modèle `nomic-embed-text`.
- **Tools activés** : Open Terminal (`http://open-terminal:8000`), GitHub MCP (`http://mcp-github:8080/mcp`).
- **Base vectorielle** : ChromaDB (intégré, stocké dans `/mnt/ai_data/open-webui/`).

## 5. Accès et URLs
| Depuis | URL |
|--------|-----|
| P500 local | `http://127.0.0.1:3000` |
| Mac / iPhone / CF-20 | `https://<machine>.<tailnet>.ts.net` |
| IP Tailscale | `100.x.y.z` |
| Kiwix local | `http://127.0.0.1:8082` |

## 6. État Actuel des Tests (Octobre 2026)
- **Bonsai PTQ1_0** : boucles fréquentes, vitesse ~15-17 t/s en dev-long.
- **Bonsai PQ2_0-MTP** : chargé, vitesse similaire, boucles réduites (test en cours).
- **MTP (Speculative Decoding)** : testé, gain nul sur Pascal. Abandonné.
- **MiniCPM-V 4.7 35B** : en cours de téléchargement. Objectif : tester `--n-cpu-moe 41` pour voir si plus rapide et moins boucleur.
- **Strata + Qwen3.8-Flash-Next** : en attente. Nécessite compilation et test isolé.
- **Brave Search** : intégré comme moteur de recherche web (`brave_llm_context` recommandé).

## 7. Décisions d'Architecture Importantes
- **Pas de SearXNG** : choix de garder le système offline par défaut. Brave Search API (gratuit, 2000 req/mois) pour la recherche web sporadique.
- **Pas de Strata** : incompatible avec Pascal (8 Go VRAM < 12 Go min), modèle unique (Qwen3.8) qui ne supporte pas Bonsai/Qwen2.5.
- **Pas de DeepInfer** : conçu pour datacenter, incompatible avec GTX 1070.
- **Pas de P/D Split** : pas de NVLink, transfert KV cache trop lent via PCIe.
- **Pas d'eGPU AMD / Tesla P40** : complexité matérielle et logicielle trop élevée.
- **Fallback** : si `dev-long` est trop lent, utiliser `dev-split` (16K, plus rapide).

## 8. Commandes Utiles
# Bascule de mode
~/ai-server/scripts/switch_mode.sh <mode>

# Voir l'état
~/ai-server/scripts/switch_mode.sh status

# Logs d'un conteneur
docker logs --tail 30 <conteneur>

# Voir la VRAM
nvidia-smi

# Tester un modèle
curl -s http://127.0.0.1:8083/v1/models | grep -o '"id":"[^"]*"'

# Redémarrer Open WebUI
cd ~/ai-server/compose
docker compose -f open-webui.yml up -d --force-recreate

# Vérifier Tailscale serve
sudo tailscale serve status

9. Pièges Connus et Solutions
Boucles de Bonsai : mettre à jour le .gguf et appliquer temperature=1.0, top_p=0.95, presence_penalty=1.5, min_p=0.0 dans Open WebUI.

Cache DNS iOS : si "server can't be found", déconnecter/reconnecter le VPN Tailscale.

Docker cache : après modification d'un compose, faire docker rm -f <conteneur> avant docker compose up -d.

Contexte 20K+ : les tools MCP pèsent lourd. Désactiver GitHub/Terminal quand ils ne sont pas nécessaires, ou filtrer les fonctions dans Admin Settings.

10. Dépôt GitHub
URL : https://github.com/SSoween/JanusAI

Branche : main

Fichiers : README.md (EN), README.fr.md (FR), docs/, compose/, scripts/, configs/, examples/, bonsai-image/.

Dernier commit : docs: add tools section to FEATURES (ecc7955).

11. Backlog (À Faire)
□ Télécharger et tester MiniCPM-V 4.7 35B avec --n-cpu-moe.
□ Tester Strata + Qwen3.8 (Coder IQ1_M si possible).
□ Mettre à jour docs/ROADMAP.md (référencé mais absent).
□ Traduire les docs en anglais.
□ Ajouter des screenshots.
□ (Optionnel) Tester MiniCPM-V 1B sur CF-20/GOLE Pro 2.
□ (Optionnel) Open Computer Use (Phase 2).


---

Ce document est **beaucoup plus complet**. Il contient tout ce qu'un LLM a besoin de savoir pour reprendre le projet sans poser de questions. Tu peux le coller en début de nouveau chat, et je serai immédiatement opérationnel (ou n'importe quel autre assistant).

**Conseil** : garde-le dans un fichier `CONTEXT.md` sur ton P500, et mets-le à jour à chaque grande étape. C'est ta "mémoire externe". 🧠
