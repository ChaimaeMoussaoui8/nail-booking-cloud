# Plataforma de Citas para Salón de Uñas

Proyecto de la asignatura **Cloud Computing: Fundamentos e Infraestructuras** — Máster Universitario en Ingeniería Informática, ETSIIT, Universidad de Granada (curso 2026-2027).

Aplicación nativa de la nube (*Cloud-Native Application*) para gestionar las citas de un salón de uñas: catálogo de servicios, cálculo automático de precio y duración, búsqueda de huecos disponibles y gestión de reservas.

[![CI](https://github.com/ChaimaeMoussaoui8/nail-booking-cloud/actions/workflows/ci.yml/badge.svg)](https://github.com/ChaimaeMoussaoui8/nail-booking-cloud/actions/workflows/ci.yml)

## Estado actual del proyecto

| Hito | Contenido | Estado |
|---|---|---|
| Hito 1 | Definición del proyecto, modelo de negocio y arquitectura | Completado |
| Hito 2 | Microservicios, contenedores, Docker Compose e integración continua | Completado |
| Hito 3 | Infraestructura como código | Completado |
| Hito 4 | Despliegue continuo | Completado |
| Hito 5 | Observabilidad, pruebas de carga y versión final | Completado |

Los dos microservicios están implementados en **Python 3.13 con FastAPI**, con sus pruebas unitarias y de integración. La aplicación se levanta en local con un único comando (`docker compose up`) y se despliega en **Microsoft Azure** (región `spaincentral`) con Terraform y un pipeline de despliegue continuo en GitHub Actions.

### Aplicación en vivo

| Servicio | URL |
|---|---|
| Catálogo | http://158.158.45.14:8001/services |
| Citas | http://158.158.45.14:8002/technicians |
| Documentación interactiva | http://158.158.45.14:8001/docs y http://158.158.45.14:8002/docs |
| Estado de salud | http://158.158.45.14:8001/health y http://158.158.45.14:8002/health |

La IP es estática mientras exista la infraestructura. Al terminar la evaluación se elimina con `terraform destroy` para no consumir crédito.

### Guía rápida

| Quiero... | Sección |
|---|---|
| Entender la arquitectura | [4. Arquitectura](#4-arquitectura) |
| Ejecutar la aplicación en local | [6. Ejecución en local](#6-ejecución-en-local) |
| Crear la infraestructura en Azure | [9. Infraestructura como código](#9-infraestructura-como-código) |
| Desplegar una nueva versión | [10. Despliegue continuo](#10-despliegue-continuo) |
| Ver la observabilidad y las pruebas de carga | [11. Observabilidad y pruebas de carga](#11-observabilidad-y-pruebas-de-carga) |

---

## Índice

1. [Descripción del dominio](#1-descripción-del-dominio)
2. [Justificación NIST SP 800-145](#2-justificación-nist-sp-800-145)
3. [Mapeo de actores NIST SP 500-292](#3-mapeo-de-actores-nist-sp-500-292)
4. [Arquitectura](#4-arquitectura)
5. [Especificación de la API REST](#5-especificación-de-la-api-rest)
6. [Ejecución en local](#6-ejecución-en-local)
7. [Contenedores](#7-contenedores)
8. [Integración continua](#8-integración-continua)
9. [Infraestructura como código](#9-infraestructura-como-código)
10. [Despliegue continuo](#10-despliegue-continuo)
11. [Observabilidad y pruebas de carga](#11-observabilidad-y-pruebas-de-carga)
12. [Gestión del proyecto](#12-gestión-del-proyecto)

---

## 1. Descripción del dominio

### Problema de negocio

Muchos salones de uñas gestionan su negocio casi exclusivamente a través de Instagram: los clientes consultan precios, piden citas, las cambian o las cancelan mediante mensajes directos. Cuando el volumen de mensajes es alto, este sistema es difícil de controlar:

- Los mensajes se acumulan y algunos se pierden o se responden con mucho retraso.
- El personal dedica mucho tiempo a responder preguntas repetidas (precios, duración, disponibilidad).
- Se producen errores de agenda: citas solapadas, huecos mal calculados o cancelaciones no registradas.
- Los clientes que no reciben una respuesta rápida acaban reservando en otro salón.

### Solución propuesta

Una aplicación que automatiza la gestión de citas del salón. El cliente consulta el catálogo, obtiene el precio y la duración exactos de la combinación de servicios que elige y reserva directamente un hueco disponible. El salón deja de depender de los mensajes de Instagram para la gestión diaria.

### Lógica de negocio

La aplicación no se limita a guardar y mostrar datos. Aplica las siguientes reglas:

- **Cálculo de precio y duración:** cada cita es una combinación de un servicio base (ej. manicura BIAB) y extras (ej. francesa, retirada de gel, diseño en varias uñas). El sistema calcula el precio y la duración totales, incluyendo extras cuyo precio depende del número de uñas.
- **Búsqueda de huecos:** solo se muestran los huecos en los que un técnico trabaja y tiene libre todo el tiempo que dura el servicio.
- **Prevención de solapamientos:** un técnico no puede tener dos citas que coincidan en el tiempo.
- **Política de cancelación:** una cita solo puede cancelarse hasta 24 horas antes. Al cancelar, el hueco se libera automáticamente.

### Catálogo de ejemplo

| Servicio base | Precio | Duración |
|---|---|---|
| Manicura simple | 25 € | 45 min |
| Manicura japonesa | 35 € | 60 min |
| Manicura BIAB | 40 € | 75 min |
| Extensiones | 65 € | 120 min |
| Pedicura simple | 35 € | 60 min |
| Pedicura japonesa | 45 € | 75 min |
| Pedicura BIAB | 45 € | 80 min |

| Extra | Precio | Duración |
|---|---|---|
| Francesa / Cromo / Ombré | +10 € | +15 min |
| Cat eye | +7 € | +10 min |
| Diseño (por uña) | +2 € | +5 min |
| Reparación (por uña) | +3 € | +10 min |
| Retirada de gel o BIAB | +15 € | +20 min |

### Casos de uso principales

- **Consultar el catálogo:** ver los servicios base y los extras con sus precios y duraciones.
- **Calcular precio y duración:** obtener el total de la combinación elegida.
- **Consultar disponibilidad:** ver los huecos libres de una fecha con duración suficiente para el servicio elegido.
- **Reservar una cita:** confirmar un hueco con un técnico; el sistema impide los solapamientos.
- **Cancelar una cita:** permitido solo hasta 24 h antes; el hueco queda libre de nuevo.
- **Consultar la agenda del día:** cada técnico ve sus citas de una fecha.

---

## 2. Justificación NIST SP 800-145

La aplicación aprovecha las cinco características esenciales del Cloud Computing definidas por el NIST:

| Característica | Aplicación en el proyecto |
|---|---|
| **Autoservicio bajo demanda** | El salón puede desplegar, ampliar o reducir los recursos (instancias, base de datos) de forma automática mediante código (Terraform) y pipelines de CI/CD, sin intervención manual del proveedor. |
| **Acceso amplio a la red** | Los clientes reservan desde cualquier dispositivo (móvil, tablet, ordenador) a través de Internet mediante una API REST sobre HTTP, a cualquier hora, sin depender de que alguien responda mensajes. |
| **Asignación común de recursos** | La aplicación se ejecuta sobre la infraestructura compartida del proveedor cloud, que reparte sus recursos físicos entre muchos clientes. El salón no necesita comprar ni mantener servidores propios. |
| **Rápida elasticidad** | La demanda del salón tiene picos claros: viernes por la tarde, sábados y fechas previas a festivos, bodas o Navidad, frente a mañanas entre semana con poca actividad. Los servicios en contenedores pueden escalar para atender los picos y reducirse en los periodos tranquilos. |
| **Servicio medido** | El proveedor mide el uso de cómputo, almacenamiento y red, y el salón paga solo por lo que consume. En los periodos de poca demanda el coste se reduce. |

---

## 3. Mapeo de actores NIST SP 500-292

| Actor | Quién es en este proyecto |
|---|---|
| **Consumidor cloud** | El salón de uñas, que contrata los servicios cloud para ejecutar su aplicación. Indirectamente, sus clientes y técnicos usan la aplicación desplegada. |
| **Proveedor cloud** | El proveedor de infraestructura donde se despliega la aplicación (nube pública con capa gratuita o créditos de estudiante, o nube privada propia), en una región de la Unión Europea. |
| **Intermediario (*broker*)** | No se utiliza en esta versión: el salón contrata directamente al proveedor. Podría aparecer si el salón usara un servicio que gestione varios proveedores o un marketplace de software. |
| **Auditor** | Entidad independiente que puede evaluar la seguridad y el cumplimiento normativo. Es relevante porque la aplicación almacena datos personales de clientes (nombre, email e historial de citas), sujetos al RGPD, cuya autoridad de control en España es la AEPD. |
| **Operador (*carrier*)** | Los operadores de telecomunicaciones y proveedores de Internet que conectan a los clientes y al salón con la infraestructura del proveedor cloud. |

### Impacto económico

- **De CapEx a OpEx:** el salón no realiza una inversión inicial en servidores; paga un coste operativo mensual proporcional al uso.
- **Pago por uso:** gracias a la elasticidad, en los periodos de poca demanda el coste es menor que el de un servidor propio dimensionado para los picos.
- **Ahorro de tiempo del personal:** las horas que antes se dedicaban a responder mensajes de Instagram se pueden dedicar a atender clientes.
- **Menos pérdidas de clientes:** la reserva inmediata evita perder clientes por respuestas lentas y reduce los errores de agenda.

---

## 4. Arquitectura

La aplicación sigue una arquitectura de microservicios desacoplados que se comunican mediante una API REST.

```mermaid
flowchart TD
    APP["App cliente"]
    CAT["Servicio de Catálogo"]
    APT["Servicio de Citas"]
    DB[("Base de datos PostgreSQL")]

    APP -- "REST / HTTP (JSON)" --> CAT
    APP -- "REST / HTTP (JSON)" --> APT
    APT -- "REST / HTTP (JSON)" --> CAT
    APT -- "SQL" --> DB
```

### Componentes

| Componente | Responsabilidad |
|---|---|
| **Servicio de Catálogo** | Gestiona los servicios base y los extras. Calcula el precio y la duración totales de una combinación. El catálogo está definido en el código, ya que cambia muy poco. |
| **Servicio de Citas** | Gestiona los técnicos y sus horarios, calcula los huecos disponibles, crea citas sin solapamientos y aplica la política de cancelación. Consulta al Servicio de Catálogo para conocer la duración de los servicios. |
| **PostgreSQL** | Capa de persistencia del Servicio de Citas. Almacena las citas, que se conservan aunque se reinicien los contenedores. |

### Protocolos de comunicación

| Origen → Destino | Protocolo |
|---|---|
| App cliente → Catálogo / Citas | REST sobre HTTP, con datos en JSON |
| Citas → Catálogo | REST sobre HTTP, con datos en JSON |
| Citas → PostgreSQL | SQL sobre TCP |

### Arquitectura de despliegue

```mermaid
flowchart LR
    DEV["Push a main"] --> CI["GitHub Actions: CI<br/>lint, tests, imágenes"]
    CI --> GHCR[("GitHub Container Registry<br/>imágenes sha-xxxxxxx")]
    CI --> CD["GitHub Actions: CD<br/>auditoría terraform plan"]
    CD -- "OIDC + az vm run-command" --> VM
    STATE[("Azure Storage<br/>estado de Terraform")] -. "lectura y bloqueo" .- CD
    USER["Usuarios"] -- "HTTP 8001 / 8002" --> NSG["nsg-public"]
    NSG --> VM
    subgraph AZ["Azure spaincentral"]
        NSG
        VM["VM Ubuntu<br/>catalog, appointments, db"]
        DISK[("Disco gestionado<br/>datos de PostgreSQL")]
        VM --- DISK
    end
    GHCR -- "docker compose pull" --> VM
```

1. Cada `push` a `main` ejecuta CI, que publica las imágenes con la etiqueta del commit.
2. CD comprueba con `terraform plan` que la infraestructura no tiene deriva.
3. CD sustituye los contenedores de la VM por la nueva versión y comprueba `/health`.

---

## 5. Especificación de la API REST

### Servicio de Catálogo

| Método | Ruta | Descripción |
|---|---|---|
| `GET` | `/services` | Lista los servicios base |
| `GET` | `/extras` | Lista los extras |
| `POST` | `/quote` | Calcula el precio y la duración de una combinación |

**Ejemplo — `POST /quote`**

Petición:
```json
{
  "service_id": "manicura-biab",
  "extras": [
    { "extra_id": "francesa" },
    { "extra_id": "diseno", "nails": 2 }
  ]
}
```

Respuesta `200 OK`:
```json
{
  "total_price": 54,
  "total_duration_minutes": 100
}
```

### Servicio de Citas

| Método | Ruta | Descripción |
|---|---|---|
| `GET` | `/technicians` | Lista los técnicos |
| `GET` | `/availability?date=2026-11-14&duration=100` | Huecos libres de una fecha con duración suficiente |
| `POST` | `/appointments` | Crea una cita |
| `DELETE` | `/appointments/{id}` | Cancela una cita (solo hasta 24 h antes) |
| `GET` | `/technicians/{id}/appointments?date=2026-11-14` | Agenda de un técnico en una fecha |

**Ejemplo — `GET /availability?date=2026-11-14&duration=100`**

Respuesta `200 OK` (fragmento; se devuelve un hueco cada 15 minutos para cada técnico libre):
```json
[
  { "technician_id": 1, "start": "2026-11-14T10:00:00", "end": "2026-11-14T11:40:00" },
  { "technician_id": 1, "start": "2026-11-14T10:15:00", "end": "2026-11-14T11:55:00" },
  { "technician_id": 2, "start": "2026-11-14T10:00:00", "end": "2026-11-14T11:40:00" }
]
```

**Ejemplo — `POST /appointments`**

Petición:
```json
{
  "client_name": "Laura Pérez",
  "client_email": "laura@example.com",
  "technician_id": 1,
  "service_id": "manicura-biab",
  "extras": [{ "extra_id": "francesa" }, { "extra_id": "diseno", "nails": 2 }],
  "start": "2026-11-14T10:00:00"
}
```

Respuesta `201 Created`:
```json
{
  "id": 42,
  "client_name": "Laura Pérez",
  "client_email": "laura@example.com",
  "technician_id": 1,
  "start": "2026-11-14T10:00:00",
  "end": "2026-11-14T11:40:00",
  "total_price": 54,
  "status": "confirmed"
}
```

Respuesta `409 Conflict` si el hueco ya está ocupado:
```json
{ "error": "El técnico ya tiene una cita en ese horario" }
```

**Ejemplo — `DELETE /appointments/42`**

- `204 No Content` si la cancelación se realiza con más de 24 h de antelación.
- `422 Unprocessable Entity` si faltan menos de 24 h:
```json
{ "error": "Las citas solo pueden cancelarse hasta 24 horas antes" }
```

---

## 6. Ejecución en local

Requisitos: Docker con Docker Compose.

```bash
cp .env.example .env
docker compose up --build -d
docker compose ps
```

| Servicio | URL | Documentación interactiva |
|---|---|---|
| Catálogo | http://localhost:8001 | http://localhost:8001/docs |
| Citas | http://localhost:8002 | http://localhost:8002/docs |

Ejemplo de reserva:

```bash
curl -X POST localhost:8002/appointments -H 'Content-Type: application/json' -d '{"client_name": "Laura Pérez", "client_email": "laura@example.com", "technician_id": 1, "service_id": "manicura-biab", "extras": [{"extra_id": "francesa"}, {"extra_id": "diseno", "nails": 2}], "start": "2026-12-14T10:00:00"}'
```

Para parar el entorno: `docker compose down` (los datos se conservan en el volumen `db-data`).

### Orquestación (`compose.yaml`)

| Contenedor | Imagen | Puerto |
|---|---|---|
| `catalog` | Construida desde `services/catalog/Dockerfile` | 8001 |
| `appointments` | Construida desde `services/appointments/Dockerfile` | 8002 |
| `db` | `postgres:17-alpine` | No se expone fuera de la red interna |

- **Red interna aislada (`backend`)**: los contenedores se comunican por nombre (`http://catalog:8000`, `db:5432`).
- **Volumen persistente (`db-data`)**: los datos de PostgreSQL sobreviven a `docker compose down` y a los reinicios.
- **Variables de entorno**: las credenciales se leen de `.env`, que no se versiona. `.env.example` muestra las variables necesarias sin credenciales reales.
- **Orden de arranque**: el Servicio de Citas espera a que PostgreSQL esté listo (`healthcheck` con `pg_isready`).

### Tests

```bash
cd services/catalog          # o services/appointments
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements-dev.txt
pytest
```

Los tests de integración con PostgreSQL (`tests/test_db_store.py`) se ejecutan cuando la variable `TEST_DATABASE_URL` apunta a una base de datos de pruebas; en la integración continua se ejecutan siempre.

---

## 7. Contenedores

Cada microservicio tiene su propio `Dockerfile` de producción:

- **Construcción multietapa**: la primera etapa instala las dependencias en un entorno virtual (`/opt/venv`); la imagen final solo copia ese entorno y el código de la aplicación, sin herramientas de compilación ni caché de `pip`.
- **Imagen base `python:3.13-slim`**: versión oficial reducida de Debian. Es mucho más pequeña que `python:3.13` (cerca de 1 GB) y, a diferencia de las imágenes Alpine, usa glibc, la biblioteca para la que se publican la mayoría de paquetes precompilados de Python, lo que evita problemas de compatibilidad con librerías que tienen partes compiladas (`psycopg`, `uvloop`). La imagen final del catálogo ocupa unos 60 MB comprimida.
- **Usuario no root**: la aplicación se ejecuta con el usuario sin privilegios `appuser` (UID 10001).
- **Caché de capas**: `requirements.txt` se copia e instala antes que el código, por lo que un cambio en el código no reinstala las dependencias.
- **Puerto expuesto**: `EXPOSE 8000`.
- **`.dockerignore`**: excluye el entorno virtual, los tests y las cachés locales de la imagen.

---

## 8. Integración continua

El workflow [`.github/workflows/ci.yml`](.github/workflows/ci.yml) se ejecuta en cada `push` y `pull_request` a `main`:

| Job | Qué hace |
|---|---|
| **Linters** | `ruff` sobre el código Python y `hadolint` sobre los dos `Dockerfile`. |
| **Tests** | Ejecuta `pytest` en cada servicio. Levanta un PostgreSQL temporal para los tests de integración. |
| **Imagen** | Construye las imágenes de los dos servicios. En `main` las publica en GitHub Container Registry, etiquetadas con el hash del commit (`sha-…`) y `latest`, y con la versión semántica al crear una etiqueta `v*`. Solo se ejecuta si los linters y los tests pasan. |

Imágenes publicadas:

- [`ghcr.io/chaimaemoussaoui8/nail-booking-catalog`](https://github.com/ChaimaeMoussaoui8/nail-booking-cloud/pkgs/container/nail-booking-catalog)
- [`ghcr.io/chaimaemoussaoui8/nail-booking-appointments`](https://github.com/ChaimaeMoussaoui8/nail-booking-cloud/pkgs/container/nail-booking-appointments)

---

## 9. Infraestructura como código

La infraestructura se define con **Terraform** en la carpeta [`terraform/`](terraform/) y se despliega en **Microsoft Azure** (suscripción Azure for Students, región `spaincentral`).

### Estructura del código

| Archivo | Contenido |
|---|---|
| `providers.tf` | Versión de Terraform, proveedor `azurerm` y backend remoto. |
| `variables.tf` | Variables de entrada (región, rangos de red, tamaño de la VM, imágenes, credenciales). |
| `main.tf` | Recursos de red, cómputo y persistencia. |
| `outputs.tf` | IP pública, URLs de los servicios y comando SSH. |
| `cloud-init.sh.tftpl` | Script de arranque de la VM: instala Docker, monta el disco de datos y levanta los contenedores. |
| `terraform.tfvars.example` | Ejemplo de los valores secretos. El archivo real `terraform.tfvars` está en `.gitignore`. |

### Arquitectura desplegada

```
Internet
   |
   |  8001, 8002 (cualquier origen)      22 (solo IP de administración)
   v
+----------------------------------------------------------------+
| VNet vnet-nail-booking  10.0.0.0/16                            |
|                                                                |
|  +-----------------------------+   +-------------------------+ |
|  | snet-public  10.0.1.0/24    |   | snet-private 10.0.2.0/24| |
|  | nsg-public, rt-public       |   | nsg-private, rt-private | |
|  |                             |   | sin salida a Internet   | |
|  |  VM vm-nail-booking         |   +-------------------------+ |
|  |  Ubuntu 24.04 + Docker      |                               |
|  |  catalog | appointments | db|                               |
|  +--------------+--------------+                               |
+-----------------|----------------------------------------------+
                  |
        disk-nail-booking-data (disco gestionado, datos de PostgreSQL)
```

**Capa de red**

- Red virtual `10.0.0.0/16` con una subred pública (`10.0.1.0/24`) y una subred privada (`10.0.2.0/24`).
- Tablas de rutas: la pública tiene salida a Internet; la privada tiene la ruta `0.0.0.0/0` con destino `None`, por lo que no tiene salida a Internet.
- Grupos de seguridad con mínimo privilegio:
  - `nsg-public`: permite SSH (22) solo desde la IP de administración, permite los puertos de la API (8001 y 8002) y deniega el resto del tráfico entrante.
  - `nsg-private`: solo permite PostgreSQL (5432) desde la subred pública y deniega el resto.

**Capa de cómputo (IaaS)**

- Máquina virtual Linux (`Standard_B2ts_v2`, Ubuntu 24.04) con IP pública estática y acceso solo por clave SSH.
- Al arrancar, el script `cloud-init` instala Docker y levanta los tres contenedores con Docker Compose, usando las imágenes publicadas en GitHub Container Registry en el Hito 2.

**Capa de persistencia**

- Disco gestionado de Azure (`disk-nail-booking-data`, 8 GB) conectado a la VM y montado en `/data`. PostgreSQL guarda ahí sus datos, por lo que se conservan aunque se reinicien los contenedores.

### Estado remoto y secretos

- El estado de Terraform se guarda en un **Azure Storage Account** (`tfstatenail3433`, contenedor `tfstate`), creado antes con la CLI de Azure. Azure Blob Storage aplica un bloqueo (*lease*) sobre el archivo de estado durante cada operación, lo que evita que dos ejecuciones lo modifiquen a la vez (mensajes `Acquiring state lock` y `Releasing state lock`).
- La contraseña de la base de datos se declara como variable `sensitive` y su valor está en `terraform.tfvars`, que no se sube a Git. También se excluyen `.terraform/` y los archivos `*.tfstate`.

### Ejecución

```bash
az login --use-device-code
cd terraform
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform plan
terraform apply
```

### Experimento del patrón reconciliador

**1. Estado deseado.** `terraform apply` crea los 17 recursos y muestra las salidas.

![terraform apply](docs/hito3/01-apply.png)

La aplicación responde desde la IP pública de Azure:

```
$ curl http://158.158.46.225:8002/technicians
[{"id":1,"name":"Ana"},{"id":2,"name":"Sara"}]
$ curl http://158.158.46.225:8001/services
[{"id":"manicura-simple","name":"Manicura simple","price":25,"duration":45}, ...]
```

![Aplicación funcionando](docs/hito3/02-app.png)

**2. Deriva manual.** Se modifica a mano, fuera de Terraform, la regla `allow-ssh-admin` del grupo `nsg-public`, cambiando el origen de `172.166.156.102/32` a cualquier origen (`*`). Así se simula un error habitual: abrir SSH a todo Internet. El cambio se hizo primero desde el portal web de Azure y se repitió para las capturas con la CLI de Azure:

```bash
az network nsg rule update --resource-group rg-nail-booking --nsg-name nsg-public --name allow-ssh-admin --source-address-prefixes "*"
```

![Regla antes del cambio](docs/hito3/03-portal-antes.png)

**3. Detección.** `terraform plan` compara el estado real con el código y detecta la diferencia:

```
  # azurerm_network_security_group.public will be updated in-place
  ...
      - name                  = "allow-ssh-admin"
      - source_address_prefix = "*"
  ...
      + name                  = "allow-ssh-admin"
      + source_address_prefix = "172.166.156.102/32"
  ...
Plan: 0 to add, 1 to change, 0 to destroy.
```

Azure guarda las reglas como un conjunto, por eso el plan muestra las tres reglas eliminadas y añadidas de nuevo, aunque solo cambia el origen de la regla SSH.

![terraform plan con deriva](docs/hito3/05-plan-deriva.png)

**4. Reconciliación.** `terraform apply` devuelve la regla al estado definido en el código. Después, un nuevo `terraform plan` confirma que no hay diferencias:

```
Apply complete! Resources: 0 added, 1 changed, 0 destroyed.

$ terraform plan
No changes. Your infrastructure matches the configuration.
```

![terraform apply reconcilia](docs/hito3/06-apply-reconcilia.png)

![Sin cambios](docs/hito3/07-sin-cambios.png)

### Destrucción

Al terminar, `terraform destroy` elimina todos los recursos para no consumir crédito. El backend de estado (`rg-tfstate`) se mantiene.

La primera ejecución eliminó 16 recursos, pero el grupo de recursos no se pudo borrar: contenía el disco del sistema de la primera VM fallida, que Terraform no gestionaba. El proveedor `azurerm` impide por defecto borrar un grupo que contiene recursos no gestionados (`prevent_deletion_if_contains_resources`). Tras eliminar ese disco con `az disk delete`, una segunda ejecución terminó la destrucción:

```
Destroy complete! Resources: 1 destroyed.
```

![terraform destroy](docs/hito3/08-destroy.png)

### Problemas encontrados

- La política de Azure for Students solo permite algunas regiones (`spaincentral`, `germanywestcentral`, `italynorth`, `polandcentral`, `austriaeast`), por lo que se usa `spaincentral`.
- El tamaño `Standard_B2ats_v2` no tenía capacidad disponible en la región. Se cambió a `Standard_B2ts_v2` mediante la variable `vm_size`. La VM fallida quedó creada en Azure pero no en el estado, por lo que se eliminó con `az vm delete` antes de volver a ejecutar `terraform apply`.

---


## 10. Despliegue continuo

El despliegue continuo conecta las imágenes publicadas en GitHub Container Registry (Hito 2) con la infraestructura de Azure creada con Terraform (Hito 3). Se define en [`.github/workflows/cd.yml`](.github/workflows/cd.yml) y usa el script [`deploy/deploy.sh`](deploy/deploy.sh).

### Flujo del pipeline

```
push a main
     |
     v
+-----------+   éxito    +--------------------------+   sin deriva   +---------------------------+
|    CI     | ---------> | Auditoría del Reconciler | -------------> | Despliegue                |
| lint,     |            | terraform plan           |                | reemplazo inmutable       |
| tests,    |            | -detailed-exitcode       |                | sha-xxxxxxx en la VM      |
| imágenes  |            +--------------------------+                +---------------------------+
+-----------+                       |                                             |
     |                              | deriva                                      v
     | fallo o cancelado            v                                   Verificación desde Internet
     v                     Despliegue detenido                          (curl a la IP pública)
CD omitido
```

- **Activación automática**: el workflow se dispara con `workflow_run` cuando termina el workflow `CI` en la rama `main`. Solo continúa si CI terminó con éxito y fue un `push`; si CI falla o se cancela, el CD se omite. También se puede lanzar a mano con `workflow_dispatch`.
- **Concurrencia**: el grupo `cd-production` impide que dos despliegues se ejecuten a la vez.

### Auditoría del Reconciler

El primer job ejecuta `terraform plan -detailed-exitcode` contra el estado remoto antes de desplegar:

| Código de salida | Significado | Acción |
|---|---|---|
| `0` | La infraestructura coincide con el código | Continúa el despliegue |
| `2` | Hay deriva (cambio manual fuera de Terraform) | Se detiene el despliegue con un error |
| `1` | Error de Terraform | Se detiene el despliegue |

Se ha elegido **detener** el despliegue en lugar de reconciliar automáticamente: un cambio manual puede ser un error o una intervención urgente, y es una persona quien decide si se revierte con `terraform apply`. Así la identidad del pipeline no necesita permisos de escritura sobre la red.

### Estrategia de actualización: reemplazo inmutable

- CI publica cada imagen con la etiqueta del commit (`sha-xxxxxxx`), que nunca se reutiliza. El CD despliega siempre esa etiqueta, nunca `latest`, por lo que cada versión desplegada se puede identificar y repetir.
- El script `deploy.sh` se ejecuta dentro de la VM con `az vm run-command`, a través de la API de Azure. No hace falta abrir el puerto SSH a los runners de GitHub.
- Pasos del script:
  1. Guarda la etiqueta anterior y escribe la nueva en `/opt/nail-booking/.env`.
  2. Descarga las imágenes nuevas (`docker compose pull`) **antes** de parar nada, para reducir la caída del servicio a unos segundos.
  3. Sustituye los contenedores `catalog` y `appointments` por otros nuevos (`docker compose up -d --no-deps`). La base de datos no se reinicia.
  4. Comprueba durante 60 segundos que `/services` y `/technicians` responden.
  5. Si no responden, vuelve a la etiqueta anterior (**rollback**) y el job falla.
- Al final, el pipeline comprueba desde Internet que los dos servicios responden en la IP pública.

### Seguridad y secretos

**Autenticación sin contraseñas (OIDC).** GitHub Actions inicia sesión en Azure con un token OIDC de corta duración. La identidad `gh-nail-booking-cd` solo acepta tokens de este repositorio y de la rama `main` (credencial federada `repo:ChaimaeMoussaoui8@337455372/nail-booking-cloud@1414693075:ref:refs/heads/main`, que incluye los identificadores numéricos de la cuenta y del repositorio). No existe ninguna clave de Azure guardada.

**GitHub Secrets.** Todos los valores sensibles están en *Repository secrets* y se pasan a Terraform como variables `TF_VAR_*`:

| Secreto | Uso |
|---|---|
| `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID` | Inicio de sesión OIDC en Azure |
| `TF_VAR_DB_PASSWORD` | Contraseña de PostgreSQL |
| `TF_VAR_ADMIN_CIDR` | IP permitida para SSH |
| `SSH_PUBLIC_KEY` | Clave pública de la VM |

![Secretos del repositorio](docs/hito4/02-secrets.png)

**Mínimo privilegio (IAM).** La identidad del pipeline tiene solo tres roles, cada uno limitado al recurso que necesita:

| Rol | Ámbito | Para qué |
|---|---|---|
| `Reader` | Grupo `rg-nail-booking` | Leer los recursos en `terraform plan` |
| `Virtual Machine Contributor` | Solo la VM `vm-nail-booking` | Ejecutar `deploy.sh` con `run-command` |
| `Storage Blob Data Contributor` | Solo el contenedor `tfstate` | Leer el estado y crear el bloqueo |

No puede crear, modificar ni borrar redes, reglas de seguridad ni otros recursos, ni acceder al resto de la suscripción. El backend de Terraform usa autenticación de Microsoft Entra ID (`use_azuread_auth = true`) en lugar de las claves de la cuenta de almacenamiento.

![Roles de la identidad del pipeline](docs/hito4/01-roles-iam.png)

### Cumplimiento del RGPD

- Todos los recursos, incluido el estado de Terraform y el disco con los datos de PostgreSQL, están en la región **`spaincentral`** (Madrid, España), dentro de la Unión Europea.
- La variable `location` tiene una validación que **rechaza cualquier región fuera de la UE**: `terraform plan` falla con el mensaje "La región debe estar en la Unión Europea (RGPD)".
- Todos los recursos llevan la etiqueta `data-residency = eu`.

```hcl
validation {
  condition     = contains(["spaincentral", "germanywestcentral", "italynorth", "polandcentral", "austriaeast", "francecentral", "westeurope", "northeurope", "swedencentral"], var.location)
  error_message = "La región debe estar en la Unión Europea (RGPD)."
}
```

### Evidencias

**1. Infraestructura creada** en `spaincentral` con `terraform apply`.

![terraform apply](docs/hito4/00-apply.png)

**2. CD omitido cuando CI no termina con éxito.** Al cancelar CI, el CD no despliega.

![CD omitido](docs/hito4/03-cd-omitido.png)

**3. Despliegue correcto.** La auditoría no detecta deriva y se despliega la imagen del commit.

![CD correcto](docs/hito4/04-cd-ok.png)

![Salida del despliegue](docs/hito4/05-deploy-ok.png)

En el log se ve la etiqueta inmutable `sha-c8fe336` en los contenedores y los secretos ocultos (`***`):

![Etiqueta desplegada y secretos ocultos](docs/hito4/05b-deploy-tag.png)

**4. Deriva detectada.** Se cambia a mano el origen de la regla SSH del grupo `nsg-public`:

```bash
az network nsg rule update --resource-group rg-nail-booking --nsg-name nsg-public --name allow-ssh-admin --source-address-prefixes "*"
```

Al volver a ejecutar el CD, la auditoría falla y el despliegue no se ejecuta.

![Deriva detectada](docs/hito4/06-drift-detectado.png)

**5. Reconciliación.** `terraform apply` devuelve la regla al estado del código (1 recurso modificado):

![terraform apply reconcilia](docs/hito4/06b-apply-reconcilia.png)

Después, el CD vuelve a pasar la auditoría y despliega:

![Historial del CD](docs/hito4/07-cd-reconciliado.png)

El historial de ejecuciones del CD resume el experimento:

| Ejecución | Resultado | Qué demuestra |
|---|---|---|
| #1 y #2 | Omitido | El CD no se ejecuta si CI no termina con éxito |
| #3 | Correcto | Despliegue normal sin deriva |
| #4 | Fallido | Deriva detectada, despliegue detenido |
| #5 | Correcto | Tras reconciliar con `terraform apply`, el despliegue vuelve a funcionar |

La infraestructura se mantiene activa para el Hito 5 (pruebas de carga) y se destruirá con `terraform destroy` al terminarlo.

### Problemas encontrados

- La cuenta de Microsoft se bloqueó temporalmente por inicios de sesión desde varias ubicaciones (equipo local y Codespace). Para no repetirlo, la parte de Azure se ha hecho desde **Azure Cloud Shell**, que ya tiene la sesión iniciada.
- El primer intento del CD falló con `AADSTS700213: No matching federated identity record found`: GitHub envía ahora el *subject* del token OIDC con los identificadores numéricos de la cuenta y del repositorio. Se añadió una credencial federada con ese formato.
- Los runners de GitHub tardaron más de lo normal en asignarse (trabajos en estado *Queued*). No era un error del workflow.

---

## 11. Observabilidad y pruebas de carga

### Comprobación de salud (`/health`)

Cada microservicio expone un endpoint `/health`:

| Servicio | Qué comprueba | Respuesta |
|---|---|---|
| Catálogo (`:8001/health`) | Que el proceso responde | `200` `{"status": "ok", "service": "catalog"}` |
| Citas (`:8002/health`) | La conexión con PostgreSQL (`SELECT 1`) y que el Catálogo responde | `200` si todo está bien, `503` si falla alguna dependencia |

Ejemplo de respuesta del Servicio de Citas:

```json
{"status": "ok", "service": "appointments", "checks": {"database": "ok", "catalog": "ok"}}
```

Si falla una dependencia, la respuesta indica cuál:

```json
{"status": "error", "service": "appointments", "checks": {"database": "ok", "catalog": "error"}}
```

Respuesta de los dos servicios desplegados en Azure:

![Health checks en Azure](docs/hito5/00-health.png)

El endpoint se usa en tres sitios:

- **Docker**: los dos `Dockerfile` tienen una instrucción `HEALTHCHECK` que llama a `/health` cada 30 segundos. Si falla tres veces seguidas, Docker marca el contenedor como `unhealthy`.
- **Despliegue**: `deploy/deploy.sh` espera a que los dos `/health` respondan antes de dar el despliegue por bueno; si no, vuelve a la versión anterior.
- **Pipeline de CD**: el último paso comprueba los dos `/health` desde Internet.

### Logs estructurados en JSON

Los dos servicios escriben sus logs en `stdout` en formato JSON, una línea por evento (`app/logs.py`). Cada petición HTTP genera una línea con el método, la ruta, el código de estado y la duración:

```json
{"timestamp": "2026-12-30T17:24:49.754972+00:00", "level": "INFO", "service": "catalog", "logger": "catalog", "message": "request", "method": "GET", "path": "/health", "status": 200, "duration_ms": 1.73}
```

- Los mensajes del propio servidor (Uvicorn) también salen en JSON, y se desactiva su log de acceso para no duplicar líneas.
- Las respuestas `5xx` se registran con nivel `ERROR`, y las excepciones incluyen la traza en el campo `exception`.
- Como cada línea es un objeto JSON, los logs se pueden filtrar por campo (por ejemplo, todas las peticiones con `status` 503 o con `duration_ms` mayor de 500).

Los logs se consultan desde el portal de Azure, sin abrir SSH, con *Ejecutar comando* (`RunShellScript`) sobre la VM:

```bash
az vm run-command invoke -g rg-nail-booking -n vm-nail-booking --command-id RunShellScript \
  --scripts "cd /opt/nail-booking && docker compose logs --tail 20 catalog appointments"
```

![Logs JSON en Azure](docs/hito5/01-logs-json.png)

En la captura se ven las llamadas a `/health` que hace el `HEALTHCHECK` de Docker cada 30 segundos en cada contenedor.

### Pruebas de carga

La prueba usa [k6](https://k6.io), una herramienta de código abierto. El script [`loadtest/k6.js`](loadtest/k6.js) simula usuarios concurrentes contra la IP pública. Cada usuario virtual hace en paralelo cuatro peticiones (lista de servicios, presupuesto, técnicos y disponibilidad) y espera un segundo.

| Fase | Duración | Usuarios concurrentes |
|---|---|---|
| Subida | 30 s | 0 a 20 |
| Carga normal | 1 min | 20 |
| Subida | 30 s | 20 a 100 |
| Carga alta | 1 min | 100 |
| Subida | 30 s | 100 a 300 |
| Sobrecarga | 1 min | 300 |
| Bajada | 30 s | 300 a 0 |

Objetivos (*thresholds*): menos de un 1 % de errores, p95 por debajo de 500 ms y p99 por debajo de 1 s.

Ejecución:

```bash
docker run --rm -i -e HOST=<ip-publica> grafana/k6 run - < loadtest/k6.js
```

### Resultados

Prueba ejecutada el 30 de diciembre de 2026 contra la VM `Standard_B2ts_v2` (2 vCPU, 1 GiB de RAM) en `spaincentral`, durante 5 min 29 s y con un máximo de 300 usuarios concurrentes.

| Métrica | Valor | Objetivo |
|---|---|---|
| Peticiones totales | 35 588 | |
| Peticiones por segundo (RPS) | 108 | |
| Latencia mediana | 27 ms | |
| Latencia media | 251 ms | |
| Latencia p90 | 135 ms | |
| Latencia p95 | 282 ms | < 500 ms: cumple |
| Latencia p99 | 5,12 s | < 1 s: no cumple |
| Latencia máxima | 60 s (tiempo de espera de k6) | |
| Tasa de errores (vista por k6) | 9,27 % (3 301 peticiones) | < 1 %: no cumple |

![Resultado de k6](docs/hito5/02-k6-resultado.png)

![Ejecución de k6](docs/hito5/03-k6-ejecucion.png)

Para separar los errores de la aplicación de los de red, se contaron los códigos de estado registrados en los logs JSON de los contenedores, y se consultó el uso de CPU de la VM en Azure Monitor:

| Códigos registrados por la aplicación | Número |
|---|---|
| `200` | 32 374 |
| `500` | 81 |

| Minuto (UTC) | Fase | CPU media | CPU máxima |
|---|---|---|---|
| 19:47 | 20 usuarios | 1,8 % | 1,8 % |
| 19:48 | de 20 a 100 usuarios | 15,4 % | 20,2 % |
| 19:49 | 100 usuarios | 37,5 % | 54,9 % |
| 19:50 | de 100 a 300 usuarios | 72,1 % | 83,9 % |
| 19:51 | 300 usuarios y bajada | 11,1 % | 14,7 % |

![Códigos de estado y CPU](docs/hito5/04-estados-cpu.png)

### Análisis

- **Carga normal y alta (20 y 100 usuarios).** El sistema responde bien: la mediana es de 27 ms y el p95 de 282 ms, dentro del objetivo. La CPU no pasa del 55 %.
- **Sobrecarga (300 usuarios).** Aparece una cola de peticiones lentas: el p99 sube a 5,12 s y algunas peticiones llegan al límite de 60 s de k6. La CPU llega al 84 %.
- **Origen de los errores.** De las 3 301 peticiones fallidas, la aplicación solo devolvió 81 respuestas `500` (0,23 % del total). El resto (unas 3 220) no llegaron a recibir respuesta: se agotó el tiempo de espera o se cortó la conexión mientras esperaban en la cola de Uvicorn. Es decir, el servidor se satura antes de fallar.
- **Causa de los `500`.** El log JSON del error muestra `psycopg.OperationalError: failed to resolve host 'db': Temporary failure in name resolution` en `/availability`. El Servicio de Citas abre **una conexión nueva a PostgreSQL en cada petición**, lo que obliga a resolver el nombre `db` en el DNS interno de Docker cientos de veces por segundo; con 300 usuarios esa resolución falla de forma puntual.
- **Cuello de botella.** No es solo la CPU (no llega al 100 %), sino el diseño de concurrencia: un único proceso de Uvicorn por servicio y una conexión a la base de datos por petición. La infraestructura es una sola VM, sin autoescalado, por lo que no hay elasticidad ante el pico.

**Mejoras propuestas:**

1. Usar un *pool* de conexiones a PostgreSQL (`psycopg_pool`) para reutilizar conexiones y eliminar las resoluciones DNS repetidas.
2. Ejecutar varios procesos de Uvicorn por servicio (`--workers`).
3. Escalar horizontalmente: varias VM detrás de un balanceador (Virtual Machine Scale Sets) o un servicio PaaS de contenedores con autoescalado, como Azure Container Apps.

---

## 12. Gestión del proyecto

### Estrategia de ramas

- `main`: rama principal, siempre estable.
- `feature/<nombre>`: una rama por funcionalidad o tarea (ej. `feature/catalog-quote`). Se integra en `main` mediante *Pull Request*.

### Convención de commits

Se siguen los commits semánticos:

- `feat:` nueva funcionalidad
- `fix:` corrección de errores
- `docs:` cambios en la documentación
- `refactor:` cambios internos sin modificar el comportamiento
- `ci:` cambios en la integración continua

### Tablero y backlog

- El backlog se gestiona en **GitHub Projects**, con vistas agrupadas por *Milestones* (Hito 1 a Hito 5).
- Las historias de usuario se registran como *GitHub Issues* con la etiqueta `user-story`, criterios de aceptación y una lista de tareas.
- Plantillas: `.github/ISSUE_TEMPLATE/user_story.md` y `.github/PULL_REQUEST_TEMPLATE.md`.

### Enlaces

- **Tablero del proyecto:** [Plataforma de citas](https://github.com/users/ChaimaeMoussaoui8/projects/1)
- **Historias de usuario:** [Issues con la etiqueta `user-story`](https://github.com/ChaimaeMoussaoui8/nail-booking-cloud/issues?q=label%3Auser-story)
- **Milestones:** [Hito 1 a Hito 5](https://github.com/ChaimaeMoussaoui8/nail-booking-cloud/milestones)
- **Pull requests:** [Historial de integración de ramas](https://github.com/ChaimaeMoussaoui8/nail-booking-cloud/pulls?q=is%3Apr)