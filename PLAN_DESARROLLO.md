# Plan de Desarrollo – Aplicación Web de Recomendación de Películas

Este documento organiza el desarrollo de la app en fases, sprints y tareas concretas, siguiendo la especificación técnica proporcionada.

---

## Resumen de la arquitectura

| Capa | Tecnología | Responsabilidad |
|------|------------|-----------------|
| **Frontend** | React (o Svelte) | UI: importar valoraciones, puntuar, ver recomendaciones, prompts en lenguaje natural |
| **Backend** | FastAPI (Python) | API REST, lógica de negocio, orquestación de servicios |
| **Base de datos** | PostgreSQL + pgvector | Usuarios, películas, valoraciones, embeddings, búsqueda vectorial |
| **Externos** | TMDb API, LLM (OpenAI/Local) | Metadatos de películas, watch providers, interpretación de prompts |

---

## Visión general por fases

```
Fase 0: Infraestructura y esquema BD     [~1–2 semanas]
Fase 1: Backend base y API mínima        [~2–3 semanas]
Fase 2: Pipeline de ingesta (ETL)        [~2 semanas]
Fase 3: Motor de recomendación content-based [~2 semanas]
Fase 4: Integración LLM y personalización por prompt [~1–2 semanas]
Fase 5: Frontend completo               [~2–3 semanas]
Fase 6: Importación FilmAffinity y pulido [~1–2 semanas]
Fase 7: Mejoras y preparación colaborativo [opcional/continuo]
```

---

## Fase 0: Infraestructura y diseño de base de datos

**Objetivo:** Entorno listo para desarrollo (repos, Docker si aplica), PostgreSQL con pgvector y esquema de BD creado.

### 0.1 Estructura del proyecto

- [ ] Crear monorepo o repos separados: `backend/`, `frontend/`, `etl/` (o scripts dentro de backend).
- [ ] Backend: proyecto Python con `pyproject.toml` o `requirements.txt` (FastAPI, uvicorn, sqlalchemy, asyncpg, psycopg2-binary, pgvector, httpx, pydantic).
- [ ] Frontend: inicializar con Vite + React (o Svelte) y configurar proxy a la API en desarrollo.
- [ ] Añadir `docker-compose.yml` con PostgreSQL 15+ y extensión pgvector habilitada (opcional pero recomendado).
- [ ] `.env.example` con variables: `DATABASE_URL`, `TMDB_API_KEY`, `OPENAI_API_KEY` (o equivalente).

### 0.2 Base de datos PostgreSQL

- [ ] Instalar/configurar PostgreSQL con extensión `pgvector`.
- [ ] Crear esquema SQL o migraciones (Alembic) con las tablas:
  - `usuarios` (id, nombre, email, fecha_registro, …)
  - `peliculas` (id, titulo, titulo_original, anio, sinopsis, duracion, pais_origen, tmdb_id UNIQUE, embedding VECTOR(768))
  - `generos` (id, nombre)
  - `pelicula_genero` (pelicula_id, genero_id) PK compuesta
  - `valoraciones` (usuario_id, pelicula_id, puntuacion, fecha_valoracion) PK compuesta
  - `plataformas` (id, nombre)
  - `pelicula_plataforma` (pelicula_id, plataforma_id, disponible, tipo)
  - Opcional: `keywords`, `pelicula_keyword`
- [ ] Definir FKs y políticas de borrado (ej. ON DELETE CASCADE donde aplique).
- [ ] Crear índices: `peliculas.tmdb_id`, `peliculas.titulo`, índice vectorial (HNSW o IVFFlat) sobre `peliculas.embedding`.
- [ ] Insertar usuario “invitado” por defecto (id=1) y catálogo básico de `generos` y `plataformas` si procede.

**Entregables:** Repo con estructura, Docker (opcional), esquema BD aplicado y documentado.

---

## Fase 1: Backend base y API mínima

**Objetivo:** FastAPI funcionando con conexión a BD, modelos SQLAlchemy/Pydantic y endpoints básicos sin lógica compleja de recomendación.

### 1.1 Configuración FastAPI

- [ ] App FastAPI con routers bajo prefijo `/api` (o `/api/v1`).
- [ ] Conexión a PostgreSQL vía SQLAlchemy 2.0 (async) + asyncpg, o sync con psycopg2 según preferencia.
- [ ] Configuración desde variables de entorno (pydantic-settings).
- [ ] CORS configurado para el origen del frontend.
- [ ] Documentación automática (Swagger/ReDoc) accesible.

### 1.2 Modelos y CRUD base

- [ ] Modelos SQLAlchemy para: Usuario, Pelicula, Genero, PeliculaGenero, Valoracion, Plataforma, PeliculaPlataforma.
- [ ] Schemas Pydantic para request/response de cada recurso.
- [ ] Repositorios o servicios mínimos: obtener película por id, listar valoraciones por usuario, crear/actualizar valoración.

### 1.3 Endpoints iniciales

- [ ] `GET /api/peliculas/{id}` – Detalle de película (con géneros; disponibilidad se puede dejar para más adelante o mock).
- [ ] `GET /api/peliculas/buscar?query=...` – Búsqueda por texto (solo BD local por título; TMDb search opcional en esta fase).
- [ ] `POST /api/valoraciones` – Crear/actualizar valoración (body: `pelicula_id`, `puntuacion`; usuario_id=1 por defecto).
- [ ] `GET /api/valoraciones?usuario_id=1` – Listar valoraciones del usuario.
- [ ] Manejo de errores: 400 (validación), 404 (película no encontrada), 500 con mensaje controlado.

**Entregables:** API documentada y probada (p. ej. con pytest + TestClient o manualmente con Swagger).

---

## Fase 2: Pipeline de ingesta (ETL) y catálogo inicial

**Objetivo:** Poblar la BD con películas, géneros y metadatos desde TMDb (y opcionalmente MovieLens), y generar embeddings para content-based.

### 2.1 Cliente TMDb

- [ ] Módulo/servicio para llamar a TMDb API (clave en env):
  - `GET /movie/{id}` – detalles (título, sinopsis, año, duración, países, géneros).
  - `GET /movie/{id}/keywords` – keywords (opcional).
  - `GET /movie/{id}/watch/providers` – watch providers para ES.
- [ ] Mapear géneros TMDb a tabla `generos` (por id o nombre).
- [ ] Mapear nombres de plataformas a tabla `plataformas` y rellenar `pelicula_plataforma`.

### 2.2 ETL: ingesta desde TMDb

- [ ] Script/comando que obtenga listas de IDs de películas (p. ej. “popular”, “top_rated”, o por rango de IDs).
- [ ] Por cada película: obtener detalles, insertar/actualizar en `peliculas`, `pelicula_genero`, `pelicula_plataforma`, `keywords` si se usan.
- [ ] Respetar límites de rate de TMDb (p. ej. 40 req/10s) y reintentos.
- [ ] Estrategia: empezar con ~5.000–10.000 películas para tener catálogo representativo.

### 2.3 Embeddings

- [ ] Elegir modelo de embeddings (Sentence-BERT multilingüe, Universal Sentence Encoder, o similar; dimensión 512 o 768).
- [ ] Script que, para cada película (o lote): construya texto = sinopsis + géneros (y opcional keywords), genere embedding, actualice `peliculas.embedding`.
- [ ] Procesar en batches para rendimiento; guardar en BD en formato compatible con pgvector.
- [ ] Asegurar que el índice vectorial existe y que las consultas `<->` funcionan.

### 2.4 (Opcional) MovieLens

- [ ] Descargar dataset MovieLens (p. ej. 25M o smaller).
- [ ] Script que cruce IDs con TMDb (vía links.csv si existe tmdbId) y rellene películas faltantes.
- [ ] Opcional: usar ratings de MovieLens para pruebas de filtrado colaborativo en entorno de desarrollo.

**Entregables:** BD con catálogo de películas, géneros, plataformas y embeddings; scripts ETL documentados y ejecutables.

---

## Fase 3: Motor de recomendación basado en contenido

**Objetivo:** Endpoint `GET /api/recomendaciones` que devuelva películas sugeridas usando similitud vectorial sobre embeddings, excluyendo ya valoradas.

### 3.1 Perfil de usuario en espacio vectorial

- [ ] Dado un `usuario_id`, obtener sus valoraciones (por ejemplo puntuación ≥ 7 o todas con peso por puntuación).
- [ ] Calcular vector “perfil”: media ponderada de los embeddings de las películas valoradas positivamente (peso = puntuación o binario).
- [ ] Si el usuario no tiene valoraciones, definir estrategia: películas más populares, aleatorias, o mensaje “añade valoraciones para recibir recomendaciones”.

### 3.2 Búsqueda k-NN en pgvector

- [ ] Consulta SQL: excluir películas ya valoradas por el usuario, ordenar por `embedding <-> vector_perfil_usuario` LIMIT N.
- [ ] Usar parámetros: N = 10–20, opcionalmente umbral de similitud.
- [ ] Devolver lista de películas con metadatos (título, año, sinopsis, géneros, poster si se guarda URL).

### 3.3 Endpoint y filtros básicos

- [ ] `GET /api/recomendaciones?usuario_id=1&limit=10` – Recomendaciones generales (sin prompt).
- [ ] Opcional en esta fase: query params para filtrar por género o año (WHERE en la misma consulta).
- [ ] Respuesta: array de películas con score de similitud si se desea mostrar.

**Entregables:** Recomendaciones content-based funcionando y probadas con usuario con valoraciones.

---

## Fase 4: Personalización por prompt (LLM)

**Objetivo:** Interpretar texto en lenguaje natural (“quiero una comedia ligera no americana”) y aplicar filtros sobre las recomendaciones.

### 4.1 Cliente LLM

- [ ] Integrar API de OpenAI (o modelo local): función que envíe prompt de sistema + texto del usuario y reciba respuesta.
- [ ] Prompt de sistema: instrucciones para devolver JSON con filtros (género, tono, excluir_pais, año_min/max, duración_max, etc.).
- [ ] Parsear JSON de la respuesta; validar con Pydantic; manejar respuestas mal formadas (fallback: ignorar filtros o usar valores por defecto).
- [ ] Timeout y manejo de errores de red/API.

### 4.2 Aplicación de filtros en recomendaciones

- [ ] Tras obtener recomendaciones content-based (o lista de candidatos), aplicar filtros extraídos del LLM:
  - Filtrar por `genero`, `pais_origen != excluir_pais`, `anio`, `duracion`, etc.
- [ ] Si la lista filtrada queda vacía, relajar filtros (p. ej. quitar restricción de país) o devolver recomendaciones sin filtro con mensaje.
- [ ] Endpoint: `GET /api/recomendaciones?prompt=quiero una comedia ligera no americana` o `POST /api/recomendaciones` con body `{ "prompt": "..." }`.

### 4.3 Seguridad y costes

- [ ] No enviar datos personales en el prompt; limitar longitud del texto de usuario.
- [ ] Opcional: cache por texto de prompt (mismo prompt → mismos filtros) para reducir llamadas al LLM.

**Entregables:** Recomendaciones personalizadas por prompt funcionando y documentadas.

---

## Fase 5: Frontend completo

**Objetivo:** Interfaz usable para gestionar valoraciones, ver recomendaciones y usar el prompt de preferencias.

### 5.1 Configuración y estructura

- [ ] React + Vite (o Svelte), con router y estado global o por secciones (Context, Zustand, o similar).
- [ ] Llamadas a la API vía `fetch` o axios, base URL configurable.
- [ ] Diseño responsive y accesible (a11y básico).

### 5.2 Páginas/vistas principales

- [ ] **Inicio / Recomendaciones:** Lista de películas recomendadas (carteles, título, año, sinopsis breve). Input para “prompt de preferencia” que al enviar recarga recomendaciones con `?prompt=...`.
- [ ] **Mis valoraciones:** Listar películas valoradas con puntuación; opción de editar o eliminar.
- [ ] **Buscar películas:** Campo de búsqueda que llame a `GET /api/peliculas/buscar`; resultados con opción “Valorar” (modal o página) con puntuación 1–10.
- [ ] **Detalle de película:** Desde recomendaciones o búsqueda, vista con sinopsis, géneros, duración, disponibilidad en streaming (si el endpoint está listo).

### 5.3 Importación FilmAffinity (UI)

- [ ] Sección “Importar desde FilmAffinity”: subida de archivo CSV (llamada a `POST /api/import/filmaffinity/csv`).
- [ ] Mostrar resultado (éxito, errores, películas no encontradas) y actualizar “Mis valoraciones” si procede.
- [ ] Opcional: botón o enlace para “Importar por scraping” (URL o user_id) si se implementa en backend; indicar que puede tardar.

### 5.4 Detalle y disponibilidad

- [ ] En detalle de película, llamar a `GET /api/peliculas/{id}/disponibilidad` y mostrar plataformas en España (suscripción, alquiler, compra).
- [ ] Mostrar carteles usando URL de TMDb (guardada en BD o construida desde `tmdb_id`).

**Entregables:** Frontend desplegable que consuma toda la API implementada hasta la fecha.

---

## Fase 6: Importación FilmAffinity y disponibilidad streaming

**Objetivo:** Completar importación CSV y scraping (opcional), y endpoint estable de disponibilidad.

### 6.1 Importación CSV FilmAffinity

- [ ] Definir formato esperado del CSV (columnas: título, año, director, puntuación, etc.) según exportación real de FilmAffinity.
- [ ] `POST /api/import/filmaffinity/csv`: parsear CSV, por cada fila buscar película en BD (por título + año o por otro criterio) o vía TMDb Search; crear película si no existe; insertar/actualizar valoración para usuario actual.
- [ ] Respuesta: resumen (importadas, no encontradas, errores).
- [ ] Opcional: endpoint para descargar plantilla CSV de ejemplo.

### 6.2 Importación por scraping (opcional)

- [ ] `POST /api/import/filmaffinity/scrape`: recibir URL de perfil o user_id.
- [ ] Usar requests + BeautifulSoup o Playwright para paginar listado de valoraciones en FilmAffinity (respetando robots.txt y condiciones de uso).
- [ ] Extraer título, director, nota; buscar en BD/TMDb; guardar valoraciones. Ejecución asíncrona (tarea en background) y notificación al terminar si es posible (polling o WebSocket en futuro).
- [ ] Documentar limitaciones legales y éticas.

### 6.3 Disponibilidad en streaming (TMDb)

- [ ] `GET /api/peliculas/{id}/disponibilidad`: obtener `tmdb_id` de la película, llamar a TMDb watch/providers, filtrar país ES; devolver estructura clara (flatrate, rent, buy con nombres de plataformas).
- [ ] Opcional: cache en BD (`pelicula_plataforma`) y actualización periódica por cron; o siempre en vivo según necesidad.

**Entregables:** Importación FilmAffinity operativa y disponibilidad streaming integrada en backend y frontend.

---

## Fase 7: Mejoras y preparación para filtrado colaborativo

**Objetivo:** Dejar preparada la arquitectura para colaborativo y añadir mejoras incrementales.

### 7.1 Preparación colaborativo

- [ ] Diseño del módulo: `recomendaciones/content_based.py` y `recomendaciones/collaborative.py` (o equivalente).
- [ ] En `GET /api/recomendaciones`: llamar a content-based siempre; llamar a colaborativo si hay suficientes datos (umbral de usuarios/valoraciones); combinar resultados (p. ej. ponderar scores y mergear listas).
- [ ] Implementación mínima colaborativo: item-based k-NN (similitud entre películas por valoraciones) con Surprise o con SQL puro; o placeholder que devuelva lista vacía hasta tener datos.
- [ ] Documentar criterios para “suficientes datos” y estrategia de híbrido.

### 7.2 Mejoras opcionales

- [ ] Explicabilidad: para cada recomendación, incluir 1–2 razones (mismo género, misma década, “porque valoraste X con 9”).
- [ ] Cache de recomendaciones por usuario (TTL corto) para no recalcular en cada request.
- [ ] Tests automatizados: pytest para endpoints críticos y para el motor de recomendación.
- [ ] CI: lint (ruff/black), tests, y opcionalmente build frontend.

### 7.3 Despliegue y documentación

- [ ] Dockerizar backend y frontend; docker-compose para desarrollo y ejemplo para producción.
- [ ] README con requisitos, variables de entorno, cómo ejecutar ETL y cómo usar la API.
- [ ] Considerar despliegue en VPS/cloud (backend + BD; frontend estático en Netlify/Vercel o mismo servidor).

**Entregables:** Código organizado, tests básicos, documentación de despliegue y plan claro para activar colaborativo cuando haya datos.

---

## Orden sugerido de implementación (sprints)

| Sprint | Contenido |
|--------|-----------|
| **S1** | Fase 0 completa (estructura proyecto, Docker, esquema BD). |
| **S2** | Fase 1 (FastAPI, modelos, endpoints películas y valoraciones). |
| **S3** | Fase 2 (cliente TMDb, ETL ingesta, generación de embeddings). |
| **S4** | Fase 3 (perfil de usuario, k-NN pgvector, GET recomendaciones). |
| **S5** | Fase 4 (cliente LLM, filtros por prompt, endpoint con prompt). |
| **S6** | Fase 5 (frontend: recomendaciones, valoraciones, búsqueda, detalle). |
| **S7** | Fase 6 (import CSV FilmAffinity, disponibilidad streaming, scraping opcional). |
| **S8** | Fase 7 (refactor módulo recomendación, placeholder colaborativo, tests, README y despliegue). |

---

## Dependencias técnicas clave

- **Backend:** Python 3.11+, FastAPI, SQLAlchemy 2.0, asyncpg, pgvector, httpx, pydantic, pydantic-settings; opcional: openai, beautifulsoup4, playwright.
- **Embeddings:** sentence-transformers o tensorflow-hub (Universal Sentence Encoder), o API de OpenAI embeddings.
- **Frontend:** Node 18+, React 18+ (o Svelte), Vite, react-router-dom (o svelte-routing); opcional: TailwindCSS o similar.
- **Base de datos:** PostgreSQL 15+ con extensión pgvector.
- **APIs externas:** TMDb (clave API), OpenAI (o compatible) para LLM.

---

## Criterios de aceptación por fase (resumen)

- **Fase 0:** Esquema BD creado, índices y usuario invitado listos; proyecto ejecutable en local.
- **Fase 1:** Todos los endpoints de películas y valoraciones responden correctamente y están documentados en Swagger.
- **Fase 2:** BD con miles de películas con embeddings; scripts ETL reproducibles.
- **Fase 3:** GET recomendaciones devuelve películas no valoradas y ordenadas por similitud al perfil del usuario.
- **Fase 4:** Un prompt en español modifica los filtros y la lista de recomendaciones en consecuencia.
- **Fase 5:** Usuario puede ver recomendaciones, valorar, buscar películas e importar CSV desde la UI.
- **Fase 6:** Importación FilmAffinity CSV funcional; disponibilidad en streaming visible en detalle de película.
- **Fase 7:** Código modular, tests pasando y documentación suficiente para desplegar y extender con colaborativo.

Este plan puede usarse como backlog: cada ítem con checkbox puede convertirse en una tarea en un gestor de proyectos (GitHub Projects, Jira, etc.) y asignarse a sprints según la capacidad del equipo.
