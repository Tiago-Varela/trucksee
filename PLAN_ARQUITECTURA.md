# Plan de Arquitectura e Implementación — TruckSee

Plataforma logística B2B estilo Uber Freight que conecta **empresas dadoras de carga** con **camioneros freelancers**, construida como monorepo con **Flutter** (`/frontend-flutter`) y **Java 21 + Spring Boot 3 + Spring Security (JWT) + PostgreSQL/PostGIS** (`/backend-java`).

---

## 1. Arquitectura General

Adoptaremos un **Monolito Modular** en Spring Boot 3 (Java 21) consumido por una **única aplicación Flutter multi-rol**, respaldado por PostgreSQL + PostGIS (levantado localmente vía Docker Compose en la raíz del monorepo).

```mermaid
flowchart LR
    subgraph Flutter["App Flutter (Android / iOS / Web)"]
        Auth["Auth & Session State"]
        ShellC["Shell Empresa (COMPANY)"]
        ShellD["Shell Camionero (DRIVER)"]
    end

    subgraph Backend["Spring Boot 3 (Java 21)"]
        API["REST API /api/v1 (JSON + OpenAPI)"]
        WS["WebSocket / STOMP (Tracking & Eventos)"]
        Sec["Spring Security (JWT + RBAC)"]
        Match["Matching Engine"]
    end

    DB[("PostgreSQL 16 + PostGIS")]

    Flutter <-->|"HTTPS REST + Bearer JWT"| Sec
    Flutter <-->|"WSS STOMP (JWT Handshake)"| WS
    Sec --> API
    API --> Match
    API --> DB
    Match --> DB
    WS --> DB
```

### Comunicación Flutter ↔ Spring Boot
- **API REST versionada (`/api/v1/...`)**: Contrato documentado automáticamente con **Springdoc OpenAPI (Swagger UI)** para mantener alineados frontend y backend.
- **Autenticación Stateless con JWT (Access + Refresh Token)**:
  - **Access Token** de corta vida (15–30 min) con claims mínimos (`sub`, `role`, `profileComplete`).
  - **Refresh Token** de larga vida (7–30 días), persistido con hash en base de datos para permitir revocación de sesiones (logout o robo de token) y rotación en cada renovación.
  - En Flutter, un `AuthInterceptor` en **Dio** adjunta el `Bearer` token y, ante un `401`, refresca el token de forma transparente encolando las peticiones concurrentes. Los tokens se guardan en `flutter_secure_storage`.
- **Comunicación en Tiempo Real**:
  - **WebSocket (STOMP)** autenticado con JWT en el `CONNECT` para dos flujos clave:
    1. Notificar al chofer nuevas ofertas de carga y a la empresa cambios de estado del viaje.
    2. Transmitir las coordenadas GPS del viaje activo en tiempo real hacia el mapa de la empresa.
  - Cuando el chofer está `AVAILABLE` (sin viaje activo), reporta ubicación mediante `PATCH /api/v1/drivers/me/location` con throttling por tiempo/distancia (ej. cada 30 s o cada 250 m recorridos) para cuidar batería y datos.

### Manejo de los dos roles (`COMPANY` y `DRIVER`) en una sola app Flutter
- **Fuente única de verdad de sesión (`AuthController` / Riverpod)**: Al iniciar la app o loguearse, se valida la sesión y se consulta `GET /api/v1/auth/me`, que devuelve `role` (`COMPANY` | `DRIVER`) y si el perfil/camión está completo.
- **Enrutamiento declarativo con Guards (`go_router`)**:
  - Un único `GoRouter` reactivo redirige automáticamente según el estado de autenticación y el rol:
    - Sin sesión → `/login` o `/register` (con selector inicial *"Soy Empresa"* / *"Soy Camionero"*).
    - Rol `COMPANY` → `StatefulShellRoute` con navegación propia: *Mis Cargas*, *Publicar Carga*, *Mapa en Vivo*, *Perfil*.
    - Rol `DRIVER` → `StatefulShellRoute` con navegación propia: *Disponibilidad & Mapa*, *Ofertas*, *Viaje Activo*, *Mi Camión & Perfil*.
  - Si un usuario intenta navegar a una ruta del otro rol (ej. vía deep link o web URL), el guard lo redirige a su home correspondiente.
- **Autorización real en el servidor**: La separación en Flutter es puramente de UX. En Spring Boot cada endpoint valida rol con `@PreAuthorize("hasRole('COMPANY')")` / `@PreAuthorize("hasRole('DRIVER')")` y **propiedad del recurso** (una empresa solo opera sobre sus cargas; un chofer solo sobre sus camiones y viajes).

---

## 2. Diseño de Base de Datos (PostgreSQL + PostGIS)

Usaremos **UUID** como clave primaria (evita enumeración de IDs en APIs) y **Flyway** para migraciones SQL versionadas desde la primera tabla.

### Estrategia para coordenadas GPS en PostGIS
- Todas las coordenadas se almacenan como **`GEOGRAPHY(Point, 4326)`** (SRID `4326` = WGS 84, estándar GPS).
- **Por qué `GEOGRAPHY` y no `GEOMETRY`**: `GEOGRAPHY` realiza cálculos geodésicos reales sobre el esferoide terrestre y devuelve distancias directamente en **metros** (`ST_Distance`, `ST_DWithin`), sin distorsión ni necesidad de proyectar manualmente a zonas UTM.
- **Orden de coordenadas**: PostGIS y JTS (`org.locationtech.jts.geom.Point` con **Hibernate Spatial**) usan `(longitud, latitud)` = `(X, Y)`. Centralizaremos la creación de puntos en una única utilidad (`GeoPointFactory.of(lat, lng)`) para eliminar el riesgo de invertir coordenadas.
- **Índices espaciales `GIST`**: Obligatorios en `drivers.current_location`, `loads.origin_location` y `loads.destination_location` para que las búsquedas por radio escalen en milisegundos.

### Esquema de Tablas Principales

| Tabla | Columnas clave | Propósito y reglas de negocio |
| :--- | :--- | :--- |
| **`users`** | `id (UUID PK)`, `email (UNIQUE)`, `password_hash`, `role (COMPANY\|DRIVER\|ADMIN)`, `phone`, `is_active`, `created_at`, `updated_at` | Identidad base y credenciales. Se complementa con `refresh_tokens` (`id`, `user_id`, `token_hash`, `expires_at`, `revoked`). |
| **`companies`** | `id (UUID PK)`, `user_id (FK UNIQUE → users)`, `business_name`, `tax_id (UNIQUE)`, `billing_address`, `verified`, `rating_avg (NUMERIC(3,2))`, `rating_count (INT)` | Perfil fiscal y reputación de la empresa dadora de carga. |
| **`drivers`** | `id (UUID PK)`, `user_id (FK UNIQUE → users)`, `first_name`, `last_name`, `license_number (UNIQUE)`, `license_expiry`, `availability_status (OFFLINE\|AVAILABLE\|ON_TRIP)`, `current_location (GEOGRAPHY(Point,4326))`, `last_location_updated_at`, `rating_avg (NUMERIC(3,2))`, `rating_count (INT)`, `verified` | Perfil del chofer, última ubicación GPS indexada con `GIST` y reputación desnormalizada para consultas rápidas del matching. |
| **`trucks`** | `id (UUID PK)`, `driver_id (FK → drivers)`, `plate_number (UNIQUE)`, `brand`, `model`, `year`, `cargo_type (GENERAL\|REFRIGERATED\|FLATBED\|BULK\|HAZMAT\|LIQUID)`, `max_weight_kg (NUMERIC)`, `max_volume_m3 (NUMERIC)`, `is_active (BOOLEAN)`, `verified` | Vehículos del chofer. Permite registrar más de un camión, pero un índice único parcial (`WHERE is_active = true`) garantiza solo **un camión activo** por chofer a la vez. |
| **`loads`** | `id (UUID PK)`, `company_id (FK → companies)`, `title`, `description`, `required_cargo_type`, `weight_kg`, `volume_m3`, `origin_address`, `origin_location (GEOGRAPHY(Point,4326))`, `destination_address`, `destination_location (GEOGRAPHY(Point,4326))`, `pickup_window_start`, `pickup_window_end`, `offered_price (NUMERIC(12,2))`, `currency`, `status (PUBLISHED\|MATCHING\|ASSIGNED\|IN_TRANSIT\|DELIVERED\|CANCELLED)`, `version (BIGINT)` | Pedidos de envío publicados por empresas. Incluye `@Version` para bloqueo optimista en la asignación. |
| **`trips`** | `id (UUID PK)`, `load_id (FK → loads)`, `driver_id (FK → drivers)`, `truck_id (FK → trucks)`, `agreed_price`, `status (OFFERED\|ACCEPTED\|EN_ROUTE_TO_PICKUP\|AT_PICKUP\|IN_TRANSIT\|AT_DROPOFF\|COMPLETED\|REJECTED\|CANCELLED)`, `offer_expires_at`, `accepted_at`, `started_at`, `completed_at` | Instancia de asignación y máquina de estados del viaje. Un índice único parcial sobre `load_id` cuando el estado es activo impide doble asignación a nivel base de datos. |
| **`trip_location_logs`** | `id (BIGINT PK)`, `trip_id (FK → trips)`, `location (GEOGRAPHY(Point,4326))`, `speed_kmh`, `recorded_at` | Historial ligero de telemetría del viaje para trazabilidad y dibujo de ruta recorrida. |
| **`ratings`** | `id (UUID PK)`, `trip_id (FK → trips)`, `rater_user_id (FK → users)`, `rated_user_id (FK → users)`, `score (SMALLINT CHECK 1..5)`, `comment`, `created_at` | Calificaciones bilaterales (Empresa ↔ Chofer). Restricción `UNIQUE(trip_id, rater_user_id)` y solo habilitada cuando el viaje está `COMPLETED`. |

---

## 3. Lógica del Algoritmo de Asignación (Matching Engine)

El algoritmo corre en el backend combinando **filtrado espacial/técnico en PostgreSQL+PostGIS** (aprovechando índices `GIST`) con un **ranking ponderado** que equilibra cercanía y confiabilidad del chofer.

### Paso 1: Filtros Duros (Hard Constraints en SQL)
Solo entran como candidatos los choferes que cumplan **todas** estas condiciones:
1. **Disponibilidad real**: `d.availability_status = 'AVAILABLE'` y `u.is_active = true`.
2. **Frescura de GPS**: `d.last_location_updated_at >= NOW() - INTERVAL '15 minutes'` (evita asignar choferes con señal obsoleta).
3. **Compatibilidad del camión activo**:
   - `t.is_active = true`
   - `t.cargo_type = :requiredCargoType`
   - `t.max_weight_kg >= :loadWeightKg`
   - `(:loadVolumeM3 IS NULL OR t.max_volume_m3 >= :loadVolumeM3)`
4. **Radio geográfico con índice `GIST`**:
   - `ST_DWithin(d.current_location, l.origin_location, :radiusMeters)`
   - **Expansión progresiva**: Si en el radio inicial (ej. 50 km) no hay candidatos suficientes, el servicio reintenta automáticamente con radios mayores (100 km → 200 km) definidos por configuración.
5. **No repetidos**: Excluir choferes que ya tengan un `trip` en estado `REJECTED` o `OFFERED` expirado para esa misma `load_id`.

### Paso 2: Función de Scoring (Cercanía + Puntuación con Suavizado Bayesiano)
Para los candidatos filtrados, calculamos dos sub-scores normalizados entre `0` y `1`:

1. **Score de Cercanía (`proximity_score`)** usando la distancia geodésica real $d = \text{ST\_Distance}(\text{chofer}, \text{origen})$ dentro del radio máximo $R_{\max}$:

$$S_{\text{dist}} = 1 - \frac{\min(d, R_{\max})}{R_{\max}}$$

2. **Score de Reputación (`rating_score`) con promedio Bayesiano**: Evita el sesgo de *"cold start"* (por ejemplo, que un chofer con 1 sola calificación de 5.0 le gane a uno con 40 viajes y 4.9, o que un chofer nuevo con 0 viajes quede siempre último):

$$R_{\text{bayes}} = \frac{C \cdot m + \text{rating\_avg} \cdot \text{rating\_count}}{C + \text{rating\_count}}, \qquad S_{\text{rating}} = \frac{R_{\text{bayes}}}{5.0}$$

*(Donde $m = 4.0$ es la media base inicial y $C = 5$ es el peso de confianza mínimo, ambos parametrizables en `application.yml`).*

3. **Score Final Ponderado**:

$$S_{\text{total}} = w_{\text{dist}} \cdot S_{\text{dist}} + w_{\text{rating}} \cdot S_{\text{rating}}$$

*(Valores iniciales recomendados: $w_{\text{dist}} = 0.65$ y $w_{\text{rating}} = 0.35$, ajustables sin recompilar).*

Se ordena por `S_total DESC`, desempatando por menor distancia (`d ASC`), retornando el Top N de candidatos con su distancia en km, score y datos del camión.

### Paso 3: Concurrencia y Asignación Atómica
Para evitar condiciones de carrera (dos choferes aceptando la misma carga al mismo milisegundo):
- La aceptación de carga corre en una transacción `@Transactional` tomando un lock pesimista (`PESSIMISTIC_WRITE`) o validando `@Version` sobre `loads`, respaldado por el índice único parcial en `trips`.
- El primer chofer transiciona `load.status → ASSIGNED`, `trip.status → ACCEPTED` y `driver.availability_status → ON_TRIP`; cualquier intento concurrente recibe un `409 Conflict` limpio.

---

## 4. Estructura de Carpetas

### Backend (`/backend-java`) — Monolito Modular (Package-by-Feature)
Cada dominio encapsula su controlador, lógica, persistencia y DTOs, manteniendo bajo acoplamiento:

```text
backend-java/
├── pom.xml (o build.gradle)
├── Dockerfile
└── src/
    ├── main/
    │   ├── java/com/trucksee/
    │   │   ├── TruckSeeApplication.java
    │   │   ├── config/                 # Security, JWT, CORS, WebSocket/STOMP, OpenAPI
    │   │   ├── common/
    │   │   │   ├── exception/          # GlobalExceptionHandler, ProblemDetail / ApiError
    │   │   │   ├── geo/                # GeoPointFactory, DistanceUtils (JTS/PostGIS)
    │   │   │   └── dto/                # PageResponse, CoordinatesDto
    │   │   ├── auth/                   # controller, service, repository, entity, dto, jwt
    │   │   ├── company/                # Perfil de empresa y consultas propias
    │   │   ├── driver/                 # Perfil chofer, disponibilidad y actualización GPS
    │   │   ├── truck/                  # CRUD de camiones y validación de camión activo
    │   │   ├── load/                   # Publicación, búsqueda y estado de cargas
    │   │   ├── matching/               # MatchingService, MatchingRepository (PostGIS), ScoringProperties
    │   │   ├── trip/                   # Ofertas, aceptación atómica, máquina de estados y telemetría
    │   │   └── rating/                 # Calificaciones bilaterales y recálculo transaccional de promedios
    │   └── resources/
    │       ├── application.yml
    │       ├── application-dev.yml
    │       └── db/migration/           # V1__enable_postgis_and_users.sql, V2__..., etc.
    └── test/                           # Unit tests + Integration tests con Testcontainers (PostGIS)
```

### Frontend (`/frontend-flutter/lib`) — Feature-First + Clean Architecture Pragmática
Stack recomendado sobre el proyecto Flutter existente (`truck_see`): **Riverpod** (estado e inyección de dependencias), **GoRouter** (navegación por rol), **Dio** (HTTP + interceptores), **Freezed/json_serializable** (modelos inmutables) y **Geolocator** (GPS).

```text
frontend-flutter/lib/
├── main.dart
├── app.dart                            # MaterialApp.router + Theme + ProviderScope
├── core/
│   ├── config/                         # EnvConfig (baseUrl, wsUrl)
│   ├── network/                        # DioClient, AuthInterceptor, ApiException, StompService
│   ├── router/                         # AppRouter, RoleGuard, CompanyShell, DriverShell
│   ├── storage/                        # SecureTokenStorage
│   ├── location/                       # LocationService (permisos y stream GPS)
│   ├── theme/                          # AppTheme, colores y tipografía
│   └── widgets/                        # Botones, loaders, mapa reutilizable, badges de estado
└── features/
    ├── auth/                           # data/, domain/, presentation/ (Login, Registro con rol)
    ├── company_loads/                  # Dashboard empresa, formulario crear carga + selector mapa
    ├── driver_home/                    # Toggle Online/Offline, mapa de ubicación, feed de ofertas
    ├── trucks/                         # Registro y gestión de camiones del chofer
    ├── trips/                          # Detalle de viaje compartido (acciones condicionales por rol)
    ├── tracking/                       # Mapa en vivo del camión durante el viaje
    ├── ratings/                        # Modal/pantalla de calificación post-viaje
    └── profile/                        # Perfil de usuario y reputación
```

---

## 5. Hoja de Ruta (MVP)

Desarrollo dividido en **6 fases incrementales**, cada una dejando un entregable ejecutable y testeable:

| Fase | Nombre | Alcance concreto | Criterio de completitud ("Done") |
| :--- | :--- | :--- | :--- |
| **Fase 0** | **Fundación del Monorepo** | `docker-compose.yml` con PostgreSQL+PostGIS, inicialización de `/backend-java` (Spring Boot 3 + Java 21 + Flyway + Swagger) y configuración base de `/frontend-flutter` (dependencias, tema, `Dio`, `GoRouter`). | Backend levanta conectado a PostGIS con migración `V1` aplicada y Swagger accesible; Flutter compila y consume `GET /actuator/health`. |
| **Fase 1** | **Auth, JWT y Navegación Dual** | Registro/Login (Empresa y Chofer), Access+Refresh Tokens, guards `@PreAuthorize`, pantallas de Auth y shells separados por rol en Flutter. | Un usuario Empresa y un Chofer se registran, inician sesión y ven navegaciones distintas protegidas en cliente y servidor. |
| **Fase 2** | **Flota y Publicación de Cargas** | CRUD de camiones (`cargo_type`, peso, volumen), publicación de cargas con selección de origen/destino en mapa y guardado `GEOGRAPHY(Point, 4326)`. | Chofer registra su camión activo; Empresa publica una carga con coordenadas válidas y la visualiza en su listado. |
| **Fase 3** | **GPS + Motor de Asignación (Matching)** | Endpoint de ubicación del chofer + toggle `AVAILABLE/OFFLINE`, consulta PostGIS (`ST_DWithin` + score Bayesiano), listado de candidatos y flujo de oferta/aceptación atómica. | Al publicar una carga, el backend rankea choferes compatibles por cercanía+rating y permite asignar el viaje sin doble reserva. |
| **Fase 4** | **Ciclo de Vida del Viaje & Tracking** | Máquina de estados completa (`ACCEPTED → EN_ROUTE_TO_PICKUP → IN_TRANSIT → COMPLETED`), transmisión GPS en vivo por WebSocket/STOMP y mapa de seguimiento para la empresa. | La empresa observa en tiempo real el avance del camión y los cambios de estado desde el retiro hasta la entrega. |
| **Fase 5** | **Calificaciones y Cierre MVP** | Sistema bilateral de reseñas post-viaje con actualización atómica de `rating_avg`/`rating_count`, tests de integración con Testcontainers (PostGIS) y pulido de manejo de errores/estados vacíos en Flutter. | Flujo punta a punta completo (Publicar → Match → Viajar → Entregar → Calificar) verificado con pruebas automatizadas. |

---

## 6. Decisiones Confirmadas

1. **Build tool en `/backend-java`**: **Maven** (`pom.xml` + Maven Wrapper `mvnw` / `mvnw.cmd`).
2. **Dinámica de asignación en el MVP**: **Opción B — Híbrido B2B** (la empresa puede ver el Top N de choferes rankeados para enviar una oferta dirigida, o lanzar la carga al Top N cercano donde el primero en aceptar gana con control de concurrencia atómico).
3. **Proveedor de mapas en Flutter**: **OpenStreetMap (`flutter_map` + `latlong2`)** para operar sin costos ni API Keys durante el MVP.
4. **Base de datos local**: **PostgreSQL 17 + PostGIS** instalado de forma local en Windows (`localhost:5432`, base `truck_see_db`, usuario `postgres`, configurable mediante variables de entorno `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USERNAME`, `DB_PASSWORD`).
