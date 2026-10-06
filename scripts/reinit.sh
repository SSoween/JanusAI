#!/bin/bash
echo "=== Vérification des conteneurs ==="
docker ps --format "table {{.Names}}\t{{.Status}}"

echo ""
echo "=== État VRAM ==="
nvidia-smi --query-gpu=index,name,memory.used --format=csv,noheader

echo ""
echo "=== Tailscale serve ==="
sudo tailscale serve status || sudo tailscale serve --bg --https=443 http://localhost:3000

echo ""
echo "=== Modèles disponibles ==="
for port in 8080 8081 8083; do
    echo -n "Port $port : "
    curl -s "http://127.0.0.1:$port/v1/models" | grep -o '"id":"[^"]*"' | head -1 || echo "absent"
done

echo ""
echo "✔ Reinit terminé."
