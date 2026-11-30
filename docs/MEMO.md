🖥️ SERVEUR IA — P500 — MÉMO UNIFIÉ

    Document unique de référence pour toutes les situations.
    À garder sur P500, CF20, iPhone.

🔗 ACCÈS
Depuis	URL
P500 (local)	http://127.0.0.1:3000
CF20 / LAN / iPhone	https://p500.TAILNET_DOMAIN
IP Tailscale	TAILSCALE_IP
Kiwix (P500 local)	http://127.0.0.1:8082
Qwen API (local)	http://127.0.0.1:8080/v1
Bonsai API (local)	http://127.0.0.1:8083/v1
Embeddings API (local)	http://127.0.0.1:8081/v1
MiniCPM API (local)	http://127.0.0.1:8090/v1
Strata API (local)	http://127.0.0.1:8092/v1
Santé API (local)	http://127.0.0.1:8095/v1
Janus-Control	https://p500.TAILNET_DOMAIN/control
🚨 APRÈS REBOOT / CRASH
Sur le P500

~/ai-server/scripts/reinit.sh
Sur le CF20

getent hosts p500.TAILNET_DOMAIN

Si la commande ne renvoie rien :

sudo resolvectl dns tailscale0 100.100.100.100
sudo resolvectl domain tailscale0 "~ts.net"
sudo systemctl restart systemd-resolved
Sur l'iPhone

Rien à faire. Si erreur → fermer / rouvrir la PWA.
🔄 CHANGER DE MODE
Tableau des modes
Mode	GPU 0	GPU 1	CPU	Contexte	Usage
rag	Qwen 3.5	embeddings	—	16K	RAG + Kiwix
dev-single	—	Bonsai 27B	—	16K	Dev rapide
dev-split	Bonsai ½	Bonsai ½	—	16K	Dev qualité max
dev-long	Bonsai ½	Bonsai ½	—	128K	Dev très long contexte
mixed	Qwen 3.5	Bonsai 27B	embeddings	16K+16K	Les deux
dev-vision	—	MiniCPM 35B	—	256K	Vision + vitesse (port 8090)
dev-strata	Qwen3.8 125B	Qwen3.8 125B	RAM	128K–256K	Dev expert MoE (port 8092)
dev-sante	—	Ling-3.0 124B	—	16K	Assistant médical (port 8095)
status	—	—	—	—	Diagnostic

Kiwix + Open WebUI : toujours actifs, tous modes confondus.
Depuis le P500

~/ai-server/scripts/switch_mode.sh rag
~/ai-server/scripts/switch_mode.sh dev-single
~/ai-server/scripts/switch_mode.sh dev-split
~/ai-server/scripts/switch_mode.sh dev-long
~/ai-server/scripts/switch_mode.sh mixed
~/ai-server/scripts/switch_mode.sh dev-vision
~/ai-server/scripts/switch_mode.sh dev-strata
~/ai-server/scripts/switch_mode.sh dev-sante   # (cas à ajouter dans switch_mode.sh)
~/ai-server/scripts/switch_mode.sh status
Depuis le CF20

ssh user@p500 "~/ai-server/scripts/switch_mode.sh rag"

Alias recommandés (à coller une fois dans ~/.bashrc du CF20) :

alias rag='ssh user@p500 "~/ai-server/scripts/switch_mode.sh rag"'
alias dev='ssh user@p500 "~/ai-server/scripts/switch_mode.sh dev-single"'
alias devsplit='ssh user@p500 "~/ai-server/scripts/switch_mode.sh dev-split"'
alias devlong='ssh user@p500 "~/ai-server/scripts/switch_mode.sh dev-long"'
alias mixed='ssh user@p500 "~/ai-server/scripts/switch_mode.sh mixed"'
alias p500='ssh user@p500'

Puis recharge : source ~/.bashrc
Utilisation : rag / dev / devsplit / devlong / mixed / p500
Depuis l'iPhone (Termius)

    Ouvrir Termius

    Connexion user@p500

    Taper :

    ~/ai-server/scripts/switch_mode.sh dev-long

Depuis Open WebUI (P500 / CF20 / iPhone)

    Rafraîchir la page (F5 ou pull-to-refresh)

    Le sélecteur de modèle affiche les modèles disponibles selon le mode actif

    Aucune commande à taper

📁 CHEMINS UTILES
Quoi	Où
Compose files	~/ai-server/compose/
Scripts	~/ai-server/scripts/
Logs GC	~/ai-server/logs/
Modèles GGUF	/mnt/ai_data/models/
ZIM	/mnt/ai_data/zim/
Open WebUI data	/mnt/ai_data/open-webui/
Sources PrismML	~/ai-server/llama.cpp/
Binaire compilé	~/ai-server/llama.cpp/build/bin/
💾 SAUVEGARDES
Sauvegarde locale (automatique)

Tourne tous les jours à 4h du matin via cron.
Logs : ~/ai-server/logs/backup_cron.log
Archives : ~/ai-server/backups/ (7 dernières, rotation automatique)
Sauvegarde externe (manuelle, hebdomadaire)

    Brancher le SSD BACKUP_DEVICE

    Lancer :

    ~/ai-server/scripts/sync-to-usb.sh

    Attendre « Tu peux maintenant débrancher le SSD »

    Débrancher

Restaurer une sauvegarde

cd /tmp
tar -xzf ~/ai-server/backups/backup-<date>.tar.gz

Les fichiers sont dans /tmp/ai-server/ et /tmp/open-webui/
🛠️ DÉPANNAGE
Conteneurs

docker ps
docker logs <nom> --tail 30
docker restart <nom>

Tout arrêter proprement :

cd ~/ai-server/compose
docker compose -f llama-server.yml down
docker compose -f embeddings.yml down
docker compose -f bonsai-single.yml down
docker compose -f bonsai-split.yml down
docker compose -f mixed.yml down
docker compose -f minicpm.yml down
docker compose -f strata.yml down
docker compose -f sante.yml down
GPU

nvidia-smi
nvcc --version
docker run --rm --gpus all nvidia/cuda:12.0.0-base-ubuntu22.04 nvidia-smi
Modèles — vérifier qu'ils répondent

curl -s http://127.0.0.1:8080/v1/models
curl -s http://127.0.0.1:8083/v1/models
curl -s http://127.0.0.1:8081/v1/models
Tailscale

tailscale status
tailscale ip
sudo tailscale serve status
sudo tailscale serve --bg --https=443 http://localhost:3000
Open WebUI

docker exec -it open-webui curl -s http://llama-server:8080/v1/models
docker exec -it open-webui curl -s http://bonsai-server:8083/v1/models
docker exec -it open-webui curl -s http://embeddings-server:8081/v1/models
docker exec open-webui env | grep -E "OPENAI|RAG"

Redémarrer proprement :

cd ~/ai-server/compose
docker compose -f open-webui.yml up -d --force-recreate
Kiwix

docker logs kiwix-serve --tail 30
docker restart kiwix-serve
Garbage Collector (rapport)

python3 ~/ai-server/scripts/gc_report.py
tail -50 ~/ai-server/logs/gc_report.log
🔧 RÉPARATIONS D'URGENCE
Un conteneur en boucle de redémarrage

docker logs <nom> --tail 100
docker rm -f <nom>
cd ~/ai-server/compose
docker compose -f <fichier>.yml up -d
Open WebUI ne voit plus aucun modèle

curl -s http://127.0.0.1:8080/v1/models
curl -s http://127.0.0.1:8083/v1/models

Puis dans l'interface : Admin Settings → Connections → cliquer sur ↻
Si toujours rien : docker restart open-webui
Bonsai ne charge pas

nvidia-smi
docker logs bonsai-server --tail 50
~/ai-server/scripts/switch_mode.sh dev-single
Bascule de mode qui échoue

for c in llama-server embeddings-server bonsai-server minicpm-server strata-server sante-server; do
docker rm -f $c 2>/dev/null
done
sleep 5
~/ai-server/scripts/switch_mode.sh <mode>
🔁 RECONSTRUIRE L'INFRA (si tout est perdu)

    Restaurer la sauvegarde de /mnt/ai_data/ et ~/ai-server/

    Vérifier le SSD 2 monté :

    mount | grep ai_data

Sinon : sudo mount -a

    Recréer le réseau Docker :

    docker network create ai-net

    Recréer l'image Bonsai custom :

    cd ~/ai-server/bonsai-image
    docker build -t bonsai-server:local .

    Relancer les modes :

    ~/ai-server/scripts/switch_mode.sh rag

    Vérifier Tailscale serve :

    sudo tailscale serve --bg --https=443 http://localhost:3000

📌 NOTES RAPIDES

    Le fork PrismML (branche prism) est obligatoire pour Ternary Bonsai.

    Le binaire llama-server de PrismML est dans ~/ai-server/llama.cpp/build/bin/.

    Les conteneurs standards (ghcr.io/ggml-org/llama.cpp:server-cuda) ne supportent pas Ternary Bonsai.

    WEBUI_AUTH=False → pas de mot de passe sur Open WebUI (acceptable car Tailscale protège l'accès).

    Le port 3000 n'est accessible qu'en local (127.0.0.1) → Tailscale fait le pont HTTPS.

    Bonsai utilise flash-attn + KV q8_0 en single (16K), KV q4_0 en long (128K).

    Le KV cache quantifié est ce qui permet d'atteindre 128K contexte sur 16 Go de VRAM.

### Sur l'iPhone (Tailscale)
Si erreur "server can't be found" dans Safari :
1. Ouvrir l'app Tailscale
2. Déconnecter le VPN (toggle OFF)
3. Reconnecter le VPN (toggle ON)
4. Réessayer l'URL

Cause : cache DNS de Tailscale iOS qui ne se met pas à jour.

---

## 🧠 MISE À JOUR MATÉRIEL & TOOLS

### RAM
- **128 Go** (64 Go d'origine + 64 Go ajoutés en Octobre 2026).
- L'inférence actuelle tient en VRAM, la RAM sert de marge pour les tests futurs (MoE, offload CPU).

### Outils Agent (MCP)
Deux serveurs d'outils sont maintenant disponibles. Ils nécessitent le mode `dev-long` (128K) ou `dev-single` (16K) et l'activation via l'icône 🔧 dans le chat.
- **Open Terminal** (`http://open-terminal:8000`) : Sandbox bash isolé. Permet d'exécuter du code et manipuler des fichiers.
- **GitHub MCP** (`http://mcp-github:8080/mcp`) : Connecteur GitHub. Permet de lire/écrire des fichiers, commiter et push.

*Si un tool n'apparaît pas sur un autre appareil (Mac/iOS), faire un `Cmd+Shift+R` pour vider le cache.*

### Dépannage iOS (Tailscale)
Si Safari affiche "server can't be found" alors que le Mac fonctionne :
1. Ouvrir l'app Tailscale sur iOS.
2. Déconnecter le VPN (toggle OFF).
3. Reconnecter le VPN (toggle ON).
*Cause : Cache DNS de Tailscale iOS qui ne se met pas à jour.*
