#!/usr/bin/env bash

set -euo pipefail

pendiente=""

recuperar() {
    if [[ -n "$pendiente" ]]; then
        echo "Recuperando $pendiente..."
        docker start "$pendiente" >/dev/null || true
    fi
}

trap recuperar EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

pausa() {
    echo
    read -r -p "$1 [ENTER] " dummy
    echo
}

esperar_salud() {
    local contenedor="$1"

    for intento in $(seq 1 90); do
        estado=$(docker inspect \
            --format '{{.State.Health.Status}}' \
            "$contenedor")

        if [[ "$estado" == "healthy" ]]; then
            return 0
        fi

        sleep 2
    done

    echo "ERROR: El servicio no ha recuperado su salud."
    return 1
}

# Comprobar que ambos servicios estan activos inicialmente.
for servicio in redis mysql; do
    contenedor="practica2-prod-$servicio"

    if [[ "$(docker inspect \
        --format '{{.State.Running}}' \
        "$contenedor")" != "true" ]]; then
        echo "ERROR: $contenedor no esta levantado."
        exit 1
    fi
done

echo "Abrir PROD: http://localhost:8200"
pausa "Mostrar todos los servicios conectados"

echo "=========================================="
echo " TUMBAR Y LEVANTAR CACHE REDIS"
echo "=========================================="

pausa "TUMBAR CACHE REDIS"

pendiente="practica2-prod-redis"
docker stop "$pendiente" >/dev/null

echo "Redis tumbado."
echo "Recargar PROD y mostrar el estado de la cache."

pausa "LEVANTAR CACHE REDIS"

docker start "$pendiente" >/dev/null
esperar_salud "$pendiente"
pendiente=""

echo "Redis levantado."
echo "Recargar PROD y comprobar la recuperacion."

pausa "Continuar despues de mostrar la cache"

echo "=========================================="
echo " TUMBAR Y LEVANTAR BASE DE DATOS MYSQL"
echo "=========================================="

pausa "TUMBAR BASE DE DATOS MYSQL"

pendiente="practica2-prod-mysql"
docker stop "$pendiente" >/dev/null

echo "MySQL tumbado."
echo "Recargar PROD y mostrar el estado de la base de datos."

pausa "LEVANTAR BASE DE DATOS MYSQL"

docker start "$pendiente" >/dev/null
esperar_salud "$pendiente"
pendiente=""

echo "MySQL levantado."
echo "Recargar PROD y comprobar los jugadores."

pausa "Finalizar comprobacion visual"

