# Recomendador de Películas

Aplicación web de recomendación de películas con backend FastAPI, PostgreSQL + pgvector y frontend React. El desarrollo sigue el [Plan de Desarrollo](PLAN_DESARROLLO.md).

## Fase 0 – Infraestructura

### Requisitos

- **Docker** y **Docker Compose** (para la base de datos)
- **Python 3.11+** (backend)
- **Node.js 18+** (frontend)

### 1. Base de datos (PostgreSQL + pgvector)

Levanta PostgreSQL con pgvector en un contenedor:

```bash
docker compose up -d db
```

La primera vez se ejecuta automáticamente el script `backend/scripts/init_db.sql` (crea tablas, índices, usuario invitado, géneros y plataformas).

Si el contenedor ya existía y quieres aplicar el esquema manualmente:

```bash
docker compose exec db psql -U recomendador -d recomendador_pelis -f - < backend/scripts/init_db.sql
```

Comprueba que la BD responde:

```bash
docker compose exec db psql -U recomendador -d recomendador_pelis -c "SELECT 1; SELECT * FROM usuarios;"
```

### 2. Variables de entorno

Copia el ejemplo y ajusta las variables (al menos `DATABASE_URL` si usas otros credenciales):

```bash
cp env.example .env
# Edita .env si cambias usuario/contraseña de Docker
```

Para el backend, puedes usar un `.env` en la raíz del proyecto o dentro de `backend/`. La URL por defecto apunta al contenedor:

- `DATABASE_URL=postgresql+asyncpg://recomendador:recomendador_dev@localhost:5432/recomendador_pelis`

### 3. Backend (FastAPI)

```bash
cd backend
python -m venv .venv
source .venv/bin/activate   # En Windows: .venv\Scripts\activate
pip install -r requirements.txt
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

- API: http://localhost:8000  
- Documentación Swagger: http://localhost:8000/api/docs  

### 4. Frontend (React + Vite)

En otra terminal:

```bash
cd frontend
npm install
npm run dev
```

- App: http://localhost:5173  
- Las peticiones a `/api/*` se redirigen al backend (proxy en `vite.config.js`).

### Estructura del proyecto

```
RecomendadorPelis/
├── backend/
│   ├── app/
│   │   ├── config.py      # Configuración (pydantic-settings)
│   │   └── main.py        # FastAPI app
│   ├── scripts/
│   │   └── init_db.sql    # Esquema BD + datos iniciales
│   └── requirements.txt
├── frontend/              # Vite + React
├── docker-compose.yml     # PostgreSQL + pgvector
├── env.example            # Ejemplo de variables de entorno
├── PLAN_DESARROLLO.md
└── README.md
```

### Siguiente paso

Continuar con **Fase 1**: modelos SQLAlchemy, endpoints de películas y valoraciones (ver [PLAN_DESARROLLO.md](PLAN_DESARROLLO.md)).
