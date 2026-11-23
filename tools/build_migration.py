import json
import math

with open('excel_extracted.json', 'r', encoding='utf-8') as f:
    excel_data = json.load(f)

def calc_params(p0, p1, alpha=0.1, beta=0.1):
    if p0 is None or p1 is None or p0 >= p1:
        return None
    P = math.log(p1 / p0)
    Q = math.log((1 - p0) / (1 - p1))
    s = Q / (P + Q)
    a = math.log((1 - beta) / alpha)
    b = math.log((1 - alpha) / beta)
    h1 = a / (P + Q)
    h0 = -b / (P + Q)
    return {
        'p_logit': round(P, 6),
        'q_logit': round(Q, 6),
        's': round(s, 6),
        'h0': round(h0, 6),
        'h1': round(h1, 6),
    }

def esc(val):
    if val is None:
        return 'NULL'
    # Escape single quotes and backslashes for MySQL
    s = str(val).replace('\\', '\\\\').replace("'", "''")
    return f"'{s}'"

# Catalog items definition
# (codigo, nombre, grupo_ui, orden, sheet_key, activo)
catalog_specs = [
    ("iot_directa", "Intubación orotraqueal – Directa", "Intubación orotraqueal", 1, "IOT directa", True),
    ("iot_indirecta", "Intubación orotraqueal – Indirecta", "Intubación orotraqueal", 2, "IOT indirecta", True),
    ("iot_nasotraqueal", "Intubación nasotraqueal", "Intubación nasotraqueal", 3, "IOT nasotraqueal", True),
    ("mascara_laringea", "Máscara laríngea", "Máscara laríngea", 4, "Máscara laringea", True),
    ("raquidea", "Anestesia subaracnoidea (raquídea)", "Anestesia subaracnoidea", 5, "Anestesia raquidea", True),
    ("epidural", "Catéter epidural", "Catéter epidural", 6, "Cateter epidural", True),
    ("arterial_anatomica", "Línea arterial – Anatómica", "Línea arterial", 7, "Línea arterial anatómica", True),
    ("arterial_ecoguiada", "Línea arterial – Ecoguiada", "Línea arterial", 8, "Línea arterial ecoguiada", True),
    ("cvc", "Catéter venoso central", "Catéter venoso central", 9, "Cateter venoso central", True),
    ("bloqueo_regional", "Bloqueo regional", "Bloqueo regional", 10, None, True),
    ("canalizacion_venosa_adulto", "Canalización venosa – Adulto", "Canalización venosa", 11, None, False),
    ("canalizacion_venosa_pediatrico", "Canalización venosa – Pediátrico", "Canalización venosa", 12, None, False),
]

sql_rows = []
for codigo, nombre, grupo_ui, orden, sheet_key, activo in catalog_specs:
    if sheet_key and sheet_key in excel_data:
        ex = excel_data[sheet_key]
        definicion = ex.get('definicion')
        criterios_exito = ex.get('criterios_exito')
        # Special case: mascara laringea criteria is empty/incomplete
        if codigo == "mascara_laringea":
            criterios_exito = "" # per prompt: criterios_exito = "" (shows 'Criterios por definir')
        criterios_fallo = ex.get('criterios_fallo')
        if codigo == "epidural":
            criterios_fallo = None

        p0 = ex.get('p0')
        p1 = ex.get('p1')
        alpha = ex.get('alpha')
        beta = ex.get('beta')
        
        # Special case for CVC: invalid parameters p0=0.5, p1=0.15
        if codigo == "cvc":
            p0 = p1 = alpha = beta = None
            params = None
            validados = False
        elif p0 and p1 and p0 < p1:
            params = calc_params(p0, p1, alpha, beta)
            validados = True
        else:
            params = None
            validados = False
    else:
        definicion = "Procedimiento clínico de anestesiología."
        criterios_exito = None
        criterios_fallo = None
        p0 = p1 = alpha = beta = None
        params = None
        validados = False

    p0_s = str(p0) if p0 is not None else 'NULL'
    p1_s = str(p1) if p1 is not None else 'NULL'
    alpha_s = str(alpha) if alpha is not None else 'NULL'
    beta_s = str(beta) if beta is not None else 'NULL'
    p_logit_s = str(params['p_logit']) if params else 'NULL'
    q_logit_s = str(params['q_logit']) if params else 'NULL'
    s_s = str(params['s']) if params else 'NULL'
    h0_s = str(params['h0']) if params else 'NULL'
    h1_s = str(params['h1']) if params else 'NULL'
    val_s = 'TRUE' if validados else 'FALSE'
    act_s = 'TRUE' if activo else 'FALSE'

    sql_rows.append(
        f"({esc(codigo)}, {esc(nombre)}, {esc(grupo_ui)}, {orden}, "
        f"{esc(definicion)}, {esc(criterios_exito)}, {esc(criterios_fallo)}, "
        f"{p0_s}, {p1_s}, {alpha_s}, {beta_s}, "
        f"{p_logit_s}, {q_logit_s}, {s_s}, {h0_s}, {h1_s}, "
        f"{val_s}, {act_s})"
    )

seed_values_sql = ",\n".join(sql_rows)

migration_sql = f"""-- ============================================================
-- MIGRACIÓN 002_cusum.sql
-- Modelo CUSUM PUJC, seguridad y auditoría
-- Base de datos: anestesia_db
-- ============================================================

USE anestesia_db;

-- 1. Tabla de tipos de procedimiento (catálogo CUSUM)
CREATE TABLE IF NOT EXISTS procedure_types (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    codigo VARCHAR(50) NOT NULL UNIQUE,
    nombre VARCHAR(120) NOT NULL,
    grupo_ui VARCHAR(80) NOT NULL,
    orden INT NOT NULL DEFAULT 0,
    definicion TEXT NULL,
    criterios_exito TEXT NULL,
    criterios_fallo TEXT NULL,
    p0 DECIMAL(6,4) NULL,
    p1 DECIMAL(6,4) NULL,
    alpha DECIMAL(6,4) NULL,
    beta DECIMAL(6,4) NULL,
    p_logit DECIMAL(12,6) NULL,
    q_logit DECIMAL(12,6) NULL,
    s DECIMAL(12,6) NULL,
    h0 DECIMAL(12,6) NULL,
    h1 DECIMAL(12,6) NULL,
    parametros_validados BOOLEAN NOT NULL DEFAULT FALSE,
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT chk_procedure_types_prob CHECK (
        (p0 IS NULL AND p1 IS NULL AND alpha IS NULL AND beta IS NULL) OR
        (p0 > 0 AND p0 < p1 AND p1 < 1 AND alpha > 0 AND alpha < 1 AND beta > 0 AND beta < 1)
    )
) ENGINE=InnoDB;

-- 2. Modificaciones en tabla users (seguridad pentest y auditoría)
-- Añadimos columnas si no existen (usando procedure condicional para compatibilidad MySQL)
DROP PROCEDURE IF EXISTS _migrate_users_cols;
DELIMITER $$
CREATE PROCEDURE _migrate_users_cols()
BEGIN
    IF NOT EXISTS (SELECT * FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='anestesia_db' AND TABLE_NAME='users' AND COLUMN_NAME='email_verified') THEN
        ALTER TABLE users ADD COLUMN email_verified BOOLEAN NOT NULL DEFAULT FALSE AFTER is_active;
    END IF;
    IF NOT EXISTS (SELECT * FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='anestesia_db' AND TABLE_NAME='users' AND COLUMN_NAME='email_verified_at') THEN
        ALTER TABLE users ADD COLUMN email_verified_at DATETIME NULL AFTER email_verified;
    END IF;
    IF NOT EXISTS (SELECT * FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='anestesia_db' AND TABLE_NAME='users' AND COLUMN_NAME='token_version') THEN
        ALTER TABLE users ADD COLUMN token_version INT NOT NULL DEFAULT 0 AFTER email_verified_at;
    END IF;
    IF NOT EXISTS (SELECT * FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='anestesia_db' AND TABLE_NAME='users' AND COLUMN_NAME='failed_login_attempts') THEN
        ALTER TABLE users ADD COLUMN failed_login_attempts INT NOT NULL DEFAULT 0 AFTER token_version;
    END IF;
    IF NOT EXISTS (SELECT * FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='anestesia_db' AND TABLE_NAME='users' AND COLUMN_NAME='locked_until') THEN
        ALTER TABLE users ADD COLUMN locked_until DATETIME NULL AFTER failed_login_attempts;
    END IF;
END$$
DELIMITER ;
CALL _migrate_users_cols();
DROP PROCEDURE IF EXISTS _migrate_users_cols;

-- D5: Marcar usuarios existentes como verificados
UPDATE users SET email_verified = TRUE, email_verified_at = CURRENT_TIMESTAMP WHERE email_verified = FALSE;

-- 3. Tablas para tokens seguros
CREATE TABLE IF NOT EXISTS password_reset_tokens (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    user_id INT NOT NULL,
    token_hash VARCHAR(255) NOT NULL,
    expires_at DATETIME NOT NULL,
    used_at DATETIME NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_prt_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_prt_hash (token_hash),
    INDEX idx_prt_user (user_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS email_verification_tokens (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    user_id INT NOT NULL,
    token_hash VARCHAR(255) NOT NULL,
    expires_at DATETIME NOT NULL,
    used_at DATETIME NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_evt_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_evt_hash (token_hash),
    INDEX idx_evt_user (user_id)
) ENGINE=InnoDB;

-- 4. Modificaciones en tabla procedures (cabecera)
DROP PROCEDURE IF EXISTS _migrate_procedures_cols;
DELIMITER $$
CREATE PROCEDURE _migrate_procedures_cols()
BEGIN
    IF NOT EXISTS (SELECT * FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='anestesia_db' AND TABLE_NAME='procedures' AND COLUMN_NAME='firma_nombre') THEN
        ALTER TABLE procedures ADD COLUMN firma_nombre VARCHAR(120) NULL AFTER comentario_evaluador;
    END IF;
    IF NOT EXISTS (SELECT * FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='anestesia_db' AND TABLE_NAME='procedures' AND COLUMN_NAME='legacy') THEN
        ALTER TABLE procedures ADD COLUMN legacy BOOLEAN NOT NULL DEFAULT FALSE AFTER firma_nombre;
    END IF;
    -- Permitir que intentos y exitos sean NULL en procedures nuevos (obsoletos)
    ALTER TABLE procedures MODIFY COLUMN intentos TINYINT UNSIGNED NULL DEFAULT NULL;
    ALTER TABLE procedures MODIFY COLUMN exitos TINYINT UNSIGNED NULL DEFAULT NULL;
    -- Cambiar firma_base64 a MEDIUMTEXT
    ALTER TABLE procedures MODIFY COLUMN firma_base64 MEDIUMTEXT NULL;
END$$
DELIMITER ;
CALL _migrate_procedures_cols();
DROP PROCEDURE IF EXISTS _migrate_procedures_cols;

-- Marcar casos existentes como legacy
UPDATE procedures SET legacy = TRUE WHERE legacy = FALSE AND (intentos IS NOT NULL OR exitos IS NOT NULL);

-- 5. Tabla procedure_attempts (observaciones individuales de procedimientos)
CREATE TABLE IF NOT EXISTS procedure_attempts (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    procedure_id INT NOT NULL,
    user_id INT NOT NULL,
    procedure_type_id INT UNSIGNED NOT NULL,
    exito TINYINT(1) NOT NULL,
    num_intentos TINYINT UNSIGNED NOT NULL DEFAULT 1,
    tecnica VARCHAR(20) NULL,
    fecha DATETIME NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    CONSTRAINT fk_pa_procedure FOREIGN KEY (procedure_id) REFERENCES procedures(id) ON DELETE CASCADE,
    CONSTRAINT fk_pa_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_pa_type FOREIGN KEY (procedure_type_id) REFERENCES procedure_types(id) ON DELETE RESTRICT,
    CONSTRAINT chk_pa_exito CHECK (exito IN (0, 1)),
    CONSTRAINT chk_pa_intentos CHECK (num_intentos >= 1 AND num_intentos <= 20),
    UNIQUE KEY uq_procedure_attempt_type (procedure_id, procedure_type_id),
    INDEX idx_pa_curve (user_id, procedure_type_id, fecha, id)
) ENGINE=InnoDB;

-- 6. Semilla en procedure_types
INSERT INTO procedure_types (
    codigo, nombre, grupo_ui, orden,
    definicion, criterios_exito, criterios_fallo,
    p0, p1, alpha, beta,
    p_logit, q_logit, s, h0, h1,
    parametros_validados, activo
) VALUES
{seed_values_sql}
ON DUPLICATE KEY UPDATE
    nombre = VALUES(nombre),
    grupo_ui = VALUES(grupo_ui),
    orden = VALUES(orden),
    definicion = VALUES(definicion),
    criterios_exito = VALUES(criterios_exito),
    criterios_fallo = VALUES(criterios_fallo),
    p0 = VALUES(p0),
    p1 = VALUES(p1),
    alpha = VALUES(alpha),
    beta = VALUES(beta),
    p_logit = VALUES(p_logit),
    q_logit = VALUES(q_logit),
    s = VALUES(s),
    h0 = VALUES(h0),
    h1 = VALUES(h1),
    parametros_validados = VALUES(parametros_validados),
    activo = VALUES(activo);

-- 7. Vistas actualizadas
CREATE OR REPLACE VIEW v_procedure_history AS
SELECT
    p.id,
    p.user_id,
    u.nombre,
    u.apellido,
    p.grupo_poblacional,
    p.tipo_cirugia,
    p.grupo_quirurgico,
    p.comentario_evaluador,
    p.firma_nombre,
    p.fecha,
    p.legacy,
    p.created_at
FROM procedures p
JOIN users u ON u.id = p.user_id;

CREATE OR REPLACE VIEW v_procedure_full AS
SELECT
    p.id,
    p.grupo_quirurgico,
    p.tipo_cirugia,
    p.fecha,
    p.firma_nombre,
    p.legacy,
    GROUP_CONCAT(
        CONCAT(pt.nombre, ' (', IF(pa.exito = 1, 'Éxito', 'Fallo'), ', intentos: ', pa.num_intentos, IF(pa.tecnica IS NOT NULL, CONCAT(', ', pa.tecnica), ''), ')')
        SEPARATOR '; '
    ) AS procedimientos_realizados
FROM procedures p
LEFT JOIN procedure_attempts pa ON pa.procedure_id = p.id
LEFT JOIN procedure_types pt ON pt.id = pa.procedure_type_id
GROUP BY p.id, p.grupo_quirurgico, p.tipo_cirugia, p.fecha, p.firma_nombre, p.legacy;
"""

with open('scripts/migrations/002_cusum.sql', 'w', encoding='utf-8') as f:
    f.write(migration_sql)

print("Generated scripts/migrations/002_cusum.sql successfully.")
