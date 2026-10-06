#!/bin/bash
#
# sync-to-usb.sh — Copie les sauvegardes vers le SSD externe BACKUP_DEVICE
# Usage : ./sync-to-usb.sh
#

set -e

USB_MOUNT="/media/$USER/BACKUP_DEVICE"
BACKUP_DIR="$HOME/ai-server/backups"

if [ ! -d "$USB_MOUNT" ]; then
    echo "❌ Le SSD 'BACKUP_DEVICE' n'est pas monté."
    echo "   Branche-le et vérifie avec : lsblk"
    echo "   Point de montage attendu : $USB_MOUNT"
    exit 1
fi

if [ ! -d "$BACKUP_DIR" ]; then
    echo "❌ Aucune sauvegarde locale dans $BACKUP_DIR"
    echo "   Lance d'abord : ~/ai-server/scripts/backup.sh"
    exit 1
fi

DEST_DIR="$USB_MOUNT/P500-backups"
mkdir -p "$DEST_DIR"

echo "=== Sync vers SSD externe ==="
echo "Source      : $BACKUP_DIR"
echo "Destination : $DEST_DIR"
echo ""

rsync -av --delete "$BACKUP_DIR/" "$DEST_DIR/"

echo ""
echo "✔ Sync terminé."
echo "  Archives sur le SSD : $(ls -1 "$DEST_DIR"/backup-*.tar.gz 2>/dev/null | wc -l)"
echo "  Espace utilisé : $(du -sh "$DEST_DIR" | cut -f1)"
echo ""
echo "💡 Tu peux maintenant débrancher le SSD en toute sécurité."
