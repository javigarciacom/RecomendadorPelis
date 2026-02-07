-- Fase 0: Esquema inicial PostgreSQL + pgvector
-- Ejecutado automáticamente al crear el contenedor (docker-entrypoint-initdb.d)
-- o manualmente: psql -U recomendador -d recomendador_pelis -f init_db.sql

-- Extensiones
CREATE EXTENSION IF NOT EXISTS vector;
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- Usuarios (preparado para multi-usuario; inicialmente usuario "invitado")
CREATE TABLE usuarios (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(255) NOT NULL,
    email VARCHAR(255),
    fecha_registro DATE DEFAULT CURRENT_DATE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Géneros cinematográficos
CREATE TABLE generos (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL UNIQUE
);

-- Películas
CREATE TABLE peliculas (
    id SERIAL PRIMARY KEY,
    titulo VARCHAR(500) NOT NULL,
    titulo_original VARCHAR(500),
    anio SMALLINT,
    sinopsis TEXT,
    duracion INT,
    pais_origen CHAR(2),
    tmdb_id INT UNIQUE,
    poster_path VARCHAR(255),
    embedding vector(768),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_peliculas_tmdb_id ON peliculas(tmdb_id);
CREATE INDEX idx_peliculas_titulo ON peliculas USING gin(titulo gin_trgm_ops);
CREATE INDEX idx_peliculas_anio ON peliculas(anio);
CREATE INDEX idx_peliculas_pais ON peliculas(pais_origen);

-- Índice para búsqueda por similitud vectorial (HNSW, buena relación precisión/velocidad)
CREATE INDEX idx_peliculas_embedding ON peliculas
    USING hnsw (embedding vector_cosine_ops)
    WITH (m = 16, ef_construction = 64);

-- Búsqueda por título (pg_trgm permite ILIKE '%texto%' eficiente)

-- Relación película-género (muchos a muchos)
CREATE TABLE pelicula_genero (
    pelicula_id INT NOT NULL REFERENCES peliculas(id) ON DELETE CASCADE,
    genero_id INT NOT NULL REFERENCES generos(id) ON DELETE CASCADE,
    PRIMARY KEY (pelicula_id, genero_id)
);

CREATE INDEX idx_pelicula_genero_genero ON pelicula_genero(genero_id);

-- Valoraciones usuario-película (escala 1-10)
CREATE TABLE valoraciones (
    usuario_id INT NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    pelicula_id INT NOT NULL REFERENCES peliculas(id) ON DELETE CASCADE,
    puntuacion SMALLINT NOT NULL CHECK (puntuacion >= 1 AND puntuacion <= 10),
    fecha_valoracion DATE DEFAULT CURRENT_DATE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    PRIMARY KEY (usuario_id, pelicula_id)
);

CREATE INDEX idx_valoraciones_usuario ON valoraciones(usuario_id);
CREATE INDEX idx_valoraciones_pelicula ON valoraciones(pelicula_id);

-- Plataformas de streaming
CREATE TABLE plataformas (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL UNIQUE,
    tmdb_platform_id INT
);

-- Disponibilidad película en plataforma (flatrate, rent, buy)
CREATE TABLE pelicula_plataforma (
    pelicula_id INT NOT NULL REFERENCES peliculas(id) ON DELETE CASCADE,
    plataforma_id INT NOT NULL REFERENCES plataformas(id) ON DELETE CASCADE,
    disponible BOOLEAN DEFAULT TRUE,
    tipo VARCHAR(50),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    PRIMARY KEY (pelicula_id, plataforma_id)
);

CREATE INDEX idx_pelicula_plataforma_plataforma ON pelicula_plataforma(plataforma_id);

-- Keywords (opcional, para filtros y embeddings)
CREATE TABLE keywords (
    id SERIAL PRIMARY KEY,
    keyword VARCHAR(255) NOT NULL UNIQUE
);

CREATE TABLE pelicula_keyword (
    pelicula_id INT NOT NULL REFERENCES peliculas(id) ON DELETE CASCADE,
    keyword_id INT NOT NULL REFERENCES keywords(id) ON DELETE CASCADE,
    PRIMARY KEY (pelicula_id, keyword_id)
);

-- Usuario invitado por defecto
INSERT INTO usuarios (id, nombre, email) VALUES (1, 'Invitado', 'invitado@local');

-- Géneros estándar TMDb (ids y nombres según TMDb)
INSERT INTO generos (id, nombre) VALUES
(28, 'Acción'),
(12, 'Aventuras'),
(16, 'Animación'),
(35, 'Comedia'),
(80, 'Crimen'),
(99, 'Documental'),
(18, 'Drama'),
(10751, 'Familia'),
(14, 'Fantasía'),
(36, 'Historia'),
(27, 'Terror'),
(10402, 'Música'),
(9648, 'Misterio'),
(10749, 'Romance'),
(878, 'Ciencia ficción'),
(10770, 'TV Movie'),
(53, 'Suspense'),
(10752, 'Bélica'),
(37, 'Western')
ON CONFLICT (id) DO NOTHING;

-- Ajustar secuencia de géneros por si se insertaron con IDs fijos
SELECT setval('generos_id_seq', (SELECT COALESCE(MAX(id), 1) FROM generos));

-- Plataformas habituales en España (se completarán con TMDb)
INSERT INTO plataformas (nombre) VALUES
('Netflix'),
('Amazon Prime Video'),
('Disney+'),
('HBO Max'),
('Movistar+'),
('Filmin'),
('Apple TV+'),
('Paramount+'),
('Sky Showtime')
ON CONFLICT (nombre) DO NOTHING;
