# Práctica 2 - Infraestructura como Código con Terraform

**Redes Avanzadas - Universidad de las Illes Balears (UIB)**

## 1. Objetivos

El objetivo de esta práctica es adaptar la aplicación de Inazuma Eleven desarrollada en la Práctica 1 a una infraestructura automatizada mediante Terraform y Docker, simulando un despliegue en el cloud.

La infraestructura permite:

- Desplegar simultáneamente los entornos DEV y PROD.
- Automatizar la creación de recursos mediante Terraform.
- Reutilizar configuraciones mediante módulos.
- Distribuir las peticiones mediante un balanceador de carga.
- Escalar horizontalmente la aplicación web.
- Conservar los datos mediante volúmenes persistentes.
- Mejorar el rendimiento mediante Redis.
- Monitorizar el estado, CPU y memoria de los contenedores.
- Centralizar los logs de los servicios.
- Detectar incidencias mediante alertas.
- Utilizar almacenamiento compartido compatible con S3.
- Automatizar el despliegue y las pruebas mediante Makefile.

La infraestructura se ejecuta sobre Ubuntu en una máquina virtual VMware, utilizando Docker sin Docker Swarm.

---

## 2. Arquitectura

La infraestructura se divide en tres configuraciones Terraform independientes: desarrollo, producción y monitorización.

```mermaid
flowchart TB
    U[Usuario / Navegador]

    subgraph VM[Ubuntu - VMware - Docker]

        subgraph DEV[Entorno DEV]
            ND[Nginx - 8100]
            D1[Flask 1]
            D2[Flask 2]
            DM[(MySQL DEV)]
            DR[(Redis DEV)]
            DV[(Volumen MySQL DEV)]

            ND --> D1
            ND --> D2
            D1 --> DM
            D2 --> DM
            D1 --> DR
            D2 --> DR
            DM --> DV
        end

        subgraph PROD[Entorno PROD]
            NP[Nginx - 8200]
            P1[Flask 1]
            P2[Flask 2]
            P3[Flask 3]
            PM[(MySQL PROD)]
            PR[(Redis PROD)]
            PV[(Volumen MySQL PROD)]

            NP --> P1
            NP --> P2
            NP --> P3
            P1 --> PM
            P2 --> PM
            P3 --> PM
            P1 --> PR
            P2 --> PR
            P3 --> PR
            PM --> PV
        end

        subgraph MON[Monitorizacion y servicios compartidos]
            C[cAdvisor]
            P[Prometheus]
            G[Grafana]
            A[Grafana Alloy]
            L[Loki]
            M[Mailpit]
            S[MinIO]
            SV[(Volumen MinIO)]

            C --> P
            P --> G
            A --> L
            L --> G
            G --> M
            S --> SV
        end

        DEV -. Metricas .-> C
        PROD -. Metricas .-> C
        DEV -. Logs .-> A
        PROD -. Logs .-> A
        DEV -. Almacenamiento compartido .-> S
        PROD -. Almacenamiento compartido .-> S
    end

    U --> ND
    U --> NP
```

Cada entorno dispone de sus propios contenedores, red, base de datos, caché y balanceador.

Las réplicas Flask de un mismo entorno comparten MySQL y Redis.

Los servicios de monitorización y almacenamiento se gestionan conjuntamente para evitar duplicar recursos innecesariamente.

### Distribución de contenedores

| Entorno | Contenedores | Cantidad |
|---|---|---:|
| DEV | 2 Flask, Nginx, MySQL y Redis | 5 |
| PROD | 3 Flask, Nginx, MySQL y Redis | 6 |
| Monitorización y servicios compartidos | cAdvisor, Prometheus, Grafana, Loki, Alloy, Mailpit y MinIO | 7 |
| Total | | 18 |

---

## 3. Tecnologías utilizadas y justificación

| Tecnología | Función y justificación |
|---|---|
| Terraform | Automatiza la creación y gestión de infraestructura mediante código declarativo. |
| HCL | Lenguaje utilizado para definir los recursos de Terraform. |
| Docker | Permite ejecutar servicios aislados y simular una infraestructura cloud en local. |
| Flask | Framework Python ligero, sencillo y suficiente para nuestra aplicación web. |
| Python | Desarrollo de la aplicación y automatización de pruebas. |
| MySQL | Base de datos relacional adecuada para almacenar jugadores y equipos. |
| Redis | Almacenamiento en memoria que reduce las consultas repetitivas a MySQL. |
| Nginx | Proxy inverso y balanceador HTTP ligero y sencillo de configurar. |
| cAdvisor | Obtiene métricas de los contenedores sin modificar las aplicaciones. |
| Prometheus | Recopila y almacena métricas como series temporales. |
| Grafana | Centraliza la visualización de métricas, logs y alertas. |
| Loki | Almacena y permite consultar logs de forma centralizada. |
| Grafana Alloy | Descubre los contenedores y recoge automáticamente sus logs. |
| Mailpit | Permite recibir notificaciones SMTP sin utilizar un proveedor de correo externo. |
| MinIO | Simula un almacenamiento de objetos compatible con AWS S3. |
| Makefile | Simplifica y automatiza los comandos del proyecto. |
| Bash | Automatización de tareas y pruebas funcionales. |
| Git | Control de versiones. |
| GitHub | Repositorio público e historial de desarrollo. |
| VMware | Virtualización del entorno de trabajo. |
| Ubuntu | Sistema operativo utilizado para desplegar la infraestructura. |

Se utiliza el proveedor Docker de Terraform `kreuzwerker/docker`, versión 4.6.0.

Terraform define y gestiona los recursos, mientras que Docker ejecuta los contenedores.

No se utiliza Docker Swarm ni Kubernetes.

---

## 4. Entornos de despliegue

### Entorno DEV

El entorno de desarrollo dispone de:

- Dos réplicas Flask.
- Un balanceador Nginx.
- Una base de datos MySQL.
- Un servicio Redis.
- Una red Docker propia.
- Monitorización activa.
- Persistencia de datos.

Acceso:

http://localhost:8100

### Entorno PROD

El entorno de producción dispone de:

- Tres réplicas Flask.
- Un balanceador Nginx.
- Una base de datos MySQL.
- Un servicio Redis.
- Una red Docker propia.
- Monitorización activa.
- Alertas de funcionamiento.
- Persistencia de datos.
- Tolerancia al fallo de réplicas web.

Acceso:

http://localhost:8200

### Comparativa de entornos

| Característica | DEV | PROD |
|---|---|---|
| Réplicas Flask | 2 | 3 |
| Puerto web | 8100 | 8200 |
| MySQL independiente | Sí | Sí |
| Redis independiente | Sí | Sí |
| Nginx independiente | Sí | Sí |
| Red Docker propia | Sí | Sí |
| Monitorización | Sí | Sí |
| Alertas | Flask | Flask, Nginx, MySQL y Redis |
| Persistencia | Sí | Sí |
| Tolerancia a fallos de réplicas web | Sí | Sí |
| Almacenamiento MinIO compartido | Sí | Sí |

Ambos entornos pueden funcionar simultáneamente.

El número de réplicas y el nombre del entorno se establecen mediante los archivos `terraform.tfvars`.

Los puertos publicados por los balanceadores se establecen en los respectivos archivos `main.tf`.

---

## 5. Estructura del proyecto

```text
Practica2/
├── app/
│   ├── Dockerfile
│   ├── app.py
│   ├── requirements.txt
│   ├── static/
│   │   └── images/
│   └── templates/
│       └── index.html
│
├── db/
│   ├── Dockerfile
│   └── init.sql
│
├── environments/
│   ├── dev/
│   │   ├── .terraform.lock.hcl
│   │   ├── main.tf
│   │   ├── outputs.tf
│   │   ├── terraform.tfvars
│   │   ├── variables.tf
│   │   └── versions.tf
│   │
│   ├── prod/
│   │   ├── .terraform.lock.hcl
│   │   ├── main.tf
│   │   ├── outputs.tf
│   │   ├── terraform.tfvars
│   │   ├── variables.tf
│   │   └── versions.tf
│   │
│   └── monitoring/
│       ├── .terraform.lock.hcl
│       ├── config.alloy
│       ├── logs.tf
│       ├── loki.yml
│       ├── mailpit.tf
│       ├── main.tf
│       ├── minio.tf
│       ├── prometheus.yml
│       └── grafana/
│           ├── alert-rules.json
│           ├── contact-points.json
│           ├── datasources.json
│           ├── folders.json
│           ├── notification-policies.json
│           └── dashboards/
│               ├── ad5cl66.json
│               ├── add5226.json
│               ├── adk6hsf.json
│               └── adzgrpx.json
│
├── modules/
│   ├── cache/
│   │   ├── main.tf
│   │   ├── outputs.tf
│   │   └── variables.tf
│   │
│   ├── database/
│   │   ├── main.tf
│   │   ├── outputs.tf
│   │   └── variables.tf
│   │
│   ├── loadbalancer/
│   │   ├── main.tf
│   │   ├── nginx.conf.tftpl
│   │   ├── outputs.tf
│   │   └── variables.tf
│   │
│   ├── monitoring/
│   │   └── main.tf
│   │
│   ├── network/
│   │   ├── main.tf
│   │   ├── outputs.tf
│   │   └── variables.tf
│   │
│   └── web/
│       ├── main.tf
│       ├── outputs.tf
│       └── variables.tf
│
├── scripts/
│   ├── demo-alertas.sh
│   ├── demo.sh
│   ├── export-grafana.py
│   ├── init-minio.sh
│   ├── restore-grafana.py
│   ├── test-cache.sh
│   ├── test-health.sh
│   ├── test-logs.sh
│   ├── test-minio.sh
│   ├── test-monitoring.sh
│   └── test-persistencia.sh
│
├── .gitignore
├── Makefile
└── README.md
```

Las imágenes de los jugadores se muestran agrupadas para facilitar la lectura.

La versión interactiva revisada de la demostración incorpora adicionalmente `scripts/demo-servicios.sh` para controlar las caídas y recuperaciones de Redis y MySQL.

### 5.1. Módulos reutilizables

| Módulo | Responsabilidad |
|---|---|
| network | Creación de redes Docker independientes. |
| database | MySQL, contraseñas, persistencia y healthcheck. |
| cache | Creación de Redis y su healthcheck. |
| web | Construcción de imágenes y réplicas Flask. |
| loadbalancer | Generación de la configuración y despliegue de Nginx. |
| monitoring | Despliegue de cAdvisor. |

Los módulos permiten evitar duplicidades, facilitar el mantenimiento y reutilizar los mismos componentes en DEV y PROD.

### 5.2. Organización de Terraform

| Archivo | Función |
|---|---|
| main.tf | Definición de recursos y módulos. |
| variables.tf | Declaración y validación de variables. |
| outputs.tf | Valores de salida de los recursos. |
| versions.tf | Versiones de Terraform y proveedores. |
| terraform.tfvars | Configuración específica de cada entorno. |
| .terraform.lock.hcl | Versiones seleccionadas de los proveedores. |

Los estados de Terraform se mantienen de forma independiente para cada configuración.

Los archivos de estado no se publican en GitHub.

### 5.3. Localización de las principales configuraciones

| Configuración | Archivo |
|---|---|
| Puerto DEV 8100 | environments/dev/main.tf |
| Puerto PROD 8200 | environments/prod/main.tf |
| Dos réplicas DEV | environments/dev/terraform.tfvars |
| Tres réplicas PROD | environments/prod/terraform.tfvars |
| Creación de contenedores Flask | modules/web/main.tf |
| Healthcheck Flask | app/Dockerfile |
| Healthcheck MySQL | modules/database/main.tf |
| Healthcheck Redis | modules/cache/main.tf |
| Healthcheck Nginx | modules/loadbalancer/main.tf |
| Volumen y credenciales MySQL | modules/database/main.tf |
| Datos iniciales | db/init.sql |
| Funcionamiento y caducidad de la caché | app/app.py |
| Configuración Nginx | modules/loadbalancer/nginx.conf.tftpl |
| Generación de nginx.conf | modules/loadbalancer/main.tf |
| Redes Docker | modules/network/main.tf |
| cAdvisor | modules/monitoring/main.tf |
| Prometheus y Grafana | environments/monitoring/main.tf |
| Targets e intervalo de Prometheus | environments/monitoring/prometheus.yml |
| Loki y Alloy | environments/monitoring/logs.tf |
| Recopilación de logs | environments/monitoring/config.alloy |
| Almacenamiento y retención de logs | environments/monitoring/loki.yml |
| MinIO | environments/monitoring/minio.tf |
| Mailpit | environments/monitoring/mailpit.tf |
| Dashboards y alertas | environments/monitoring/grafana/ |
| Automatización | Makefile |
| Pruebas funcionales | scripts/ |

---

## 6. Requisitos previos

Para ejecutar el proyecto es necesario disponer de:

- Ubuntu o un sistema Linux compatible.
- Docker Engine.
- Terraform 1.17.0 o superior.
- Git.
- Make.
- Bash.
- Python 3.
- curl.
- Conexión a Internet para descargar imágenes y proveedores.

Comprobar las herramientas:

```bash
docker version
terraform version
git --version
make --version
python3 --version
curl --version
```

Comprobar que Docker está disponible:

```bash
docker info
```

Durante el desarrollo se ha utilizado Windows con Visual Studio Code para editar los archivos y Ubuntu sobre VMware para ejecutar la infraestructura.

VMware no es un requisito obligatorio.

Los nombres de recursos y puertos utilizados deben estar disponibles antes de desplegar el proyecto en una instalación independiente.

---

## 7. Instalación y despliegue

### 7.1. Preparación

Clonar el repositorio:

```bash
git clone https://github.com/Jecris910/Practica2-RedesAvanzadas.git
cd Practica2-RedesAvanzadas
```

Consultar los comandos disponibles:

```bash
make help
```

Comprobar el formato de Terraform:

```bash
terraform fmt -recursive -check
```

Si fuera necesario formatear los archivos:

```bash
make fmt
```

### 7.2. Inicialización

```bash
make init-all
make init-monitoring
```

Terraform descarga e inicializa los proveedores necesarios.

### 7.3. Validación

```bash
make validate-all
make validate-monitoring
```

Estos comandos permiten comprobar que la configuración de Terraform es válida antes del despliegue.

### 7.4. Planificación

```bash
make plan-dev
make plan-prod
```

Una vez que las redes de DEV y PROD estén disponibles, también puede consultarse la planificación de monitorización:

```bash
make plan-monitoring
```

Los planes permiten revisar los recursos que Terraform pretende crear, modificar o eliminar.

### 7.5. Despliegue completo

```bash
make deploy-full
```

Este comando automatiza el despliegue de los entornos y servicios compartidos, incluyendo la inicialización de MinIO.

Se deben revisar los cambios propuestos antes de aceptar las confirmaciones de Terraform.

DEV y PROD se crean antes del almacenamiento compartido porque MinIO necesita conectarse a las redes Docker de ambos entornos.

### 7.6. Restauración de Grafana

```bash
make restore-grafana
```

El script recupera la configuración exportada de Grafana, incluyendo fuentes de datos, carpetas, dashboards, contactos y alertas.

Se deben proporcionar las credenciales de la instalación de Grafana cuando se soliciten.

Las políticas de notificación también están exportadas. El script contempla su restauración mediante la opción `--policies`.

La restauración evita duplicar los recursos existentes. No constituye una sincronización completa de todas las configuraciones.

### 7.7. Comprobación de la infraestructura

```bash
make health
make check-full
make test-monitoring
make test-minio
make test-logs
```

Para consultar las direcciones de los servicios:

```bash
make urls
```

La infraestructura está diseñada para poder desplegarse utilizando los archivos versionados, sin necesidad de compartir los estados Terraform ni las contraseñas de la instalación original.

---

## 8. Acceso a los servicios

| Servicio | Dirección |
|---|---|
| Aplicación DEV | http://localhost:8100 |
| Estado DEV | http://localhost:8100/status |
| Aplicación PROD | http://localhost:8200 |
| Estado PROD | http://localhost:8200/status |
| cAdvisor | http://localhost:8300 |
| Prometheus | http://localhost:8400 |
| Targets de Prometheus | http://localhost:8400/targets |
| Grafana | http://localhost:8500 |
| Loki | http://localhost:8600 |
| Alloy | http://localhost:8700 |
| Mailpit | http://localhost:8025 |
| API MinIO | http://localhost:8800 |
| Consola MinIO | http://localhost:8801 |
| Archivo compartido DEV | http://localhost:8100/storage/prueba.txt |
| Archivo compartido PROD | http://localhost:8200/storage/prueba.txt |

Las direcciones corresponden a la máquina Ubuntu donde se ejecuta Docker.

Los servicios publicados están configurados para utilizar la interfaz local `127.0.0.1`.

MySQL, Redis y Flask no publican individualmente sus puertos al anfitrión.

Los usuarios acceden a las aplicaciones mediante Nginx.

### Acceso a MinIO

Usuario administrativo:

```text
practica2admin
```

La contraseña se genera automáticamente mediante Terraform.

Puede recuperarse localmente mediante:

```bash
terraform -chdir=environments/monitoring output -raw minio_password
echo
```

La contraseña no debe publicarse en GitHub ni aparecer en capturas de pantalla.

---

## 9. Balanceo de carga y alta disponibilidad

Se utiliza Nginx como proxy inverso y balanceador de carga para distribuir las peticiones entre las diferentes instancias Flask.

### 9.1. Justificación de Nginx

Se ha elegido Nginx por:

- Su reducido consumo de recursos.
- Su integración con Docker.
- Su facilidad de configuración.
- Su capacidad para distribuir peticiones HTTP.
- Su capacidad para reintentar peticiones ante determinados fallos de conexión.

### 9.2. Política de distribución

Se utiliza Round Robin, política predeterminada de Nginx.

Esta política distribuye las solicitudes de forma rotatoria entre las instancias disponibles.

Se ha elegido porque las réplicas Flask tienen características equivalentes y ejecutan la misma aplicación.

No resulta necesario introducir políticas de distribución más complejas.

### 9.3. Entorno DEV

```text
Petición 1 → Flask DEV 1
Petición 2 → Flask DEV 2
Petición 3 → Flask DEV 1
Petición 4 → Flask DEV 2
```

### 9.4. Entorno PROD

```text
Petición 1 → Flask PROD 1
Petición 2 → Flask PROD 2
Petición 3 → Flask PROD 3
Petición 4 → Flask PROD 1
```

Estos ejemplos representan el comportamiento esperado de Round Robin.

El orden concreto puede variar cuando existen otras peticiones concurrentes.

### 9.5. Identificación de instancias

La aplicación muestra el nombre del entorno y el identificador de la instancia Flask que ha generado la página.

Al recargar la aplicación, Nginx puede seleccionar otra réplica.

Todas las réplicas de un entorno comparten la misma base de datos y caché.

### 9.6. Generación automática de Nginx

La configuración se genera mediante:

```text
modules/loadbalancer/main.tf
modules/loadbalancer/nginx.conf.tftpl
```

Terraform utiliza `templatefile()` para construir la configuración a partir de una plantilla reutilizable.

El recurso `local_file` genera un archivo independiente para cada entorno:

```text
environments/dev/generated/nginx.conf
environments/prod/generated/nginx.conf
```

Estos archivos se montan en el contenedor Nginx en modo de solo lectura.

Cuando cambia la configuración, Terraform recrea el balanceador correspondiente.

Los archivos generados no se versionan, ya que pueden reconstruirse automáticamente.

Nginx utiliza el DNS interno de Docker para localizar las instancias Flask y actualizar sus direcciones cuando se recrean.

### 9.7. Comprobación del balanceo

```bash
make balance-dev
make balance-prod
```

Se realizan diez peticiones en DEV y doce peticiones en PROD.

### 9.8. Alta disponibilidad

Si una de las réplicas Flask deja de funcionar, Nginx puede continuar distribuyendo las peticiones entre las instancias disponibles.

La configuración incluye tiempos máximos de conexión y reintentos ante determinados errores HTTP y de conexión.

La alta disponibilidad implementada se limita a la capa web.

No implica redundancia completa de MySQL, Redis, Nginx ni de la máquina virtual.

---

## 10. Persistencia y caché

### 10.1. Persistencia MySQL

Se ha elegido MySQL porque la aplicación utiliza información relacionada, como jugadores y equipos.

La base de datos se inicializa mediante:

```text
db/Dockerfile
db/init.sql
```

El archivo `init.sql` crea las tablas e introduce los datos iniciales de la aplicación al inicializar un directorio de datos nuevo.

Los datos se almacenan mediante volúmenes Docker persistentes:

```text
practica2-dev-mysql-data
practica2-prod-mysql-data
```

Estos volúmenes se montan en:

```text
/var/lib/mysql
```

Los volúmenes disponen de protección `prevent_destroy` para evitar determinadas eliminaciones accidentales mediante Terraform.

La prueba de persistencia utiliza los datos reales de la aplicación.

Procedimiento:

1. Comprobar los jugadores originales.
2. Insertar un jugador temporal en la tabla `players`.
3. Comprobar que aparece en la aplicación.
4. Eliminar y recrear el contenedor MySQL.
5. Conservar el volumen persistente.
6. Verificar que el jugador continúa disponible.
7. Eliminar exclusivamente el jugador temporal.
8. Comprobar que los datos originales permanecen intactos.

Comando:

```bash
make test-persistencia
```

Script:

```text
scripts/test-persistencia.sh
```

La prueba compara los identificadores del contenedor, los nombres de los volúmenes y las huellas SHA256 de los datos.

El funcionamiento de la persistencia ha sido comprobado durante el desarrollo.

### 10.2. Caché Redis

Se ha elegido Redis porque permite almacenar temporalmente resultados de consultas en memoria.

Sus ventajas son:

- Reducir consultas repetidas a MySQL.
- Disminuir la carga de la base de datos.
- Mejorar los tiempos de respuesta.
- Compartir la caché entre las réplicas de un mismo entorno.

DEV y PROD disponen de servicios Redis independientes.

La caché se utiliza en la consulta de equipos realizada mediante el endpoint:

```text
/teams
```

Su funcionamiento se encuentra en:

```text
app/app.py
```

Los resultados se almacenan utilizando la clave `teams` durante 60 segundos.

### 10.3. Funcionamiento de MISS y HIT

```mermaid
flowchart TD
    F[Flask solicita equipos] --> R{Datos disponibles en Redis}
    R -->|Si| H[HIT - Recuperar desde Redis]
    R -->|No| M[MISS - Consultar MySQL]
    M --> C[Guardar resultado durante 60 segundos]
    C --> U[Devolver equipos]
    H --> U
```

- MISS: los datos no están disponibles en la caché y se consultan desde MySQL.
- HIT: los datos están disponibles en Redis y no es necesario repetir la consulta a MySQL.

Comando de comprobación automática:

```bash
make test-cache
```

Antes de ejecutar esta prueba deben cerrarse las aplicaciones DEV y PROD para evitar que otras peticiones rellenen la caché.

### 10.4. Caída de Redis

Si Redis deja de estar disponible, Flask puede consultar directamente MySQL.

La aplicación pierde temporalmente las ventajas de la caché, pero puede continuar recuperando los datos originales.

Al levantar Redis, se recupera la conexión con la caché.

### 10.5. Caída de MySQL

Si MySQL deja de estar disponible, Flask continúa ejecutándose, pero las consultas que necesitan acceder a la base de datos pueden fallar.

Los jugadores no pueden recuperarse normalmente hasta que MySQL vuelva a estar disponible.

Al levantar MySQL se recupera el acceso a los datos conservados en su volumen persistente.

Detener un contenedor no equivale a eliminar su volumen.

---

## 11. Almacenamiento compartido con MinIO

Se ha elegido MinIO porque proporciona almacenamiento de objetos compatible con la API de Amazon S3.

Permite simular un servicio de almacenamiento cloud sin contratar servicios externos.

Sus principales características son:

- Almacenamiento independiente de los contenedores Flask.
- Acceso compartido a archivos.
- Compatibilidad con S3.
- Persistencia mediante volúmenes Docker.
- Gestión de credenciales administrativas.
- Control de acceso mediante políticas.

La configuración se encuentra en:

```text
environments/monitoring/minio.tf
```

El almacenamiento utiliza el volumen:

```text
practica2-minio-data
```

MinIO se conecta a las redes Docker de DEV y PROD.

### 11.1. Inicialización

```bash
make init-minio
```

El script:

```text
scripts/init-minio.sh
```

Se encarga de:

- Crear el bucket `practica2-static` si no existe.
- Crear el archivo `prueba.txt` si no existe.
- Configurar una política que permite la lectura del objeto estático.

No se sobrescribe el objeto existente durante la inicialización.

### 11.2. Consumo desde la aplicación

Todas las réplicas Flask pueden acceder al mismo archivo.

```mermaid
flowchart TD
    D1[Flask DEV 1] --> S
    D2[Flask DEV 2] --> S
    P1[Flask PROD 1] --> S
    P2[Flask PROD 2] --> S
    P3[Flask PROD 3] --> S
    S[MinIO] --> B[practica2-static / prueba.txt]
```

El archivo se muestra en el apartado de almacenamiento compartido de la aplicación.

También puede consultarse directamente:

```text
http://localhost:8100/storage/prueba.txt
http://localhost:8200/storage/prueba.txt
```

### 11.3. Comprobación

```bash
make test-minio
```

El script consulta el archivo desde las cinco réplicas Flask y compara su SHA256 con el archivo original.

También verifica los indicadores HTTP que identifican la instancia y el origen del almacenamiento.

La imagen de MinIO está fijada mediante un digest para conservar la versión utilizada durante el desarrollo.

---

## 12. Monitorización

La infraestructura utiliza cAdvisor, Prometheus y Grafana.

```mermaid
flowchart LR
    D[Contenedores Docker] --> C[cAdvisor]
    C --> P[Prometheus]
    P --> G[Grafana]
```

### 12.1. cAdvisor

Se ha elegido cAdvisor porque está especializado en obtener métricas de contenedores.

Recopila información del anfitrión, Docker y los mecanismos de gestión de recursos de Linux.

Permite monitorizar los contenedores sin modificar individualmente cada aplicación.

Acceso:

```text
http://localhost:8300
```

Configuración:

```text
modules/monitoring/main.tf
```

### 12.2. Prometheus

Se ha elegido Prometheus porque permite recopilar, almacenar y consultar métricas a lo largo del tiempo.

Se integra con cAdvisor y Grafana.

Utiliza un modelo de recopilación Pull.

La configuración se encuentra en:

```text
environments/monitoring/prometheus.yml
```

Se han configurado dos targets:

| Target | Endpoint |
|---|---|
| cAdvisor | 127.0.0.1:8300/metrics |
| Prometheus | 127.0.0.1:8400/metrics |

El intervalo de recopilación es de 15 segundos.

La configuración de Prometheus establece una retención de hasta dos días y un límite de almacenamiento configurado de 300 MB.

Las métricas principales son:

```text
container_cpu_usage_seconds_total
container_memory_usage_bytes
container_last_seen
```

Desde la página:

```text
http://localhost:8400/targets
```

Puede comprobarse el estado de las fuentes de métricas.

UP indica que Prometheus ha podido recopilar correctamente las métricas del target.

### 12.3. Grafana

Se ha elegido Grafana porque permite centralizar la visualización de métricas, logs y alertas.

Acceso:

```text
http://localhost:8500
```

Grafana utiliza Prometheus y Loki como fuentes de datos.

Se han creado cuatro dashboards:

| Dashboard | Función |
|---|---|
| CPU - DEV - y PROD | Consumo de procesador. |
| RAM - DEV y PROD | Consumo de memoria. |
| Estado de contenedores - DEV y PROD | Disponibilidad de contenedores. |
| Práctica 2 - Monitorización DEV y PROD | Visualización conjunta. |

### 12.4. Monitorización de CPU

Consulta utilizada en Grafana:

```promql
sum by (name) (
  rate(container_cpu_usage_seconds_total{name=~"practica2-(dev|prod)-.*"}[2m])
) * 100
```

Permite representar el consumo de CPU de los contenedores de ambos entornos.

Un valor de 100 equivale aproximadamente al uso de un núcleo lógico completo. El consumo puede superar dicho valor cuando se utilizan varios núcleos.

### 12.5. Monitorización de memoria

Consulta:

```promql
sum by (name) (
  container_memory_usage_bytes{name=~"practica2-(dev|prod)-.*"}
) / 1024 / 1024
```

Permite visualizar el consumo de memoria de los contenedores en MiB.

### 12.6. Monitorización del estado

Consulta:

```promql
max by (name) (
  container_last_seen{name=~"practica2-(dev|prod)-.*"}
  > bool (time() - 45)
)
```

Se utiliza la última observación del contenedor para representar su disponibilidad mediante un panel State Timeline.

- Valor 1: contenedor observado recientemente.
- Valor 0: sin datos recientes dentro del margen establecido.

Si una serie deja de estar disponible, Grafana también puede representar una ausencia de datos.

Esta comprobación no sustituye a los healthchecks internos de Docker.

### 12.7. Persistencia de Grafana

Grafana utiliza el volumen:

```text
practica2-grafana-data
```

Montado en:

```text
/var/lib/grafana
```

El volumen conserva los dashboards, usuarios y configuraciones cuando se sustituye el contenedor.

También se han exportado los archivos JSON de configuración para facilitar su recuperación en otra instalación.

```text
environments/monitoring/grafana/
```

Comandos:

```bash
make export-grafana
make restore-grafana
```

Las métricas históricas de Prometheus no se recuperan mediante los JSON de Grafana.

### 12.8. Comprobación

```bash
make test-monitoring
```

Se comprueba la disponibilidad de los siete servicios compartidos, los targets de Prometheus y la existencia de métricas de CPU, RAM y estado.

---

## 13. Sistema de alertas

Grafana permite detectar incidencias mediante las métricas recopiladas por Prometheus.

Las notificaciones se envían mediante SMTP a Mailpit.

```mermaid
flowchart LR
    C[Contenedores] --> A[cAdvisor]
    A --> P[Prometheus]
    P --> G[Grafana Alerting]
    G --> M[Mailpit]
    M --> U[Notificacion]
```

### 13.1. Alertas configuradas

| Alerta | Condición |
|---|---|
| Caída de réplicas Flask DEV | Menos de 2 réplicas observadas. |
| Caída de réplicas Flask PROD | Menos de 3 réplicas observadas. |
| Caída de Nginx PROD | Nginx deja de observarse. |
| Caída de MySQL PROD | MySQL deja de observarse. |
| Caída de Redis PROD | Redis deja de observarse. |

Las reglas utilizan un margen de 45 segundos desde la última observación de los contenedores.

Por ejemplo, para detectar la caída de una réplica Flask PROD:

```promql
count(
  container_last_seen{name=~"practica2-prod-flask-[123]"}
  > (time() - 45)
) or vector(0)
```

La alerta se activa cuando el resultado es inferior a tres.

### 13.2. Estados de las alertas

- Normal: no se cumple la condición de fallo.
- Firing: se cumple la condición de fallo.
- Recuperación: la condición de fallo deja de cumplirse y la alerta regresa a Normal después de su evaluación.

La detección no es instantánea, ya que depende de la recopilación de métricas y de la evaluación de Grafana.

### 13.3. Mailpit

Se ha elegido Mailpit porque permite comprobar el envío de correos en local sin depender de proveedores externos.

Grafana envía las notificaciones mediante SMTP:

```text
127.0.0.1:1025
```

Las notificaciones pueden consultarse en:

```text
http://localhost:8025
```

La configuración de SMTP se encuentra en:

```text
environments/monitoring/main.tf
```

La configuración del contenedor Mailpit se encuentra en:

```text
environments/monitoring/mailpit.tf
```

Grafana genera las alertas y Mailpit recibe los correos.

### 13.4. Procedimiento de prueba

1. Mostrar las alertas en estado Normal.
2. Detener el contenedor correspondiente.
3. Comprobar el comportamiento de la aplicación.
4. Esperar a que Grafana detecte la incidencia.
5. Mostrar la alerta en estado Firing.
6. Consultar la notificación recibida en Mailpit.
7. Recuperar el contenedor.
8. Comprobar nuevamente la aplicación.
9. Verificar la recuperación de la alerta.

Comandos disponibles:

```bash
make alert-flask-dev
make alert-flask-prod
make alert-nginx
make alert-mysql
make alert-redis
```

Las cinco alertas se han comprobado durante el desarrollo.

---

## 14. Logs centralizados

La centralización de logs se realiza mediante Grafana Alloy y Loki.

```mermaid
flowchart LR
    F[Flask] --> A[Alloy]
    N[Nginx] --> A
    M[MySQL] --> A
    R[Redis] --> A
    A --> L[Loki]
    L --> G[Grafana Explore]
```

### 14.1. Grafana Alloy

Se ha elegido Alloy porque permite descubrir automáticamente los contenedores Docker y recoger sus registros.

Utiliza el socket Docker para descubrir los contenedores.

La configuración se encuentra en:

```text
environments/monitoring/config.alloy
```

Alloy descubre los contenedores cada cinco segundos y utiliza su nombre como etiqueta para facilitar las consultas.

### 14.2. Loki

Se ha elegido Loki porque permite almacenar logs de forma centralizada e integrarlos con Grafana.

Loki indexa las etiquetas asociadas a los registros.

La configuración se encuentra en:

```text
environments/monitoring/loki.yml
```

Los logs disponen de una retención configurada de 72 horas.

### 14.3. Consultas de logs

Desde Grafana:

```text
Explore → Loki
```

Todos los servicios DEV y PROD:

```logql
{container=~"practica2-(dev|prod)-.*"}
```

Balanceadores Nginx:

```logql
{container=~"practica2-(dev|prod)-nginx"}
```

Nginx DEV:

```logql
{container="practica2-dev-nginx"}
```

Nginx PROD:

```logql
{container="practica2-prod-nginx"}
```

Flask PROD:

```logql
{container=~"practica2-prod-flask-.*"}
```

MySQL PROD:

```logql
{container="practica2-prod-mysql"}
```

Redis PROD:

```logql
{container="practica2-prod-redis"}
```

Los registros permiten identificar las peticiones realizadas, los servicios implicados y los códigos de respuesta HTTP.

### 14.4. Comprobación

```bash
make test-logs
```

El script genera peticiones identificadas mediante un marcador único y comprueba que aparecen en los registros de ambos balanceadores almacenados en Loki.

---

## 15. Automatización mediante Makefile

El Makefile permite centralizar las operaciones de la infraestructura y evitar tener que ejecutar manualmente todos los comandos.

### 15.1. Configuración y despliegue

| Comando | Función |
|---|---|
| make help | Mostrar los comandos disponibles. |
| make fmt | Formatear Terraform. |
| make init-dev | Inicializar DEV. |
| make init-prod | Inicializar PROD. |
| make init-all | Inicializar DEV y PROD. |
| make init-monitoring | Inicializar monitorización. |
| make validate-all | Validar DEV y PROD. |
| make validate-monitoring | Validar monitorización. |
| make plan-dev | Revisar planificación DEV. |
| make plan-prod | Revisar planificación PROD. |
| make plan-monitoring | Revisar planificación de monitorización. |
| make up-dev | Desplegar DEV. |
| make up-prod | Desplegar PROD. |
| make up-all | Desplegar ambos entornos. |
| make up-monitoring | Desplegar monitorización. |
| make deploy-full | Desplegar la infraestructura completa. |
| make init-minio | Inicializar MinIO. |
| make restore-grafana | Restaurar la configuración de Grafana. |
| make export-grafana | Exportar la configuración de Grafana. |

### 15.2. Comprobaciones

| Comando | Función |
|---|---|
| make status | Mostrar contenedores. |
| make health | Comprobar salud y estado Docker. |
| make healthy | Mostrar contenedores saludables. |
| make unhealthy | Mostrar contenedores no saludables. |
| make events | Consultar eventos recientes de Docker. |
| make urls | Mostrar direcciones de los servicios. |
| make check | Comprobar DEV y PROD. |
| make check-full | Comprobar la infraestructura. |
| make balance-dev | Comprobar Round Robin DEV. |
| make balance-prod | Comprobar Round Robin PROD. |
| make nginx-test | Validar la configuración de Nginx. |
| make test-cache | Comprobar MISS y HIT de Redis. |
| make test-persistencia | Comprobar persistencia MySQL. |
| make test-minio | Comprobar almacenamiento compartido. |
| make test-monitoring | Comprobar monitorización. |
| make test-logs | Comprobar logs centralizados. |
| make mailpit | Comprobar disponibilidad de Mailpit. |
| make demo | Ejecutar la demostración interactiva. |

### 15.3. Scripts

| Script | Función |
|---|---|
| demo.sh | Organizar la demostración de los requisitos. |
| demo-alertas.sh | Realizar fallos controlados y recuperar los servicios. |
| init-minio.sh | Crear bucket, archivo y política de MinIO. |
| export-grafana.py | Exportar la configuración de Grafana. |
| restore-grafana.py | Restaurar la configuración exportada. |
| test-health.sh | Comprobar el estado de los contenedores. |
| test-cache.sh | Verificar MISS y HIT. |
| test-persistencia.sh | Insertar, conservar y eliminar un jugador temporal. |
| test-minio.sh | Comprobar el archivo desde las cinco réplicas. |
| test-monitoring.sh | Verificar servicios, targets y métricas. |
| test-logs.sh | Generar y comprobar logs centralizados. |

En la revisión visual de la demo, `demo-servicios.sh` permite tumbar y levantar Redis y MySQL mediante pausas interactivas.

Para consultar todos los objetivos disponibles:

```bash
make help
```

---

## 16. Healthchecks y estado de los contenedores

Los healthchecks permiten comprobar periódicamente que determinados servicios responden correctamente.

No se debe confundir un contenedor activo con un contenedor saludable.

### 16.1. Comprobaciones configuradas

| Servicio | Comprobación | Archivo |
|---|---|---|
| Flask | Petición HTTP a /status | app/Dockerfile |
| MySQL | Consulta autenticada SELECT 1 | modules/database/main.tf |
| Redis | redis-cli ping | modules/cache/main.tf |
| Nginx | Petición HTTP a /status | modules/loadbalancer/main.tf |
| Prometheus | Endpoint /-/ready | environments/monitoring/main.tf |
| Grafana | Endpoint /api/health | environments/monitoring/main.tf |

Otros servicios pueden disponer de comprobaciones incorporadas en sus imágenes.

El healthcheck HTTP de Flask comprueba que la aplicación responde. La conectividad con MySQL y Redis se informa adicionalmente mediante el contenido del endpoint `/status`.

### 16.2. Estados posibles

| Estado | Significado |
|---|---|
| HEALTHY | El contenedor supera su comprobación de salud. |
| UNHEALTHY | El contenedor falla repetidamente su comprobación. |
| STARTING | El servicio todavía está iniciándose. |
| UP - SIN HEALTHCHECK | El contenedor está activo sin healthcheck propio. |
| DETENIDO | El contenedor no está ejecutándose. |
| NO ENCONTRADO | El contenedor no existe. |

Comando:

```bash
make health
```

El script consulta el estado de cada contenedor mediante Docker.

Loki, Alloy y MinIO no disponen de un healthcheck propio en la instalación comprobada.

Su disponibilidad y funcionamiento se verifican mediante las pruebas funcionales de monitorización, logs y almacenamiento.

Añadirles comprobaciones periódicas de Docker constituye una posible mejora.

---

## 17. Pruebas y resultados

En este apartado se recogen las comprobaciones realizadas durante el desarrollo y extractos de sus resultados.

Las métricas, tiempos de respuesta, identificadores y hashes pueden variar entre instalaciones.

### 17.1. Estado de la infraestructura

Comando:

```bash
make health
```

Resultado obtenido durante la comprobación final de infraestructura del desarrollo:

```text
Healthy:         15
Unhealthy:       0
Starting:        0
Sin healthcheck: 3
Detenidos:       0
No encontrados:  0
```

Resultado: correcto.

Los 18 contenedores estaban activos y no se detectaron contenedores detenidos ni comprobaciones de salud fallidas.

### 17.2. Conectividad DEV y PROD

Comando:

```bash
make check
```

Salida obtenida:

```text
===== COMPROBANDO DEV =====

{"cache":"connected","database":"connected","environment":"dev","instance":"dev-flask-1","web":"connected"}

===== COMPROBANDO PROD =====

{"cache":"connected","database":"connected","environment":"prod","instance":"prod-flask-1","web":"connected"}
```

Resultado: correcto.

Ambos entornos disponían de conexión con MySQL y Redis.

### 17.3. Balanceo de carga

Comandos:

```bash
make balance-dev
make balance-prod
```

Distribución observada durante las pruebas de desarrollo:

| Entorno | Instancia | Peticiones |
|---|---|---:|
| DEV | dev-flask-1 | 5 |
| DEV | dev-flask-2 | 5 |
| PROD | prod-flask-1 | 4 |
| PROD | prod-flask-2 | 4 |
| PROD | prod-flask-3 | 4 |

Resultado: correcto.

Las peticiones se distribuyeron entre las réplicas configuradas.

Las cantidades pueden variar si existen otras peticiones concurrentes.

### 17.4. Fallo de una réplica DEV

Se detuvo la segunda réplica Flask:

```bash
docker stop practica2-dev-flask-2
```

Se realizaron seis peticiones consecutivas:

```bash
for i in $(seq 1 6); do
    curl -fsS http://localhost:8100/status \
    | python3 -c 'import json,sys; print(json.load(sys.stdin)["instance"])'
done
```

Salida obtenida:

```text
dev-flask-1
dev-flask-1
dev-flask-1
dev-flask-1
dev-flask-1
dev-flask-1
```

Resultado: correcto.

El balanceador continuó atendiendo las peticiones mediante la réplica disponible.

Posteriormente se recuperó la instancia:

```bash
docker start practica2-dev-flask-2
make check
```

### 17.5. Alta disponibilidad PROD

Comando:

```bash
make alert-flask-prod
```

Durante el desarrollo se comprobó el funcionamiento de producción ante la caída de una réplica Flask y la recepción de su correspondiente alerta.

La prueba automatizada verifica las respuestas HTTP, la conectividad de los servicios y la utilización de las réplicas supervivientes.

Criterios de aceptación de la prueba:

- Las peticiones devuelven HTTP 200.
- MySQL y Redis continúan conectados.
- La réplica detenida no atiende peticiones.
- Las dos réplicas restantes continúan disponibles.
- El servicio se recupera al finalizar la prueba.

La prueba debe completarse levantando nuevamente la réplica detenida.

### 17.6. Persistencia MySQL

Comando:

```bash
make test-persistencia
```

Comprobaciones realizadas durante el desarrollo:

- Inserción de un jugador temporal.
- Consulta del jugador desde la aplicación.
- Recreación del contenedor MySQL.
- Conservación del volumen.
- Conservación del jugador.
- Eliminación del jugador temporal.
- Comparación de los datos originales y finales.

Resultado: correcto durante las pruebas de desarrollo.

Criterios de aceptación:

```text
ID del contenedor anterior != ID del contenedor nuevo
Volumen anterior = Volumen nuevo
Hash antes de recrear = Hash despues de recrear
Hash original = Hash final tras eliminar el jugador temporal
```

La prueba utiliza datos reales de la tabla `players` y no una tabla auxiliar.

### 17.7. Caché Redis

Comando:

```bash
make test-cache
```

El funcionamiento normal de la caché se comprobó durante el desarrollo.

Criterios de aceptación:

| Consulta | Origen | Caché |
|---|---|---|
| Primera consulta tras eliminar la entrada | database | MISS |
| Segunda consulta antes de la caducidad | cache | HIT |

En una ejecución posterior de la demo interactiva se detectó que la primera consulta devolvía HIT debido a que la entrada de caché ya estaba poblada.

Este resultado no se considera una prueba MISS/HIT satisfactoria.

Para evitar interferencias, se deben cerrar las aplicaciones antes de realizar la prueba automática y efectuar las consultas dentro del periodo de caducidad.

La demostración visual de la caída de Redis constituye una comprobación complementaria de la recuperación de datos desde MySQL.

### 17.8. Monitorización

Comando:

```bash
make test-monitoring
```

Salida obtenida:

```text
==========================================
 SERVICIOS DE MONITORIZACION
==========================================

cAdvisor        [OK]
Prometheus      [OK]
Grafana         [OK]
Loki            [OK]
Alloy           [OK]
Mailpit         [OK]
MinIO           [OK]

===== TARGETS PROMETHEUS =====

http://127.0.0.1:8300/metrics - up
http://127.0.0.1:8400/metrics - up

===== METRICAS DISPONIBLES =====

container_cpu_usage_seconds_total - [OK]
container_memory_usage_bytes - [OK]
container_last_seen - [OK]

[OK] Monitorizacion comprobada.
```

Resultado: correcto.

### 17.9. Disponibilidad de Prometheus

Comando:

```bash
curl -fsS http://localhost:8400/-/ready
```

Salida obtenida:

```text
Prometheus Server is Ready.
```

Resultado: correcto.

### 17.10. Disponibilidad de Grafana

Comando:

```bash
curl -fsS http://localhost:8500/api/health
```

Salida obtenida:

```json
{
  "database": "ok",
  "version": "13.3.0",
  "commit": "6f8ce3c693b493043ebcd4787566d2b6b118b0f0"
}
```

Resultado: correcto.

### 17.11. Logs centralizados

Comando:

```bash
make test-logs
```

Extracto de la salida obtenida:

```text
Contenedor: practica2-dev-nginx
Registros encontrados: 5
[OK]

Contenedor: practica2-prod-nginx
Registros encontrados: 5
[OK]

[OK] Logs DEV y PROD centralizados.
```

Resultado: correcto.

Los registros generados durante la prueba fueron recuperados desde Loki.

### 17.12. Almacenamiento compartido MinIO

Comando:

```bash
make test-minio
```

Se comprobó el acceso al archivo compartido desde las dos réplicas DEV y las tres réplicas PROD.

Además, durante la actualización de la imagen MinIO se comprobó que el volumen y el contenido del archivo permanecían intactos.

Volumen utilizado:

```text
practica2-minio-data
```

Hash SHA256 observado antes y después de la actualización:

```text
5aa82c9429be813d8706bb9d108cc1c2bbd9652e5c90777a52de5e0d94dc7640
```

Resultado: correcto.

### 17.13. Alertas y Mailpit

Se comprobaron durante el desarrollo las cinco reglas de alerta configuradas.

| Alerta | Comprobación |
|---|---|
| Flask DEV | Realizada |
| Flask PROD | Realizada |
| Nginx PROD | Realizada |
| MySQL PROD | Realizada |
| Redis PROD | Realizada |

También se comprobó la recepción de notificaciones mediante Mailpit.

Comando:

```bash
make mailpit
```

Salida obtenida:

```text
===== MAILPIT =====
Mailpit funciona
```

### 17.14. Validación de Terraform

Comandos:

```bash
terraform fmt -recursive -check
make validate-all
make validate-monitoring
```

Se comprobaron correctamente el formato y la validez de las configuraciones Terraform durante el desarrollo.

También se realizaron comprobaciones de planificación sin cambios pendientes después de aplicar las modificaciones de infraestructura.

### 17.15. Idempotencia

Comandos:

```bash
make plan-dev
make plan-prod
make plan-monitoring
```

Se obtuvieron planes sin cambios pendientes después de aplicar las configuraciones definitivas de infraestructura.

Esto demuestra que Terraform no necesita modificar recursos cuando el estado real coincide con el estado definido en el código.

### 17.16. Resumen de comprobaciones

| Prueba | Estado |
|---|---|
| Contenedores activos | Comprobado |
| Conectividad DEV | Comprobado |
| Conectividad PROD | Comprobado |
| Balanceo DEV | Comprobado |
| Balanceo PROD | Comprobado |
| Identificación de instancias | Implementado y comprobado |
| Fallo de réplica DEV | Comprobado |
| Fallo de réplica PROD | Comprobado durante el desarrollo |
| Persistencia MySQL | Comprobado durante el desarrollo |
| Caché Redis | Comprobado durante el desarrollo |
| Almacenamiento MinIO | Comprobado |
| Monitorización CPU | Comprobado |
| Monitorización RAM | Comprobado |
| Monitorización de estado | Implementado |
| Centralización de logs | Comprobado |
| Cinco alertas | Comprobado durante el desarrollo |
| Recepción de correo | Comprobado |
| Validación Terraform | Comprobado |
| Idempotencia | Comprobado |
| Configuración exportada de Grafana | Incluida |
| Restauración completa desde una instalación vacía | No verificada de forma independiente |
| Despliegue completo en una máquina independiente | No verificado de forma independiente |

Los resultados documentados corresponden a pruebas realizadas durante el desarrollo.

La configuración exportada y las instrucciones de instalación permiten preparar un nuevo despliegue, aunque las comprobaciones realizadas sobre la instalación existente no equivalen a una prueba independiente desde cero.

---

## 18. Demostración de la práctica

Para facilitar la exposición se dispone de una demostración interactiva.

```bash
make demo
```

El script principal se encuentra en:

```text
scripts/demo.sh
```

La demostración se organiza por requisitos del enunciado y utiliza pausas para permitir la explicación de los resultados.

### Guion de la demostración

| Apartado | Demostración |
|---|---|
| 1. Infraestructura | Mostrar contenedores y estado de salud. |
| 2. Aplicación web | Mostrar DEV y PROD simultáneamente. |
| 3. Persistencia MySQL | Insertar, recrear MySQL, conservar y eliminar un jugador. |
| 4. Caché y base de datos | Mostrar el funcionamiento de Redis y las consecuencias de tumbar y levantar los servicios. |
| 5. Balanceo | Mostrar Round Robin e identificación de instancias. |
| 6. Monitorización | Mostrar cAdvisor, Prometheus, CPU, RAM y estado de los contenedores. |
| 7. Logs | Consultar los registros desde Grafana Explore. |
| 8. MinIO | Mostrar el bucket y el archivo compartido en las aplicaciones. |
| 9. Alta disponibilidad | Detener una réplica Flask PROD, comprobar la web, mostrar la alerta y recuperar la instancia. |
| 10. Comprobación final | Mostrar la configuración de Grafana y comprobar la recuperación de la infraestructura. |

El guion agrupa los requisitos funcionales en diez bloques. La numeración de las pausas puede variar según la revisión del script interactivo utilizada.

### Comportamiento esperado durante los fallos

| Servicio detenido | Consecuencia |
|---|---|
| Una réplica Flask PROD | Las otras dos réplicas pueden continuar atendiendo peticiones. |
| MySQL PROD | La aplicación pierde temporalmente el acceso normal a los jugadores. |
| Redis PROD | La aplicación pierde la caché, pero puede consultar directamente MySQL. |
| Nginx PROD | Se pierde el acceso a la aplicación mediante el balanceador. |

La demostración utiliza fallos controlados.

Los servicios detenidos durante las pruebas deben recuperarse antes de finalizar.

No se eliminan los volúmenes persistentes durante estas pruebas.

---

## 19. Seguridad, buenas prácticas y limitaciones

### 19.1. Seguridad

Durante el desarrollo se han aplicado las siguientes medidas:

- Separación de los entornos DEV y PROD.
- Utilización de redes Docker independientes.
- Publicación de los servicios en la interfaz local.
- MySQL, Redis y Flask sin publicación individual de puertos.
- Generación automática de credenciales.
- Usuario específico para la aplicación Flask en MySQL.
- Ejecución de Flask mediante un usuario no privilegiado.
- Protección de archivos sensibles mediante `.gitignore`.
- Exclusión de los estados Terraform del repositorio.
- Configuración de volúmenes persistentes.
- Configuración de healthchecks.
- Montaje de archivos de configuración en modo de solo lectura.
- Revisión de los planes antes de aplicar modificaciones.
- Control de versiones de los proveedores.
- Imagen MinIO fijada mediante digest.

Las contraseñas de MySQL se generan mediante el proveedor `hashicorp/random`.

Las credenciales se proporcionan a los contenedores mediante variables de entorno.

Estas medidas no impiden que las credenciales puedan estar presentes en el estado local de Terraform, por lo que dicho estado debe mantenerse protegido.

### 19.2. Archivos que no deben publicarse

```text
.terraform/
terraform.tfstate
terraform.tfstate.backup
*.tfplan
.env
generated/
```

Tampoco deben publicarse contraseñas, claves privadas ni archivos temporales con información sensible.

Los archivos `.terraform.lock.hcl` sí deben mantenerse en el repositorio.

Los archivos `terraform.tfvars` públicos de DEV y PROD contienen únicamente parámetros de configuración no sensibles.

### 19.3. Simplificación de la infraestructura

Se han eliminado variables sin uso, parámetros redundantes y dependencias innecesarias.

La configuración utiliza módulos reutilizables y evita duplicar servicios de monitorización entre DEV y PROD.

Se mantienen los parámetros que representan decisiones explícitas de seguridad, persistencia o disponibilidad.

### 19.4. Limitaciones

La infraestructura representa una simulación cloud dentro de una única máquina virtual.

Por tanto:

- La alta disponibilidad se limita a las réplicas web.
- La máquina virtual constituye un punto único de fallo.
- Cada entorno dispone de un único balanceador Nginx.
- MySQL y Redis no disponen de replicación propia.
- Mailpit simula la recepción de correos en local.
- MinIO utiliza almacenamiento local compatible con S3.
- MinIO constituye un servicio compartido entre los entornos.
- cAdvisor utiliza permisos elevados para obtener las métricas.
- Alloy requiere acceso al socket Docker.
- Loki y Alloy utilizan permisos adaptados al entorno de laboratorio.
- El acceso al socket Docker, incluso mediante un montaje de solo lectura, requiere especial atención.
- Loki, Alloy y MinIO no disponen de healthcheck propio en la instalación comprobada.
- La protección `prevent_destroy` no sustituye a una copia de seguridad.
- Las etiquetas de algunas imágenes no garantizan una reproducibilidad idéntica a nivel de bytes.
- La restauración de Grafana no constituye una copia de seguridad completa de las métricas históricas ni una sincronización integral de todas las configuraciones.

Estas limitaciones deben tenerse en cuenta antes de adaptar la arquitectura a un entorno de producción real.

### 19.5. Arranque automático en VMware

Durante el desarrollo se configuró el montaje automático de las carpetas compartidas de VMware mediante systemd.

Servicio:

```text
/etc/systemd/system/mnt-hgfs.mount
```

También se configuró una dependencia de Docker respecto al montaje de la carpeta compartida.

Esta configuración permite que Docker espere a que estén disponibles los archivos del proyecto utilizados por los contenedores.

Se trata de una configuración específica de la máquina de desarrollo y no es necesaria en una instalación Linux que utilice archivos locales.

### 19.6. Reproducibilidad

Terraform permite definir el estado deseado de la infraestructura mediante código declarativo.

Los módulos, variables y archivos de configuración permiten reutilizar la infraestructura y facilitar su despliegue.

Los scripts de inicialización y los archivos JSON de Grafana permiten reconstruir la configuración sin publicar los datos privados de la instalación original.

La reproducibilidad se ha comprobado mediante validaciones, planes sin cambios y recreaciones controladas de recursos.

Un despliegue independiente completo debe verificarse en una máquina o entorno Docker separado para evitar conflictos con los recursos de la instalación existente.

---

## 20. Control de versiones

El proyecto utiliza Git y GitHub para mantener un historial de los cambios realizados.

Repositorio público:

https://github.com/Jecris910/Practica2-RedesAvanzadas

Los commits permiten visualizar el progreso de la práctica desde la configuración inicial hasta el despliegue de los servicios y la documentación.

Se ha seguido una metodología de desarrollo progresivo:

- Configuración inicial.
- Creación de entornos Terraform.
- Desarrollo de módulos.
- Despliegue de servicios.
- Incorporación del balanceador.
- Persistencia y caché.
- Monitorización.
- Alertas.
- Logs centralizados.
- Almacenamiento compartido.
- Automatización.
- Pruebas.
- Optimización.
- Documentación.

Consultar el historial:

```bash
git log --oneline
```

Consultar el estado del repositorio:

```bash
git status
```

Consultar el número de commits:

```bash
git rev-list --count HEAD
```

El repositorio se mantiene público siguiendo los requisitos del enunciado.

---

## 21. Uso de inteligencia artificial

Durante el desarrollo de esta práctica se ha utilizado ChatGPT, de OpenAI, como herramienta de apoyo.

El modelo utilizado para elaborar y revisar esta versión de la documentación es GPT-6.2.

La inteligencia artificial se ha utilizado para:

- Consultar conceptos de Terraform y Docker.
- Interpretar documentación técnica.
- Resolver errores de configuración.
- Revisar código de la aplicación.
- Preparar y revisar configuraciones Terraform.
- Preparar scripts de automatización.
- Proponer y revisar pruebas de funcionamiento.
- Mejorar la organización del proyecto.
- Preparar la documentación.
- Preparar la exposición y defensa.

Las soluciones se han adaptado a los requisitos del enunciado y a los contenidos de la asignatura.

Las comprobaciones de funcionamiento se han realizado en el entorno de desarrollo del autor.

---

## 22. Referencias

### Material de la asignatura

- Enunciado oficial de la Práctica 1.
- Enunciado oficial de la Práctica 2.
- Tema 5 - Contenedores y gestión de imágenes de máquinas virtuales.
- Tema 6 - Automatización de configuración de infraestructuras.
- Tema 7 - Despliegue y monitorización.
- Tema 8 - Gestión automatizada de infraestructura como código.

### Documentación oficial

- [Terraform](https://developer.hashicorp.com/terraform/docs)
- [Proveedor Docker de Terraform](https://registry.terraform.io/providers/kreuzwerker/docker/4.6.0/docs)
- [Proveedor Local de Terraform](https://registry.terraform.io/providers/hashicorp/local/latest/docs)
- [Proveedor Random de Terraform](https://registry.terraform.io/providers/hashicorp/random/latest/docs)
- [Docker](https://docs.docker.com/)
- [Flask](https://flask.palletsprojects.com/)
- [MySQL](https://dev.mysql.com/doc/)
- [Redis](https://redis.io/docs/)
- [Nginx](https://nginx.org/en/docs/)
- [cAdvisor](https://github.com/google/cadvisor)
- [Prometheus](https://prometheus.io/docs/)
- [Grafana](https://grafana.com/docs/grafana/)
- [Grafana Loki](https://grafana.com/docs/loki/)
- [Grafana Alloy](https://grafana.com/docs/alloy/)
- [Mailpit](https://mailpit.axllent.org/)
- [MinIO](https://min.io/docs/)
- [Git](https://git-scm.com/doc)

---

## 23. Conclusiones

La práctica permite aplicar los principales conceptos de infraestructura como código, automatización, contenedores, escalabilidad, persistencia y observabilidad estudiados en Redes Avanzadas.

Mediante Terraform y Docker se ha desarrollado una infraestructura modular con dos entornos independientes, balanceo de carga, persistencia de datos, caché, almacenamiento compartido, monitorización, alertas y centralización de logs.

El uso de módulos reutilizables permite diferenciar DEV y PROD sin duplicar innecesariamente la configuración.

El balanceador Nginx permite distribuir las peticiones entre las diferentes instancias Flask y mantener la aplicación web disponible ante el fallo de una réplica.

MySQL conserva los datos mediante volúmenes persistentes, mientras que Redis permite reducir las consultas repetitivas a la base de datos.

MinIO proporciona almacenamiento compartido compatible con S3 para todas las instancias.

El sistema de monitorización permite observar el consumo de recursos, consultar registros centralizados y detectar incidencias mediante alertas y notificaciones.

Finalmente, el Makefile, los scripts de inicialización y las pruebas funcionales facilitan el despliegue, mantenimiento y demostración de la infraestructura.

El proyecto aplica estos conceptos en un entorno local que simula un despliegue cloud, manteniendo una arquitectura sencilla y adaptada a los requisitos de la práctica.