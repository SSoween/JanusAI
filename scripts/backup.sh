#!/bin/bash
#
# backup.sh — Sauvegarde locale de toute la configuration IA
# Usage : ./backup.sh
#
# Crée une archive datée dans ~/ai-server/backups/
# Rotation : conserve les 7 dernières archives quotidiennes
#

set -e

BACKUP_DIR="$HOME/ai-server/backups"
DATE=$(date +%Y-%m-%d_%H%M)
ARCHIVE="$BACKUP_DIR/backup-$DATE.tar.gz"
TMP_DIR=$(mktemp -d)

mkdir -p "$BACKUP_DIR"

echo "=== Sauvegarde IA Locale ==="
echo "Date        : $DATE"
echo "Destination : $ARCHIVE"
echo ""

mkdir -p "$TMP_DIR/ai-server"
mkdir -p "$TMP_DIR/open-webui"

# 1. Configs légères
echo "→ Copie de ~/ai-server/ (compose, scripts, configs, .md)"
rsync -a \
    --exclude='backups/' \
    --exclude='llama.cpp/' \
    --exclude='bonsai-image/' \
    "$HOME/ai-server/" "$TMP_DIR/ai-server/"

# 2. Base Open WebUI (sans le cache des modèles)
echo "→ Copie de /mnt/ai_data/open-webui/ (sans cache)"
if [ -d "/mnt/ai_data/open-webui" ]; then
    if [ -r "/mnt/ai_data/open-webui/" ]; then
        rsync -a --exclude='cache/' /mnt/ai_data/open-webui/ "$TMP_DIR/open-webui/"
    else
        sudo rsync -a --exclude='cache/' /mnt/ai_data/open-webui/ "$TMP_DIR/open-webui/"
        sudo chown -R "$USER:$USER" "$TMP_DIR/open-webui"
    fi
fi

# 3. Archive
echo "→ Création de l'archive compressée"
cd "$TMP_DIR"
tar -czf "$ARCHIVE" ai-server open-webui
rm -rf "$TMP_DIR"

# 4. Rotation (7 archives max)
echo "→ Rotation (7 archives max)"
cd "$BACKUP_DIR"
ls -1t backup-*.tar.gz 2>/dev/null | tail -n +8 | while read old; do
    rm -f "$old"
    echo "   supprimé : $old"
done

# 5. Résumé
SIZE=$(du -h "$ARCHIVE" | cut -f1)
COUNT=$(ls -1 "$BACKUP_DIR"/backup-*.tar.gz 2>/dev/null | wc -l)
echo ""
echo "✔ Sauvegarde terminée : $SIZE"
echo "  Total d'archives : $COUNT"
