-- CardioPulse · esquema local v1 (SQLite cifrado con SQLCipher)
-- Se ejecuta en onCreate. La versión se guarda con PRAGMA user_version.
-- Los cambios de estructura llevan un archivo de migración nuevo (v2, v3, ...).
--
-- Codificación de sexo (igual que el dataset y la API): 1 = hombre, 0 = mujer.
-- Nombres de columnas en español; nombres de variables del modelo en inglés (dataset).

PRAGMA foreign_keys = ON;

CREATE TABLE perfiles (
  id               INTEGER PRIMARY KEY AUTOINCREMENT,
  alias            TEXT,                                        
  fecha_nacimiento TEXT NOT NULL,                              
  sexo             INTEGER NOT NULL CHECK (sexo IN (0, 1)),
  creado_en        TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE consentimientos (
  id             INTEGER PRIMARY KEY AUTOINCREMENT,
  version_aviso  TEXT NOT NULL,                              
  aceptado_en    TEXT NOT NULL DEFAULT (datetime('now'))
);


CREATE TABLE consultas (
  id             INTEGER PRIMARY KEY AUTOINCREMENT,
  perfil_id      INTEGER NOT NULL REFERENCES perfiles(id) ON DELETE CASCADE,
  fecha          TEXT NOT NULL,                                 
  profesional    TEXT,                                          
  motivo         TEXT,                                        
  notas          TEXT,                                          
  creado_en      TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE evaluaciones (
  id              INTEGER PRIMARY KEY AUTOINCREMENT,
  perfil_id       INTEGER NOT NULL REFERENCES perfiles(id) ON DELETE CASCADE,
  consulta_id     INTEGER REFERENCES consultas(id) ON DELETE SET NULL,
  creado_en       TEXT NOT NULL DEFAULT (datetime('now')),
  
  edad            INTEGER NOT NULL CHECK (edad BETWEEN 18 AND 100),
  sexo            INTEGER NOT NULL CHECK (sexo IN (0, 1)),
  cp              INTEGER NOT NULL CHECK (cp BETWEEN 0 AND 3),
  trestbps        INTEGER NOT NULL CHECK (trestbps BETWEEN 80 AND 250),
  chol            INTEGER NOT NULL CHECK (chol BETWEEN 100 AND 600),
  fbs             INTEGER NOT NULL CHECK (fbs IN (0, 1)),
  thalach         INTEGER NOT NULL CHECK (thalach BETWEEN 60 AND 220),
  exang           INTEGER NOT NULL CHECK (exang IN (0, 1)),
  -- Resultado del modelo.
  probabilidad    REAL NOT NULL CHECK (probabilidad BETWEEN 0 AND 1),
  categoria       TEXT NOT NULL CHECK (categoria IN ('bajo', 'moderado', 'elevado')),
  version_modelo  TEXT NOT NULL
);

CREATE TABLE factores_evaluacion (
  id             INTEGER PRIMARY KEY AUTOINCREMENT,
  evaluacion_id  INTEGER NOT NULL REFERENCES evaluaciones(id) ON DELETE CASCADE,
  variable       TEXT NOT NULL CHECK (variable IN
                   ('age', 'sex', 'cp', 'trestbps', 'chol', 'fbs', 'thalach', 'exang')),
  valor_shap     REAL NOT NULL,
  direccion      TEXT NOT NULL CHECK (direccion IN ('aumenta', 'disminuye')),  
  orden          INTEGER NOT NULL CHECK (orden >= 1),           
  UNIQUE (evaluacion_id, orden)
);


CREATE TABLE adjuntos (
  id              INTEGER PRIMARY KEY AUTOINCREMENT,
  consulta_id     INTEGER NOT NULL REFERENCES consultas(id) ON DELETE CASCADE,
  nombre_original TEXT NOT NULL,                               
  ruta_local      TEXT NOT NULL,                               
  tipo_mime       TEXT NOT NULL,                                
  tamano_bytes    INTEGER NOT NULL CHECK (tamano_bytes >= 0),
  creado_en       TEXT NOT NULL DEFAULT (datetime('now'))
);


CREATE TABLE ajustes (
  clave  TEXT PRIMARY KEY,
  valor  TEXT NOT NULL
);

CREATE UNIQUE INDEX idx_consentimientos_version ON consentimientos(version_aviso);

CREATE INDEX idx_consultas_perfil_fecha ON consultas(perfil_id, fecha);
CREATE INDEX idx_evaluaciones_perfil_fecha ON evaluaciones(perfil_id, creado_en);
CREATE INDEX idx_evaluaciones_consulta ON evaluaciones(consulta_id);
CREATE INDEX idx_factores_evaluacion ON factores_evaluacion(evaluacion_id);
CREATE INDEX idx_adjuntos_consulta ON adjuntos(consulta_id);

PRAGMA user_version = 1;
