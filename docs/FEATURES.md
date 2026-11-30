🧠 SERVEUR IA LOCAL — P500 — FONCTIONS & OPÉRATIONS

    Vue d'ensemble de tout ce que la solution permet de faire.
    Document de référence — à consulter pour découvrir / redécouvrir les capacités.

🏗️ ARCHITECTURE GÉNÉRALE
Matériel

    Lenovo ThinkStation P500 — Xeon E5-1650 v3 (6c/12t)

    128 Go de RAM (64 Go d'origine + 64 Go ajoutés)

    2 × NVIDIA GTX 1070 (8 Go chacune, 16 Go VRAM totale)

    SSD 1 (512 Go) : OS + binaires + Docker

    SSD 2 (512 Go) : modèles, bases vectorielles, données IA

    SSD 3 (512 Go) : archives ZIM (Kiwix) + modèles lourds (Strata, Santé)

Systèmes

    Linux Mint 22.3 (base Ubuntu 24.04)

    Docker + NVIDIA Container Toolkit

    Tailscale (VPN maillé pour accès distant)

    Open WebUI (interface unique)

Modèles IA
Modèle	Taille	GPU	Rôle
Qwen 3.5 9B	—	GPU 0	Chat, RAG, Kiwix
Ternary Bonsai 27B	5,9 Go	GPU 1 (ou split)	Dev, code, raisonnement
nomic-embed-text v1.5	140 Mo	GPU 1 (ou CPU)	Embeddings RAG
MiniCPM-V 4.7 35B-A3B (Q4_K_M)	~20 Go (+ mmproj)	GPU 1 + offload CPU MoE	Vision, code rapide
Qwen3.8-Coder 125B (Strata, IQ1_M)	SSD 3	GPU 0+1 + RAM	Dev expert (MoE)
Ling-3.0 124B Santé (Q6_K, 3 fichiers)	SSD 3	GPU 1 + RAM	Assistant médical
Services auxiliaires

    Kiwix : bibliothèque encyclopédique hors-ligne (ZIM 233 Go)

    SQLite-vec / ChromaDB : base vectorielle pour RAG

    Garbage Collector : nettoyage automatique des vieux chunks

🎯 FONCTION 1 — RAG DOCUMENTAIRE
Ce que c'est

Interroger tes propres documents (PDF, TXT, MD, DOCX…) en langage naturel.
L'IA lit les documents, les comprend, et répond en s'appuyant uniquement sur leur contenu — sans halluciner.
Ce qu'on peut faire

    Uploader un ou plusieurs documents dans un chat

    Poser des questions dont la réponse est dans le document

    Demander un résumé d'un document long

    Extraire une information précise (date, chiffre, nom, citation)

    Comparer plusieurs documents entre eux

    Créer une base de connaissances réutilisable (Knowledge dans Open WebUI)

    Citer les sources (Open WebUI affiche les chunks utilisés)

Exemples concrets

    « Quelle est la RAM totale de cette machine ? » → réponse extraite du fichier audit

    « Résume-moi ce PDF de 80 pages en 5 points clés »

    « Compare les specs techniques entre ces deux documents »

    « Trouve toutes les mentions de GPU dans ce dossier »

Pipeline technique

    Upload → découpage en chunks (1000 caractères, overlap 100)

    Calcul d'embeddings sur GPU 1 (nomic-embed-text)

    Stockage dans la base vectorielle

    À la requête : recherche des chunks les plus proches

    Injection dans le contexte du LLM (Qwen)

    Génération de la réponse

🎯 FONCTION 2 — BIBLIOTHÈQUE HORS-LIGNE (Kiwix)
Ce que c'est

Une encyclopédie complète accessible sans Internet, servie par Kiwix.
Actuellement : Survivor Library (233 Go de livres techniques anciens : mécanique, forge, agriculture, électricité, etc.)
Ce qu'on peut faire

    Consulter directement l'interface Kiwix dans le navigateur

    Rechercher par mot-clé dans toute la bibliothèque

    Lire des articles comme sur Wikipédia

    Faire interroger la bibliothèque par l'IA (via le tool Kiwix)

    Combiner Kiwix + RAG dans un même chat

Exemples concrets

    « Comment fonctionne un moteur à vapeur à double effet ? » → l'IA cherche dans Kiwix et résume

    « Trouve-moi des livres sur la forge traditionnelle »

    « Quelles techniques de conservation des aliments sont décrites dans la bibliothèque ? »

Pipeline technique

    ZIM monté en lecture seule depuis SSD 3

    Kiwix serveur expose une API HTTP

    Open WebUI appelle un tool Python (search_kiwix)

    Kiwix retourne les résultats

    Le LLM formule une réponse basée sur les extraits

Ajouts possibles

    Ajouter d'autres ZIM : Wikipédia FR, Stack Overflow, Wiktionnaire, etc.

    Tous les ZIM cohabitent dans le même dossier /mnt/ai_data/zim/

🎯 FONCTION 3 — DÉVELOPPEMENT ASSISTÉ (Ternary Bonsai 27B)
Ce que c'est

Un modèle 27B local (quantifié en 1,75 bit/poids) pour les tâches de développement, la rédaction de code, le raisonnement complexe.
Ce qu'on peut faire

    Générer du code (Python, JS, Bash, etc.)

    Expliquer du code existant

    Refactoriser / optimiser un script

    Déboguer (analyser un message d'erreur, proposer une correction)

    Écrire des tests unitaires

    Concevoir des architectures (diagrammes, structure de projet)

    Rédiger de la documentation technique

    Raisonner étape par étape (mode thinking activé)

Exemples concrets

    « Écris une fonction Python qui inverse une chaîne en une ligne »

    « Explique ce que fait ce script Bash ligne par ligne »

    « Propose une architecture Docker pour une app Flask + PostgreSQL »

    « Refactorise cette fonction pour la rendre plus lisible »

Trois modes d'utilisation

Mode DEV-single (Bonsai sur GPU 1 seul, contexte 16384, KV q8_0)

    Rapide (~17 t/s)

    Idéal pour un fichier ou un petit projet

Mode DEV-split (Bonsai réparti sur GPU 0+1, contexte 16384, KV fp16)

    Même vitesse (~17 t/s grâce au PCIe x16 des 2 slots)

    Qualité maximale pour les longs échanges

Mode DEV-long (Bonsai réparti sur GPU 0+1, contexte 131072, KV q4_0)

    128K de contexte, même vitesse (~17 t/s)

    Pour analyser un dossier entier ou une très longue session

    Qualité légèrement réduite sur les sessions > 50K tokens

🎯 FONCTION 4 — CHAT GÉNÉRALISTE (Qwen 3.5 9B)
Ce que c'est

Un assistant conversationnel polyvalent, rapide (30+ t/s), pour toutes les questions qui ne nécessitent pas de RAG ni de Kiwix.
Ce qu'on peut faire

    Poser des questions générales (culture, histoire, science)

    Rédiger du texte (emails, lettres, articles)

    Traduire entre langues

    Résumer des textes fournis dans le chat

    Brainstormer (idées, noms, plans)

    Expliquer des concepts simplement

Exemples concrets

    « Explique-moi la relativité restreinte en termes simples »

    « Rédige un email professionnel pour demander un devis »

    « Traduis ce paragraphe en anglais »

🎯 FONCTION 5 — BASCULE MULTI-MODES
Ce que c'est

Un script qui reconfigure le serveur pour chaque type d'usage, en 30 secondes.
Les 8 modes
Mode	GPU 0	GPU 1	Idéal pour
rag	Qwen 3.5	embeddings	RAG, Kiwix, docs
dev-single	—	Bonsai 27B	Dev rapide
dev-split	Bonsai ½	Bonsai ½	Dev qualité max
dev-long	Bonsai ½	Bonsai ½	Dev contexte 128K
dev-vision	—	MiniCPM 35B	Vision + vitesse (256K)
dev-strata	Qwen3.8 125B	Qwen3.8 125B	Dev expert (MoE, Strata)
dev-sante	—	Ling-3.0 124B	Assistant médical
mixed	Qwen 3.5	Bonsai 27B	Les deux
Ce qu'on peut faire

    Basculer à la demande selon l'usage du moment

    Optimiser la VRAM (un seul modèle actif = plus de contexte dispo)

    Utiliser les deux IA en parallèle (mode mixed)

    Détection automatique : Open WebUI affiche les modèles disponibles selon le mode

Bascule depuis n'importe où

    P500 : ~/ai-server/scripts/switch_mode.sh <mode>

    CF20 : ssh user@p500 "..." ou alias

    iPhone : Termius, snippet SSH en 1 tap

🎯 FONCTION 6 — ACCÈS DISTANT SÉCURISÉ (Tailscale)
Ce que c'est

Un VPN maillé privé qui te connecte à ton serveur depuis n'importe où, sans ouvrir de port sur ta box.
Ce qu'on peut faire

    Accéder à Open WebUI depuis l'iPhone (PWA installable)

    Accéder depuis le CF20 ou n'importe quel appareil connecté à ton tailnet

    HTTPS automatique grâce à tailscale serve

    Aucune exposition publique : le serveur n'est pas visible d'Internet

Appareils actuellement sur le tailnet

    p500 (Linux) — TAILSCALE_IP

    iphone (iOS) — 100.x.y.z

    (optionnel) remote-pc (Linux)

URLs d'accès

    iPhone / CF20 / Mac : https://p500.TAILNET_DOMAIN

    IP directe (fallback) : https://TAILSCALE_IP

🎯 FONCTION 7 — GARBAGE COLLECTOR (Nettoyage automatique)
Ce que c'est

Un script Python qui analyse la base Open WebUI et génère un rapport quotidien sur les fichiers indexés, catégorisés par âge.
Ce qu'on peut faire

    Voir combien de fichiers sont indexés

    Détecter les doublons (même nom + même hash)

    Identifier les fichiers froids (> 90 jours sans usage)

    Suivre l'espace utilisé par les uploads

    Recevoir un rapport quotidien dans les logs (via cron)

Catégories d'âge

    Chaud : < 7 jours

    Tiède : 7-30 jours

    Froid : 30-90 jours

    Glacé : > 90 jours (candidats à suppression)

Commande manuelle

python3 ~/ai-server/scripts/gc_report.py
cat ~/ai-server/logs/gc_report.log
🎯 FONCTION 8 — INTERFACE UNIFIÉE (Open WebUI)
Ce que c'est

Une interface web unique (chat type ChatGPT) qui centralise tous les modèles et outils.
Ce qu'on peut faire

    Chatter avec Qwen ou Bonsai (sélection dans un menu déroulant)

    Uploader des documents pour du RAG (icône trombone)

    Activer des tools (Kiwix) via l'icône outils

    Créer des conversations organisées en dossiers

    Chercher dans l'historique des conversations

    Gérer plusieurs utilisateurs (admin + invités)

    Créer des Models personnalisés (system prompt, temperature, paramètres)

    Créer des Knowledge bases réutilisables

    Voir les sources RAG sous chaque réponse

    Ajouter des prompts prédéfinis

Installation iOS

    PWA : ajout à l'écran d'accueil comme une app native

    Connexion via Tailscale : aucune config spéciale

    Utilisable hors de chez toi

📋 RÉCAPITULATIF DES OPÉRATIONS DISPONIBLES
Usage quotidien
Action	Où	Comment
Chatter avec Qwen	Open WebUI	Sélectionner le modèle Qwen
Chatter avec Bonsai	Open WebUI	Sélectionner bonsai
Faire du RAG	Open WebUI	Uploader + poser question
Consulter Kiwix	Open WebUI	Activer tool + demander
Chercher dans Kiwix	Navigateur	http://127.0.0.1:8082
Lire un document	Open WebUI	Uploader + demander résumé
Administration
Action	Commande
Changer de mode	switch_mode.sh <mode>
Voir l'état	switch_mode.sh status
Reinit après reboot	reinit.sh
Voir la VRAM	nvidia-smi
Voir les conteneurs	docker ps
Rapport GC	gc_report.py
Logs d'un service	docker logs <nom>
Ajouts / extensions
Action	Méthode
Ajouter un ZIM	Copier dans /mnt/ai_data/zim/ + redémarrer Kiwix
Ajouter un modèle GGUF	Copier dans /mnt/ai_data/models/
Ajouter un tool Python	Workspace → Tools dans Open WebUI
Ajouter un utilisateur	Admin Settings → Users
Personnaliser un modèle	Workspace → Models
🎓 CAS D'USAGE CONCRETS
1. Recherche documentaire privée

« J'ai 200 PDFs de documentation technique. Je veux poser des questions dessus sans envoyer les docs à OpenAI. »
→ RAG local + Qwen sur GPU 0. Confidentialité totale.
2. Encyclopédie hors-ligne

« Pas de connexion Internet fiable. Je veux pouvoir consulter des connaissances techniques. »
→ Kiwix + ZIM local. Fonctionne à 100 % hors-ligne.
3. Assistant de développement

« Je veux un copilote pour m'aider à coder sans abonnement mensuel. »
→ Bonsai 27B en mode dev-single, dev-split ou dev-long.
4. Assistant mobile personnel

« Je veux accéder à mon IA depuis mon iPhone partout, sans passer par ChatGPT. »
→ Tailscale + PWA sur l'iPhone.
5. Espace de travail multi-usage

« Parfois je fais du RAG, parfois du dev. Je veux les deux sans reconfigurer. »
→ Mode mixed (Qwen + Bonsai + embeddings en parallèle).
🚫 CE QUE LA SOLUTION NE FAIT PAS

    Pas d'accès Internet par défaut (SearXNG non déployé — choix volontaire)

    Pas de fine-tuning des modèles (on utilise des modèles pré-entraînés)

    Vision limitée à MiniCPM-V (mode `dev-vision`), pas de modèle de vision dédié au RAG

    Pas de transcription audio (pas de Whisper)

    Pas de génération d'images (pas de Stable Diffusion)

    Pas de cloud sync (tout reste local sauf accès distant Tailscale)

Ces briques peuvent être ajoutées plus tard si besoin.
📈 CAPACITÉS PAR MODÈLE
Qwen 3.5 9B

    Vitesse : ~30 t/s en génération

    Contexte : 16384 tokens

    Points forts : rapide, multilingue, bon en français

    Limites : raisonnement moyen

Ternary Bonsai 27B

    Vitesse : ~17 t/s (single, split et long)

    Contexte : 16K (single/split) ou 128K (long)

    Points forts : raisonnement, code, mode thinking

    Limites : lent sur prompts très longs

nomic-embed-text v1.5

    Dimensions : 768

    Contexte : 2048 tokens par chunk

    Points forts : rapide, précis, standard de fait pour le RAG

    Limites : anglais prioritaire

🔮 ÉVOLUTIONS POSSIBLES

    Ajouter des ZIM (Wikipédia FR, Stack Overflow)

    Activer SearXNG pour la recherche web ponctuelle

    Ajouter Whisper pour la transcription audio


    Ajouter Stable Diffusion pour la génération d'images

    Ajouter un second LLM pour le RAG (spécialisation)

    Exposer une API OpenAI-compatible à d'autres outils

    Ajouter un Grafana pour monitorer GPU/CPU/RAM

📁 STRUCTURE DES FICHIERS

~/ai-server/
├── compose/
│ ├── llama-server.yml (Qwen)
│ ├── embeddings.yml (nomic-embed)
│ ├── bonsai-single.yml (Bonsai GPU 1)
│ ├── bonsai-split.yml (Bonsai 2 GPU)
│ ├── mixed.yml (les 3)
│ ├── open-webui.yml (interface)
│ ├── kiwix.yml (bibliothèque)
│ ├── minicpm.yml / test-minicpm.yml (vision)
│ ├── strata.yml (Qwen3.8 125B)
│ ├── sante.yml (Ling-3.0 124B)
│ ├── open-terminal.yml / mcp-github.yml (outils)
│ └── control.yml (panneau Janus-Control)
├── scripts/
│ ├── switch_mode.sh # Bascule modes
│ ├── reinit.sh # Réinit après reboot
│ ├── backup.sh # Sauvegarde locale
│ ├── sync-to-usb.sh # Sync SSD externe
│ └── gc_report.py # Garbage collector
├── configs/
│ └── kiwix_tool.py # Tool Kiwix
├── logs/
│ ├── gc_report.log
│ ├── gc_cron.log
│ └── backup_cron.log
├── backups/ # Archives locales
├── llama.cpp/ # Fork PrismML compilé
│ └── build/bin/llama-server
├── bonsai-image/
│ └── Dockerfile
├── control/ (Janus-Control : app.py + Dockerfile)

/mnt/ai_data/
├── models/
│ ├── qwen2.5-7b-instruct.Q4_K_M.gguf (référencé par llama-server.yml)
│ ├── Bonsai-2-27B-PQ2_0-MTP.gguf (utilisé par bonsai-split.yml)
│ ├── MiniCPM-V-4_7-35B-A3B-Q4_K_M.gguf + mmproj-*.gguf
│ ├── Ternary-Bonsai-2-27B-PTQ1_0.gguf
│ └── nomic-embed-text-v1.5.Q8_0.gguf
├── zim/
│ └── survivorlibrary.com_en_all_2025-09.zim (233 Go)
├── open-webui/ # Base SQLite + vector DB
└── kiwix/ # Config Kiwix
✅ EN RÉSUMÉ

Un serveur IA privé, local, multi-usage qui permet de :

    Interroger tes propres documents (RAG)

    Consulter une bibliothèque hors-ligne (Kiwix)

    Coder avec un assistant 27B à 128K de contexte (Bonsai)

    Chatter avec un modèle rapide (Qwen)

    Basculer entre ces usages en 30 secondes

    Y accéder depuis chez toi, ton bureau, ton iPhone

    Le tout sans envoyer une seule donnée vers un service cloud

---
---

## 🎯 FONCTION 9 — OUTILS INTÉGRÉS (Open Terminal + GitHub MCP)

### Ce que c'est
Deux serveurs d'outils qui transforment l'IA en agent autonome capable d'agir dans le monde réel.

### Open Terminal
Sandbox Docker isolé avec shell complet. Le modèle peut y exécuter du code, manipuler des fichiers, installer des packages, lancer des serveurs.

### GitHub MCP
Serveur MCP exposant les opérations GitHub : lister les dépôts, créer des fichiers, commiter, ouvrir des PRs.

### Ce qu'on peut faire
- **Coder et exécuter** dans une sandbox isolée
- **Déboguer** en lisant les vraies erreurs
- **Créer et modifier** des fichiers dans un dépôt GitHub
- **Commiter et pusher** en langage naturel
- **Lister branches, commits, PRs, issues**
- **Combiner** les deux : cloner un dépôt, l'analyser, proposer des changements, ouvrir une PR

### Prérequis
- Modèle avec tool calling : Bonsai (Native) ou Qwen (Default)
- Contexte minimum : 16K pour Open Terminal seul, **128K pour GitHub MCP** (les définitions d'outils pèsent ~20K tokens)

### Mode recommandé
- `dev-single` : Open Terminal seul
- `dev-split` : Open Terminal + GitHub MCP (16K)
- `dev-long` : Open Terminal + GitHub MCP (128K) — recommandé

### Ajout d'autres tools
Pour ajouter un nouveau serveur MCP (Notion, Linear, etc.) :
1. Déployer le conteneur du serveur MCP sur le réseau `ai-net`.
2. Aller dans **Admin Settings → Integrations → External Tool Servers**.
3. Ajouter l'URL du serveur et configurer l'authentification.

---

## 🎯 FONCTION 10 — VISION & VITESSE (MiniCPM-V 4.7 35B)

### Ce que c'est
Un modèle multimodal (MoE) de 35B paramètres (seulement 3B actifs), optimisé pour la vitesse et l'analyse d'images. Il tourne en parallèle sur le GPU 1 grâce à la technique `--n-cpu-moe`.

### Ce qu'on peut faire
- **Analyser des images** (captures d'écran, photos, schémas) via le bouton `+` d'Open WebUI.
- **Extraire du texte** (OCR) depuis des documents scannés ou des photos.
- **Générer du code très rapidement** (presque 2x plus vite que Bonsai, ~28 tok/s).

### Comment l'utiliser
Lancer le mode :
```bash
~/ai-server/scripts/switch_mode.sh dev-vision
```

Ensuite, dans Open WebUI, sélectionner le modèle minicpm-vision. Utiliser le bouton + (Upload Files ou Capture) pour envoyer une image.
Caractéristiques

    VRAM : ~3,3 Go (très économe)

    Vitesse : ~28 tokens/s

    Contexte : 256K (`--ctx-size 262144`, voir `compose/minicpm.yml`)

## 🎯 FONCTION 11 — STRATA (Qwen3.8-Coder 125B)

### Ce que c'est
Un moteur d'inférence spécialisé pour les modèles MoE géants. Il permet de faire tourner Qwen3.8-Flash-Next (125B paramètres) sur du matériel grand public en streamant les experts depuis la RAM et le SSD.

### Ce qu'on peut faire
- **Coder avec une IA de niveau "expert"** (HumanEval+ > 93%).
- Profiter d'un contexte jusqu'à **256K tokens** (`CTX=262144`, KV cache `q4_0` en streaming RAM) ; ~23 tok/s mesurés (voir `EXPERIMENTS.md`).
- Bénéficier du **Speculative Decoding (MTP)** natif pour une génération rapide.

### Comment l'utiliser
Lancer le mode : `~/ai-server/scripts/switch_mode.sh dev-strata`
Le modèle est accessible sur le port `8092` (API OpenAI compatible).

---

## 🎯 FONCTION 12 — PANNEAU DE CONTRÔLE (Janus-Control)

### Ce que c'est
Une petite interface web (Flask) qui permet de basculer entre les modes de JanusAI d'un simple clic, sans passer par le terminal.

### Comment l'utiliser
Accessible via Tailscale à l'adresse : `https://<ton-tailnet>/control`
Idéal pour changer de mode depuis un iPhone ou un autre ordinateur en déplacement.

---

## 🎯 FONCTION 13 — ASSISTANT MÉDICAL (Ling-3.0 124B « Santé »)

### Ce que c'est
Un modèle de 124B paramètres spécialisé santé (Ling-3.0 flash, variante Santé, quantifié Q6_K, 3 fichiers GGUF), servi par `compose/sante.yml` sur le port `8095` (contexte 16K).

### Comment l'utiliser
Lancer le mode : `~/ai-server/scripts/switch_mode.sh dev-sante`

> ⚠️ Le fichier modèle est stocké sur SSD 3 (modèles lourds). Cet assistant ne remplace pas un avis médical.
> Note : `scripts/switch_mode.sh` ne contient pas encore de cas `dev-sante` — voir README.
