-- ============================================================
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
    DECLARE add_email_verified BOOLEAN;
    SET add_email_verified = NOT EXISTS (SELECT * FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='anestesia_db' AND TABLE_NAME='users' AND COLUMN_NAME='email_verified');
    IF add_email_verified THEN
        ALTER TABLE users ADD COLUMN email_verified BOOLEAN NOT NULL DEFAULT FALSE AFTER is_active;
    END IF;
    IF NOT EXISTS (SELECT * FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='anestesia_db' AND TABLE_NAME='users' AND COLUMN_NAME='email_verified_at') THEN
        ALTER TABLE users ADD COLUMN email_verified_at DATETIME NULL AFTER email_verified;
    END IF;
    IF add_email_verified THEN
        UPDATE users SET email_verified = TRUE, email_verified_at = CURRENT_TIMESTAMP;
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
('iot_directa', 'Intubación orotraqueal – Directa', 'Intubación orotraqueal', 1, 'DEFINICIÓNES: El residente realiza la intubación orotraqueal mediante el uso de un laringoscopio clásico / convencional a un paciente mayor a 10 años, con hojas: Miller, McIntosh o McCoy', 'Éxito: 1. Tiempo total en la realización del procedimiento desde que termina la oxigenación previa y se confirma la correcta colocación del dispositivo: Menor a 7 minutos. 2. Sin ayuda física del insstructor (Es valido ayuda verbal). 3. Saturación del O2 del paciente durante todo el procedimiento mayor a 85%. 4. Dos o menos intentos.', 'Fallo: No se cumplieron los criterios anteriores ', 0.05, 0.1, 0.1, 0.1, 0.693147, 0.054067, 0.072358, -2.940554, 2.940554, TRUE, TRUE),
('iot_indirecta', 'Intubación orotraqueal – Indirecta', 'Intubación orotraqueal', 2, 'DEFINICIÓNES: El residente realiza la intubación orotraqueal mediante el uso de un videolaringoscopio a un paciente mayor a 10 años, con hojas: Miller, McIntosh o D hiper angulada ', 'Éxito: 1. Tiempo total en la realización del procedimiento desde que termina la oxigenación previa y se confirma la correcta colocación del dispositivo: Menor a 7 minutos. 2. Sin ayuda física del insstructor (Es valido ayuda verbal). 3. Saturación del O2 del paciente durante todo el procedimiento mayor a 85%. 4. Dos o menos intentos.', 'Fallo: No se cumplieron los criterios anteriores ', 0.15, 0.3, 0.1, 0.1, 0.693147, 0.194156, 0.218816, -2.476295, 2.476295, TRUE, TRUE),
('iot_nasotraqueal', 'Intubación nasotraqueal', 'Intubación nasotraqueal', 3, 'DEFINICIÓNES: El residente realiza la intubación nasotraqueal directa usando laringoscopio convencional y guiando (o no) el tubo con pinzas de McGill, o técnica a ciegas', 'Éxito: 1. Tiempo total en la realización del procedimiento desde que termina la oxigenación previa y se confirma la correcta colocación del dispositivo: Menor a 10 minutos. 2. Sin ayuda física del insstructor (Es valido ayuda verbal). 3. Saturación del O2 del paciente durante todo el procedimiento mayor a 85%. 4. Dos o menos intentos.', 'Fallo: No se cumplieron los criterios anteriores ', 0.05, 0.1, 0.1, 0.1, 0.693147, 0.054067, 0.072358, -2.940554, 2.940554, TRUE, TRUE),
('mascara_laringea', 'Máscara laríngea', 'Máscara laríngea', 4, 'DEFINICIÓNES: El residente realiza el aseguramiento de la vía aérea mediante la introducción de un dispositivo supraglótico de primera, segunda, tercera generación: por vía manual o mediante laringoscopia', '', 'Fallo: No se cumplieron los criterios anteriores ', 0.2, 0.4, 0.1, 0.1, 0.693147, 0.287682, 0.293305, -2.24017, 2.24017, TRUE, TRUE),
('raquidea', 'Anestesia subaracnoidea (raquídea)', 'Anestesia subaracnoidea', 5, 'DEFINICIÓNES: El residente realiza por medio de una punción lumbar con el paciente en posición sentado o decúbito lateral, usando agujas espinales (Quincke, Whitcare) avanzando hasta lograr un retorno de líquido claro presuntamente LCR.', 'Éxito: 1. 1. Tiempo desde la primera punción hasta retirar la aguja: Inferior a 10 minutos. 2. Nivel de anestesia adecuado para el procedimiento, en el que sea solo necesario una sedación consciente. 3. Sin ayuda física del instructor (Permitida ayuda verbal)', 'Fallo: No se cumplieron los criterios anteriores ', 0.15, 0.3, 0.1, 0.1, 0.693147, 0.194156, 0.218816, -2.476295, 2.476295, TRUE, TRUE),
('epidural', 'Catéter epidural', 'Catéter epidural', 6, 'DEFINICIÓNES: El residente realiza por medio de una punción lumbar o torácica con el paciente en posición sentado o decúbito lateral, usando aguja Touhey 18G con técnica de perdida de resistencia con líquido o aire, avanzando hasta lograr llegar al espacio subdural, con paso de cateter epidural. ', 'Éxito: 1. Tiempo desde la primera punción hasta el retiro de la aguja: Menor a 10 minutos. 2. Nivel adecuado de anestesia con o sin requerimiento de sedación consciente. 3. Nivel adecuado de analgesia para el procedeimiento o atención a realizar. 3. Sin ayuda física del instructor o docente (Se eprmite ayuda verbal). 4. Número de intentos menor o igual a 3.', NULL, 0.1, 0.3, 0.1, 0.1, 1.098612, 0.251314, 0.186169, -1.627662, 1.627662, TRUE, TRUE),
('arterial_anatomica', 'Línea arterial – Anatómica', 'Línea arterial', 7, 'DEFINICIÓNES: En paciente mayor a 10 años. En posición decúbito supino, con mano extendida con apoyo y extensión del pulgar, residente realiza la punción con la aguja 18g con un ángulo de 30-35 grados hasta obtener sangre con presión pulsatil, pasa la guía y cateter in resistencia, con retorno de sangre y lectura de onda de pulso confirmatoría de cateterización de la línea arterial. ', 'Éxito: 1. Tiempo desde el inicio de la punción hasta la fijación con tegaderm de la línea arterial: Menor a 10 minutos. 2. Tres punciones o menos en el mismo sitio. 3. Confirmación de retorno sangre arterial. ', 'Fallo: 1. Requerimiento de cambio de sitio anatómico o brazo. 2. Requerimiento de uso de ecógrafo. 3. Cuando no cumplió los crtierios de éxito. ', 0.2, 0.4, 0.1, 0.1, 0.693147, 0.287682, 0.293305, -2.24017, 2.24017, TRUE, TRUE),
('arterial_ecoguiada', 'Línea arterial – Ecoguiada', 'Línea arterial', 8, 'DEFINICIÓNES: En paciente mayor a 10 años. En posición decúbito supino, con mano extendida con apoyo y extensión del pulgar, el residente  con el uso de ecografía continua y  tecnica fuera o dentro de plano, realiza la punción con la aguja 18g con un ángulo de 30-35 grados hasta obtener sangre con presión pulsatil, pasa la guía y cateter in resistencia, con retorno de sangre y lectura de onda de pulso confirmatoría de cateterización de la línea arterial. ', 'Éxito: 1. Tiempo desde el inicio de la punción hasta la fijación con tegaderm de la línea arterial: Menor a 10 minutos. 2. Tres punciones o menos en el mismo sitio. 3. Confirmación de retorno sangre arterial. ', 'Fallo: 1. Requerimiento de cambio de sitio anatómico o brazo. 2. Cuando no cumplió los crtierios de éxito. ', 0.2, 0.4, 0.1, 0.1, 0.693147, 0.287682, 0.293305, -2.24017, 2.24017, TRUE, TRUE),
('cvc', 'Catéter venoso central', 'Catéter venoso central', 9, 'DEFINICIÓNES: En paciente mayor a 10 años. En posición decúbito supino, en la cabeza rotada contra lateral al sitio de punción a 20-30 grados y brazos paralelos al cuerpo del paciente. El residente  con el uso de ecografía continua y  tecnica fuera o dentro de plano, oblicua: realiza la punción con la aguja 18g con un ángulo de 30-35 grados hasta obtener sangre sin presión pulsatil: pasa la guía y cateter in resistencia, con retorno de sangre por al menos 1 de los lúmenes. ', 'Éxito: 1. Tiempo desde el inicio de la punción hasta la fijación con tegaderm: Menor a 10 minutos. 2. Tres punciones o menos en el mismo sitio. 3. Confirmación del retorno venoso. ', 'Fallo: 1. Requerimiento de cambio de sitio anatómico. 2. Cuando no cumplió los crtierios de éxito. ', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, FALSE, TRUE),
('bloqueo_regional', 'Bloqueo regional', 'Bloqueo regional', 10, 'Procedimiento clínico de anestesiología.', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, FALSE, TRUE),
('canalizacion_venosa_adulto', 'Canalización venosa – Adulto', 'Canalización venosa', 11, 'Procedimiento clínico de anestesiología.', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, FALSE, FALSE),
('canalizacion_venosa_pediatrico', 'Canalización venosa – Pediátrico', 'Canalización venosa', 12, 'Procedimiento clínico de anestesiología.', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, FALSE, FALSE)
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
