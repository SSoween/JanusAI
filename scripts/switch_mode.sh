#!/bin/bash
#
# switch_mode.sh — Bascule entre les modes RAG / DEV / MIXED
#
# Usage :
#   ./switch_mode.sh rag          → Qwen 16k (GPU 0) + embeddings (GPU 1)
#   ./switch_mode.sh dev-single   → Bonsai 8k (GPU 1)
#   ./switch_mode.sh dev-split    → Bonsai 16k (GPU 0+1)
#   ./switch_mode.sh mixed        → Qwen 4k + Bonsai 4k + embeddings CPU
#   ./switch_mode.sh status       → État actuel
#

set -e

export COMPOSE_IGNORE_ORPHANS=1

COMPOSE_DIR="$HOME/ai-server/compose"

# Fonctions utilitaires
stop_all() {
    echo "→ Arrêt de tous les conteneurs IA..."
    docker stop llama-server 2>/dev/null || true
    docker rm -f llama-server 2>/dev/null || true
    docker stop embeddings-server 2>/dev/null || true
    docker rm -f embeddings-server 2>/dev/null || true
    docker stop bonsai-server 2>/dev/null || true
    docker rm -f bonsai-server 2>/dev/null || true
    # --- NOUVEAU : Ajouter MiniCPM ---
    docker stop minicpm-server 2>/dev/null || true
    docker rm -f minicpm-server 2>/dev/null || true
    # ---------------------------------
    sleep 2
}

wait_ready() {
    local port=$1
    local name=$2
    local tries=0
    echo -n "→ Attente de $name (port $port)"
    until curl -s "http://127.0.0.1:$port/health" >/dev/null 2>&1 || \
          curl -s "http://${HOST_IP:-127.0.0.1}:$port/v1/models" >/dev/null 2>&1; do
        sleep 3
        tries=$((tries + 1))
        if [ $tries -gt 30 ]; then
            echo " ⚠️  timeout (vérifier logs)"
            return 1
        fi
        echo -n "."
    done
    echo " ✔"
}

show_vram() {
    echo ""
    echo "=== VRAM actuelle ==="
    nvidia-smi --query-gpu=index,name,memory.used,memory.total --format=csv,noheader
}

case "$1" in
    rag)
        echo "=== Mode RAG ==="
        stop_all
        docker compose -f "$COMPOSE_DIR/llama-server.yml" up -d
        docker compose -f "$COMPOSE_DIR/embeddings.yml" up -d
        wait_ready 8080 "Qwen"
        wait_ready 8081 "embeddings"
        show_vram
        echo ""
        echo "✔ Mode RAG actif. Qwen + embeddings disponibles."
        ;;

    dev-single)
        echo "=== Mode DEV-single ==="
        stop_all
        docker compose -f "$COMPOSE_DIR/bonsai-single.yml" up -d
        wait_ready 8083 "Bonsai"
        show_vram
        echo ""
        echo "✔ Mode DEV-single actif. Bonsai disponible sur GPU 1."
        ;;

    dev-split)
        echo "=== Mode DEV-split ==="
        stop_all
        docker compose -f "$COMPOSE_DIR/bonsai-split.yml" up -d
        wait_ready 8083 "Bonsai split"
        show_vram
        echo ""
        echo "✔ Mode DEV-split actif. Bonsai disponible sur GPU 0+1."
        ;;

    mixed)
        echo "=== Mode MIXED ==="
        stop_all
        docker compose -f "$COMPOSE_DIR/mixed.yml" up -d
        wait_ready 8080 "Qwen"
        wait_ready 8081 "embeddings"
        wait_ready 8083 "Bonsai"
        show_vram
        echo ""
        echo "✔ Mode MIXED actif. Qwen + Bonsai + embeddings (CPU) disponibles."
        ;;

    dev-long)
        echo "=== Mode DEV-LONG (Bonsai split, ctx 128K) ==="
        stop_all
        sleep 5
        docker compose -f "$COMPOSE_DIR/bonsai-split.yml" up -d
        wait_ready 8083 "Bonsai 128K" 9000
        show_vram
        echo ""
        echo "✔ Mode DEV-LONG actif. Bonsai sur GPU 0+1, contexte 128K."
        ;;

    dev-vision)
        echo "=== Mode DEV-VISION (MiniCPM 35B, ctx 16K) ==="
        stop_all
        sleep 5
        docker compose -f "$COMPOSE_DIR/minicpm.yml" up -d
        wait_ready 8090 "MiniCPM Vision" 3000
        show_vram
        echo ""
        echo "✔ Mode DEV-VISION actif. MiniCPM (Vision + Vitesse) sur GPU 1."
        ;;

    dev-strata)
        echo "=== Mode DEV-STRATA (Qwen3.8-Coder 125B, ctx 128K) ==="
        stop_all
        sleep 5
        docker compose -f "$COMPOSE_DIR/strata.yml" up -d
        wait_ready 8092 "Strata" 9000
        show_vram
        echo ""
        echo "✔ Mode DEV-STRATA actif. Qwen3.8-Coder (125B) avec MTP."
        ;;

    status)
        echo "=== État actuel ==="
        docker ps --filter "name=llama-server" --filter "name=embeddings-server" --filter "name=bonsai-server" \
            --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
        show_vram
        ;;

    *)
        echo "Usage : $0 {rag|dev-single|dev-split|dev-long|dev-vision|dev-strata|mixed|status}"
        exit 1
        ;;
esac
