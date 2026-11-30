# 🧠 JanusAI — Contexte Complet pour Nouveau Chat

> Ce document contient le contexte nécessaire pour reprendre le projet JanusAI sans perte d'information. Colle-le en début de nouveau chat pour que l'assistant soit immédiatement à jour. Garde-le à jour à chaque grande étape : c'est ta « mémoire externe ».

## 1. Matériel & Système
- **Serveur** : Lenovo ThinkStation P500 (Xeon E5-1650 v3, 6c/12t)
- **RAM** : 128 Go (64 Go d'origine + 64 Go ajoutés)
- **GPU** : 2x NVIDIA GTX 1070 (8 Go chacune, Pascal, compute 6.1)
- **OS** : Linux Mint 22.3 (base Ubuntu 24.04)
- **Stockage** :
  - SSD 1 (512 Go) : `/` (OS, Docker, binaires)
  - SSD 2 (512 Go) : `/mnt/ai_data` (modèles, vector DB, sauvegardes)
  - SSD 3 (512 Go) : archives ZIM (Kiwix) + modèles lourds (Strata, Santé)
- **Accès distant** : Tailscale (IP et domaine du tailnet : voir `tailscale ip` / `tailscale status`)
- **Docker** : réseau `ai-net` (external), utilisé par tous les conteneurs.

## 2. Architecture Applicative
### Conteneurs Docker (réseau `ai-net`)
| Conteneur | Image | Port | Rôle |
|-----------|-------|------|------|
| `open-webui` | `ghcr.io/open-webui/open-webui:main` | 3000 | Interface unique (chat, RAG, tools) |
| `llama-server` | `ghcr.io/ggml-org/llama.cpp:server-cuda` | 8080 | Qwen (RAG, chat) |
| `embeddings-server` | `ghcr.io/ggml-org/llama.cpp:server-cuda` | 8081 | nomic-embed-text (RAG) |
| `kiwix-serve` | `ghcr.io/kiwix/kiwix-serve:latest` | 8082 | Bibliothèque ZIM (Survivor Library 233 Go) |
| `bonsai-server` | `bonsai-server:local` (custom) | 8083 | Ternary Bonsai 27B (dev) |
| `minicpm-server` | `bonsai-server:local` | 8090 | MiniCPM-V 4.7 35B (vision) |
| `strata-server` | `ghcr.io/niko1221/strata:0.2.7-cuda12` | 8092 | Qwen3.8-Coder 125B (Strata) |
| `sante-server` | `bonsai-server:local` | 8095 | Ling-3.0 124B Santé |
| `open-terminal` | `ghcr.io/open-webui/open-terminal:latest` | 8000 | Sandbox pour exécution de code |
| `mcp-github` | `ghcr.io/github/github-mcp-server:latest` | 11002 | Connecteur GitHub MCP |
| `janus-control` | build local (`control/`) | réseau hôte | Panneau web de bascule de modes |

### Modèles (dans `/mnt/ai_data/models/` sauf mention)
- `qwen2.5-7b-instruct.Q4_K_M.gguf` (~4,4 Go) → référencé par `llama-server.yml` (le README annonce Qwen 3.5 9B : migration à reporter dans le compose)
- `Ternary-Bonsai-2-27B-PTQ1_0.gguf` (~5,9 Go) → Bonsai 27B (`bonsai-single.yml`)
- `Bonsai-2-27B-PQ2_0-MTP.gguf` (~7,2 Go) → Bonsai 27B, plus stable (`bonsai-split.yml`)
- `nomic-embed-text-v1.5.Q8_0.gguf` (~140 Mo) → embeddings
- `MiniCPM-V-4_7-35B-A3B-Q4_K_M.gguf` (~20 Go) + `mmproj-MiniCPM-V-4.7-35B-A3B-F16.gguf` (~800 Mo)
- `Ling-3.0-flash-Sante-AD-Q6_K-0000x-of-00003.gguf` → assistant santé
- Modèles Strata (variante `IQ1_M`) dans `/mnt/ai_ext/models/strata`

### Scripts (`~/ai-server/scripts/`)
- `switch_mode.sh <mode>` : bascule entre les modes (voir §3).
- `reinit.sh` : vérifie l'état après un reboot.
- `backup.sh` : sauvegarde locale quotidienne (cron 4h).
- `sync-to-usb.sh` : sync vers SSD externe (IALOCALESAV).
- `gc_report.py` : rapport quotidien des fichiers indexés (cron 3h).
- `setup/` : `install-prereqs.sh`, `build-prismml.sh`, `download-models.sh`.

## 3. Les Modes de Fonctionnement
Script : `~/ai-server/scripts/switch_mode.sh <mode>` (ou panneau Janus-Control).

| Mode | GPU 0 | GPU 1 | Contexte | Usage |
|------|-------|-------|----------|-------|
| `rag` | Qwen | nomic-embed | 16K | RAG, Kiwix |
| `dev-single` | — | Bonsai 27B | 16K | Dev rapide |
| `dev-split` | Bonsai ½ | Bonsai ½ | 16K annoncé (131072 dans `bonsai-split.yml`) | Dev qualité max |
| `dev-long` | Bonsai ½ | Bonsai ½ | **128K** | Dev contexte long |
| `dev-vision` | — | MiniCPM 35B | 256K | Vision + vitesse |
| `dev-strata` | Qwen3.8 125B | Qwen3.8 125B | 128K–256K | Dev expert (MoE) |
| `dev-sante` | — | Ling-3.0 124B | 16K | Assistant médical (cas absent de `switch_mode.sh`) |
| `mixed` | Qwen | Bonsai 27B | 16K + 16K | Les deux |

## 4. Configuration Clé d'Open WebUI
- **URL** : `http://127.0.0.1:3000` (local) ou `https://<machine>.<tailnet>.ts.net` (distant).
- **Authentification** : `WEBUI_AUTH=False` (pas de mot de passe, Tailscale protège l'accès).
- **Modèles configurés** : Qwen (via `llama-server:8080`) et `bonsai` (via `bonsai-server:8083`).
- **Embeddings RAG** : moteur OpenAI, URL `http://embeddings-server:8081/v1`, modèle `nomic-embed-text`.
- **Tools activés** : Open Terminal (`http://open-terminal:8000`), GitHub MCP (`http://mcp-github:8080/mcp`).
- **Base vectorielle** : ChromaDB (intégré, stocké dans `/mnt/ai_data/open-webui/`).

## 5. Accès et URLs
| Depuis | URL |
|--------|-----|
| P500 local | `http://127.0.0.1:3000` |
| Mac / iPhone / CF-20 | `https://<machine>.<tailnet>.ts.net` |
| Panneau de contrôle | `https://<machine>.<tailnet>.ts.net/control` |
| Kiwix local | `http://127.0.0.1:8082` |

## 6. État Actuel des Tests (Novembre 2026)
- **Bonsai PTQ1_0** : boucles fréquentes, vitesse ~15-17 t/s en dev-long.
- **Bonsai PQ2_0-MTP** : adopté dans `bonsai-split.yml`, boucles réduites.
- **MTP (Speculative Decoding) sur Bonsai** : gain nul sur Pascal.
- **MiniCPM-V 4.7 35B** : opérationnel (`dev-vision`, `--n-cpu-moe 41`, ~28 t/s, 256K).
- **Strata + Qwen3.8 125B** : opérationnel (`dev-strata`), ~23 t/s. Colibri testé et écarté (5-8 t/s), voir `EXPERIMENTS.md`.
- **Ling-3.0 124B Santé** : ajouté (`sante.yml`).
- **Brave Search** : intégré comme moteur de recherche web (`brave_llm_context` recommandé).

## 7. Décisions d'Architecture Importantes
- **Pas de SearXNG** : choix de garder le système offline par défaut. Brave Search API (gratuit, 2000 req/mois) pour la recherche web sporadique.
- **Strata retenu** (initialement écarté) : fonctionne sur Pascal grâce au streaming des experts depuis la RAM (128 Go) ; modèle unique (Qwen3.8), donc mode dédié `dev-strata`.
- **Pas de DeepInfer** : conçu pour datacenter, incompatible avec GTX 1070.
- **Pas de P/D Split** : pas de NVLink, transfert KV cache trop lent via PCIe.
- **Pas d'eGPU AMD / Tesla P40** : complexité matérielle et logicielle trop élevée.
- **Fallback** : si `dev-long` est trop lent, utiliser `dev-single` (16K, plus rapide).

## 8. Commandes Utiles
```bash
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
```

## 9. Pièges Connus et Solutions
- **Boucles de Bonsai** : mettre à jour le `.gguf` et appliquer `temperature=1.0`, `top_p=0.95`, `presence_penalty=1.5`, `min_p=0.0` dans Open WebUI.
- **Cache DNS iOS** : si « server can't be found », déconnecter/reconnecter le VPN Tailscale.
- **Docker cache** : après modification d'un compose, faire `docker rm -f <conteneur>` avant `docker compose up -d`.
- **Contexte 20K+** : les tools MCP pèsent lourd. Désactiver GitHub/Terminal quand ils ne sont pas nécessaires, ou filtrer les fonctions dans Admin Settings.

## 10. Dépôt GitHub
- **URL** : https://github.com/SSoween/JanusAI (branche `main`)
- **Contenu** : `README.md` (EN), `README.fr.md` (FR), `docs/`, `compose/`, `scripts/`, `configs/`, `control/`, `examples/`, `bonsai-image/`.

## 11. Backlog (À Faire)
- [ ] Ajouter le cas `dev-sante` dans `scripts/switch_mode.sh` (et dans `status`).
- [ ] Migrer Qwen 2.5 → Qwen 3.5 dans `compose/llama-server.yml`, `mixed.yml` et `download-models.sh`.
- [ ] Clarifier `dev-split` (16K) vs `dev-long` (128K) : même `bonsai-split.yml` aujourd'hui.
- [ ] Sortir les clés en dur des compose (`open-terminal.yml`, `strata.yml`) vers `.env`.
- [ ] Traduire les docs en anglais.
- [ ] Ajouter des screenshots.
- [ ] (Optionnel) Tester MiniCPM-V 1B sur CF-20/GOLE Pro 2.
- [ ] (Optionnel) Open Computer Use (Phase 2).
