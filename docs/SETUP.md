# 🚀 Guide d'installation — JanusAI

Guide pas-à-pas pour reproduire le serveur IA bi-GPU depuis zéro.

> Temps total estimé : **4 à 6 heures** (dont 30 min de compilation)
> Prérequis : Linux + 2 GPU NVIDIA + ~250 Go d'espace disque

---

## 📋 Table des matières

1. [Prérequis matériels et logiciels](#1-prérequis)
2. [Installation du système](#2-installation-du-système)
3. [Pilotes NVIDIA + CUDA](#3-pilotes-nvidia--cuda)
4. [Préparation du disque de données](#4-préparation-du-disque-de-données)
5. [Docker + NVIDIA Container Toolkit](#5-docker--nvidia-container-toolkit)
6. [Compilation du fork PrismML](#6-compilation-du-fork-prismml)
7. [Téléchargement des modèles](#7-téléchargement-des-modèles)
8. [Déploiement des services](#8-déploiement-des-services)
9. [Configuration d'Open WebUI](#9-configuration-dopen-webui)
10. [Accès distant avec Tailscale](#10-accès-distant-avec-tailscale)
11. [Sauvegardes automatiques](#11-sauvegardes-automatiques)
12. [Vérification finale](#12-vérification-finale)

---

## 1. Prérequis

### Matériel minimum

- **CPU** : 6 cœurs / 12 threads (Xeon E5-1650 v3 ou équivalent)
- **RAM** : 32 Go minimum, 64 Go recommandé
- **GPU** : 2 × NVIDIA (8 Go chacune) — Pascal ou plus récent
- **Stockage** : 512 Go système + 512 Go données

### Logiciels

- Distribution Linux basée sur Debian/Ubuntu (testé sur Linux Mint 22.3)
- Connexion Internet (pour l'installation uniquement)

---

## 2. Installation du système

Installer Linux Mint 22.3 (ou Ubuntu 24.04) en mode classique.

Créer un utilisateur (ex. `user`) avec droits sudo.

Mettre à jour :

    sudo apt update && sudo apt upgrade -y

---

## 3. Pilotes NVIDIA + CUDA

### Pilote propriétaire

    sudo apt install -y nvidia-driver-580

Redémarrer, puis vérifier :

    nvidia-smi

Tu dois voir tes 2 GPU listés.

### CUDA toolkit (pour compilation)

    sudo apt install -y nvidia-cuda-toolkit build-essential cmake git libcurl4-openssl-dev

Vérifier :

    nvcc --version

---

## 4. Préparation du disque de données

### Identifier le disque

    lsblk

Repérer le disque de 512 Go non monté (ex. `/dev/sdb`).

### Partitionner et formater

    sudo parted /dev/sdb --script mklabel gpt
    sudo parted /dev/sdb --script mkpart primary ext4 0% 100%
    sudo mkfs.ext4 -L ai_data /dev/sdb1

### Monter

    sudo mkdir -p /mnt/ai_data
    sudo mount /dev/sdb1 /mnt/ai_data

### Rendre persistant

    sudo blkid /dev/sdb1
    # Note l'UUID

    sudo nano /etc/fstab
    # Ajouter :
    # UUID=<ton-uuid>  /mnt/ai_data  ext4  defaults,noatime  0  2

    sudo mount -a

### Créer l'arborescence

    sudo mkdir -p /mnt/ai_data/{models,vector_db,zim,open-webui,kiwix}
    sudo chown -R $USER:$USER /mnt/ai_data

---

## 5. Docker + NVIDIA Container Toolkit

### Docker

    sudo install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | \
      sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    sudo chmod a+r /etc/apt/keyrings/docker.gpg

    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
    https://download.docker.com/linux/ubuntu noble stable" | \
      sudo tee /etc/apt/sources.list.d/docker.list

    sudo apt update
    sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

### Groupe docker

    sudo usermod -aG docker $USER
    newgrp docker

### NVIDIA Container Toolkit

    curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | \
      sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg

    curl -s -L https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list | \
      sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
      sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list

    sudo apt update
    sudo apt install -y nvidia-container-toolkit
    sudo nvidia-ctk runtime configure --runtime=docker
    sudo systemctl restart docker

### Réseau Docker

    docker network create ai-net

### Vérifier

    docker run --rm --gpus all nvidia/cuda:12.0.0-base-ubuntu22.04 nvidia-smi

---

## 6. Compilation du fork PrismML

> Étape obligatoire pour Ternary Bonsai. Non nécessaire si tu n'utilises que Qwen.

    mkdir -p ~/ai-server && cd ~/ai-server
    git clone https://github.com/PrismML-Eng/llama.cpp
    cd llama.cpp
    git checkout prism

    mkdir -p build && cd build
    cmake .. \
      -DGGML_CUDA=ON \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_CUDA_ARCHITECTURES=61

    make -j$(nproc) llama-server

> Adapter `CMAKE_CUDA_ARCHITECTURES` à ton GPU :
> - GTX 1070/1080 : 61
> - RTX 2080 : 75
> - RTX 3090 : 86
> - RTX 4090 : 89

Vérifier :

    ~/ai-server/llama.cpp/build/bin/llama-server --version

---

## 7. Téléchargement des modèles

    cd /mnt/ai_data/models

### Qwen 2.5 7B

    wget -O qwen2.5-7b-instruct.Q4_K_M.gguf \
      https://huggingface.co/bartowski/Qwen2.5-7B-Instruct-GGUF/resolve/main/Qwen2.5-7B-Instruct-Q4_K_M.gguf

### nomic-embed-text v1.5

    wget -O nomic-embed-text-v1.5.Q8_0.gguf \
      https://huggingface.co/nomic-ai/nomic-embed-text-v1.5-GGUF/resolve/main/nomic-embed-text-v1.5.Q8_0.gguf

### Ternary Bonsai 27B (PTQ1_0)

    wget -O Ternary-Bonsai-2-27B-PTQ1_0.gguf \
      https://huggingface.co/prism-ml/Ternary-Bonsai-2-27B-gguf/resolve/main/Ternary-Bonsai-2-27B-PTQ1_0.gguf

### Vérifier

    ls -lh /mnt/ai_data/models/

Attendu :
- `qwen2.5-7b-instruct.Q4_K_M.gguf` (~4,4 Go)
- `nomic-embed-text-v1.5.Q8_0.gguf` (~140 Mo)
- `Ternary-Bonsai-2-27B-PTQ1_0.gguf` (~5,6 Go)

### Modèles optionnels (non téléchargés par `download-models.sh`)

> Le README annonce **Qwen 3.5 9B** pour les modes `rag` / `mixed` ; `compose/llama-server.yml` et le script de téléchargement utilisent encore Qwen 2.5 7B — adapter le nom du fichier `.gguf` dans le compose si tu passes à Qwen 3.5.

- `Bonsai-2-27B-PQ2_0-MTP.gguf` : utilisé par `bonsai-split.yml` (modes `dev-split` / `dev-long`)
- `MiniCPM-V-4_7-35B-A3B-Q4_K_M.gguf` + `mmproj-MiniCPM-V-4.7-35B-A3B-F16.gguf` : mode `dev-vision`
- Modèles Strata (`/mnt/ai_data/strata` ou `/mnt/ai_ext/models/strata`, variante IQ1_M) : mode `dev-strata`
- `Ling-3.0-flash-Sante-AD-Q6_K-*.gguf` (3 fichiers) : mode `dev-sante`

---

## 8. Déploiement des services

### Copier la configuration

    mkdir -p ~/ai-server/{compose,scripts,configs,logs,bonsai-image,control}
    cp -r compose/* ~/ai-server/compose/
    cp -r scripts/* ~/ai-server/scripts/
    cp -r configs/* ~/ai-server/configs/
    cp bonsai-image/Dockerfile ~/ai-server/bonsai-image/
    cp -r control ~/ai-server/   # panneau Janus-Control (optionnel)
    chmod +x ~/ai-server/scripts/*.sh

### Construire l'image Bonsai custom

    cd ~/ai-server/bonsai-image
    docker build -t bonsai-server:local .

### Démarrer en mode RAG

    ~/ai-server/scripts/switch_mode.sh rag

Attendre ~30 secondes, puis vérifier :

    curl -s http://127.0.0.1:8080/v1/models
    curl -s http://127.0.0.1:8081/v1/models
    curl -s http://127.0.0.1:8083/v1/models

---

## 9. Configuration d'Open WebUI

Ouvrir http://127.0.0.1:3000

### Configurer les modèles

1. **Avatar** → **Admin Settings** → **Connections**
2. Section **OpenAI API** : ajouter 2 URLs
   - http://llama-server:8080/v1 (clé : `sk-no-key-needed`)
   - http://bonsai-server:8083/v1 (clé : `sk-no-key-needed`)
3. Cliquer sur ↻ pour rafraîchir

### Configurer les embeddings (RAG)

1. **Admin Settings** → **Documents**
2. **Embedding Model Engine** : OpenAI
3. **API Base URL** : http://embeddings-server:8081/v1
4. **Embedding Model** : nomic-embed-text
5. Sauvegarder

### Tester le RAG

1. Nouveau chat
2. Uploader un petit fichier TXT
3. Demander : « En te basant UNIQUEMENT sur le document fourni, résume-le »
4. Vérifier qu'une source est citée

---

## 10. Accès distant avec Tailscale

### Installation

    curl -fsSL https://tailscale.com/install.sh | sh
    sudo tailscale up

Suivre l'URL d'authentification.

### Exposer Open WebUI

    sudo tailscale serve --bg --https=443 http://localhost:3000

### Tester depuis un autre appareil

Ouvrir dans un navigateur :
    https://<hostname>.<tailnet>.ts.net

---

## 11. Sauvegardes automatiques

### Configurer le cron

    crontab -e

Ajouter :

    # Garbage Collector — rapport quotidien
    0 3 * * * /usr/bin/python3 $HOME/ai-server/scripts/gc_report.py >> $HOME/ai-server/logs/gc_cron.log 2>&1

    # Sauvegarde locale quotidienne
    0 4 * * * $HOME/ai-server/scripts/backup.sh >> $HOME/ai-server/logs/backup_cron.log 2>&1

### Sauvegarde externe (hebdomadaire)

    ~/ai-server/scripts/sync-to-usb.sh /media/$USER/BACKUP_DEVICE

---

## 12. Vérification finale

    # Tous les conteneurs
    docker ps

    # VRAM
    nvidia-smi

    # Tous les modèles répondent
    curl -s http://127.0.0.1:8080/v1/models | grep -o '\"id\":\"[^\"]*\"'
    curl -s http://127.0.0.1:8081/v1/models | grep -o '\"id\":\"[^\"]*\"'
    curl -s http://127.0.0.1:8083/v1/models | grep -o '\"id\":\"[^\"]*\"'

    # Bascule des modes
    ~/ai-server/scripts/switch_mode.sh dev-long
    ~/ai-server/scripts/switch_mode.sh mixed

---

## 🎉 C'est fait

Le serveur est opérationnel. Consulter :

- `docs/MEMO.md` pour l'aide-mémoire quotidien
- `docs/FEATURES.md` pour les capacités complètes
- `docs/MEMO.md` pour le dépannage courant (conteneurs, Tailscale, Open WebUI)
