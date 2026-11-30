#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "$0")/.."

TOTAL=10

pausa() {
    echo
    read -r -p "$1 [ENTER] " dummy
    echo
}

apartado() {
    echo
    echo "============================================================"
    echo " [$1/$TOTAL] $2"
    echo "============================================================"
    echo
    echo "OBJETIVO:"
    echo "$3"
    echo
    echo "PANTALLA:"
    echo "$4"
    pausa "Comenzar apartado"
}

ejecutar() {
    make --no-print-directory --silent "$@"
}

clear

echo "============================================================"
echo "              PRACTICA 2 - REDES AVANZADAS"
echo "              DEMOSTRACION DE REQUISITOS"
echo "============================================================"

# ============================================================
# 1. INFRAESTRUCTURA
# ============================================================

apartado 1 "INFRAESTRUCTURA TERRAFORM Y DOCKER" \
    "Comprobar que todos los servicios estan desplegados." \
    "Terminal de Ubuntu."

ejecutar health

echo
echo "DEV:          5 contenedores"
echo "PROD:         6 contenedores"
echo "Compartidos:  7 contenedores"

pausa "Continuar despues de explicar la infraestructura"

# ============================================================
# 2. ENTORNOS
# ============================================================

apartado 2 "APLICACION WEB - DEV Y PROD" \
    "Comprobar el funcionamiento simultaneo de ambos entornos." \
    "DEV: localhost:8100 | PROD: localhost:8200"

python3 - <<'PY'
import json
import urllib.request

for env, port in [("dev", 8100), ("prod", 8200)]:

    with urllib.request.urlopen(
        f"http://127.0.0.1:{port}/status",
        timeout=10
    ) as response:
        data = json.load(response)

    assert data["environment"] == env

    print(f"\nENTORNO {env.upper()}")

    for key in ["web", "database", "cache"]:
        print(f"  {key}: {data[key]}")
        assert data[key] == "connected"

    print(f"[OK] {env.upper()} operativo")
PY

echo
echo "Mostrar ambas aplicaciones."
echo "Senalar el entorno, la instancia y las conexiones."

pausa "Continuar despues de mostrar las webs"

# ============================================================
# 3. PERSISTENCIA
# ============================================================

apartado 3 "MYSQL - PERSISTENCIA DE DATOS" \
    "Demostrar que los jugadores sobreviven a la recreacion de MySQL." \
    "Terminal y aplicaciones DEV y PROD."

echo "1. Mostrar jugadores originales."
echo "2. Insertar jugador temporal."
echo "3. Mostrar jugador en la web."
echo "4. Tumbar y recrear MySQL."
echo "5. Mostrar que el jugador permanece."
echo "6. Eliminar el jugador temporal."
echo "7. Comprobar los datos originales."

DEMO_INTERACTIVA=1 ejecutar test-persistencia

# ============================================================
# 4. CACHE
# ============================================================

apartado 4 "COMPROBACION DE CACHE Y BASE DE DATOS" \
    "Tumbar y levantar Redis y MySQL de forma individual." \
    "Aplicacion PROD: http://localhost:8200"

bash scripts/demo-servicios.sh

apartado 5 "NGINX - BALANCEO DE CARGA" \
    "Distribuir peticiones entre dos replicas DEV y tres PROD." \
    "Terminal y ambas aplicaciones web."

echo "===== BALANCEO DEV ====="

ejecutar balance-dev

echo
echo "===== BALANCEO PROD ====="

ejecutar balance-prod

echo
echo "===== IDENTIFICACION DE INSTANCIAS EN LA WEB ====="

python3 - <<'PY'
import re
import urllib.request
from collections import Counter

for env, port, replicas in [
    ("dev", 8100, 2),
    ("prod", 8200, 3)
]:

    counts = Counter()

    for _ in range(12):

        with urllib.request.urlopen(
            f"http://127.0.0.1:{port}/",
            timeout=10
        ) as response:
            html = response.read().decode()

        match = re.search(
            r'id="instance-id">\s*([^<]+)',
            html
        )

        assert match, "Identificador no encontrado"

        counts[match.group(1).strip()] += 1

    expected = {
        f"{env}-flask-{i}"
        for i in range(1, replicas + 1)
    }

    assert set(counts) == expected, counts

    print(f"\n{env.upper()}:")

    for name, total in sorted(counts.items()):
        print(f"  {name}: {total} paginas")

    print("[OK] Todas las instancias visibles.")
PY

echo
echo "Abrir DEV y PROD."
echo "Recargar las paginas y mostrar el identificador Flask."

pausa "Continuar despues de mostrar el balanceo"

# ============================================================
# 6. MONITORIZACION
# ============================================================

apartado 6 "MONITORIZACION DE CONTENEDORES" \
    "Monitorizar estado, CPU y memoria RAM." \
    "cAdvisor, Prometheus y Grafana."

ejecutar test-monitoring

echo
echo "===== 6.1 CADVISOR ====="
echo "http://localhost:8300"
echo "Mostrar informacion de los contenedores."

pausa "Continuar despues de mostrar cAdvisor"

echo "===== 6.2 PROMETHEUS ====="
echo "http://localhost:8400/targets"
echo "Mostrar los dos targets en estado UP."
echo "No es necesario abrir los endpoints /metrics."

pausa "Continuar despues de mostrar Prometheus"

echo "===== 6.3 GRAFANA - CPU ====="
echo "http://localhost:8500/d/add5226"
echo "Mostrar consumo de CPU de los contenedores."

pausa "Continuar despues de mostrar CPU"

echo "===== 6.4 GRAFANA - RAM ====="
echo "http://localhost:8500/d/adzgrpx"
echo "Mostrar consumo de memoria."

pausa "Continuar despues de mostrar RAM"

echo "===== 6.5 GRAFANA - ESTADO ====="
echo "http://localhost:8500/d/ad5cl66"
echo "Mostrar el State Timeline de los contenedores."

pausa "Continuar despues de mostrar el estado"

# ============================================================
# 7. LOGS
# ============================================================

apartado 7 "LOGS CENTRALIZADOS - ALLOY Y LOKI" \
    "Consultar los registros de DEV y PROD desde Grafana." \
    "Grafana > Explore > Loki."

ejecutar test-logs

echo
echo "Consulta:"
echo '{container=~"practica2-(dev|prod)-nginx"}'

echo
echo "Mostrar hora, peticion HTTP y codigo de respuesta."

pausa "Continuar despues de mostrar los logs"

# ============================================================
# 8. MINIO
# ============================================================

apartado 8 "MINIO - ALMACENAMIENTO COMPARTIDO" \
    "Las cinco replicas Flask consumen el mismo archivo." \
    "MinIO y apartado inferior de las webs DEV y PROD."

ejecutar test-minio

echo
echo "1. Consola MinIO: http://localhost:8801"
echo "2. Mostrar bucket practica2-static."
echo "3. Mostrar archivo prueba.txt."
echo "4. Abrir DEV y bajar hasta almacenamiento compartido."
echo "5. Abrir PROD y mostrar el mismo archivo."

echo
echo "Alternativa si no aparece el archivo integrado:"
echo "DEV:  http://localhost:8100/storage/prueba.txt"
echo "PROD: http://localhost:8200/storage/prueba.txt"

pausa "Continuar despues de mostrar el archivo compartido"

# ============================================================
# 9. CAIDAS Y RECUPERACION
# ============================================================

apartado 9 "ALTA DISPONIBILIDAD Y ALERTAS" \
    "Simular fallos y comprobar la recuperacion de los servicios." \
    "Web PROD, Grafana Alert rules y Mailpit."

echo "Grafana: http://localhost:8500"
echo "Mailpit: http://localhost:8025"
echo "PROD:    http://localhost:8200"

pausa "Mostrar primero las alertas en estado Normal"

echo "============================================================"
echo " 9.1 TUMBAR Y LEVANTAR FLASK PROD"
echo "============================================================"
echo
echo "Resultado esperado durante la caida:"
echo "  Web: disponible."
echo "  Flask 1 y Flask 3: disponibles."
echo "  Alerta Flask PROD: Firing."
echo "  Mailpit: notificacion."

ejecutar alert-flask-prod

echo

apartado 10 "PERSISTENCIA DE GRAFANA Y ESTADO FINAL" \
    "Comprobar configuracion exportada y recuperacion de servicios." \
    "Grafana Dashboards y terminal."

python3 - <<'PY'
import json
from pathlib import Path

root = Path("environments/monitoring/grafana")
files = sorted((root / "dashboards").glob("*.json"))

assert len(files) >= 4

for file in files:
    data = json.loads(file.read_text())
    print("[OK]", data["dashboard"]["title"])

rules = json.loads(
    (root / "alert-rules.json").read_text()
)

assert len(rules) >= 5

print("\nDashboards exportados:", len(files))
print("Alertas exportadas:", len(rules))
PY

echo
echo "Mostrar los dashboards y las alertas."
echo "La configuracion se conserva en un volumen."
echo "Los JSON permiten restaurar la configuracion."

pausa "Comprobar la recuperacion final"

echo "===== ESTADO FINAL DE LOS CONTENEDORES ====="

ready=0

for intento in $(seq 1 60); do
    if ejecutar health >/dev/null 2>&1; then
        ready=1
        break
    fi
    sleep 2
done

if [[ "$ready" != "1" ]]; then
    ejecutar health
    exit 1
fi

ejecutar health
ejecutar check-full
ejecutar balance-prod

echo
echo "============================================================"
echo "              DEMOSTRACION FINALIZADA"
echo "============================================================"
echo "[OK] Infraestructura operativa."
echo "[OK] DEV y PROD disponibles."
echo "[OK] Persistencia MySQL."
echo "[OK] Demostracion visual de Redis y MySQL ejecutada."
echo "[OK] Balanceo Nginx."
echo "[OK] Monitorizacion y logs."
echo "[OK] Almacenamiento compartido."
echo "[OK] Pruebas de caida y recuperacion ejecutadas."
echo "============================================================"
