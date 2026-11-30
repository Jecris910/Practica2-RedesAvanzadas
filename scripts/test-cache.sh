#!/usr/bin/env bash

set -euo pipefail

pausa() {
    if [[ "${DEMO_INTERACTIVA:-0}" == "1" ]]; then
        read -r -p "$1" dummy
    fi
}

consulta() {
    local expected="$1"

    curl -fsS --max-time 10 \
        "http://localhost:$port/teams" |
    python3 -c '
import json
import sys

data = json.load(sys.stdin)
expected = sys.argv[1]
source = "database" if expected == "MISS" else "cache"

print("Origen:", data["source"])
print("Cache:", data["cache"])
print("Tiempo:", data["load_time_ms"], "ms")
print("Equipos:", len(data["teams"]))

if data["cache"] != expected or data["source"] != source:
    sys.exit(
        "ERROR: Resultado inesperado. "
        "Cerrar las webs y repetir la prueba."
    )

print("[OK] Resultado comprobado.")
' "$expected"
}

for env in dev prod; do

    if [[ "$env" == "dev" ]]; then
        port=8100
    else
        port=8200
    fi

    echo
    echo "=========================================="
    echo " CACHE REDIS ${env^^}"
    echo "=========================================="

    pausa "ENTER para vaciar cache y consultar MySQL..."

    docker exec "practica2-$env-redis" \
        redis-cli DEL teams >/dev/null

    echo
    echo "===== PRIMERA PETICION: CACHE MISS ====="

    consulta MISS

    echo
    echo "Redis contiene ahora los equipos."
    echo "Realizar la siguiente peticion antes de 60 segundos."

    pausa "ENTER para consultar desde Redis..."

    echo
    echo "===== SEGUNDA PETICION: CACHE HIT ====="

    consulta HIT

    pausa "ENTER para finalizar este entorno..."

done

echo
echo "[OK] Cache DEV y PROD comprobada."
