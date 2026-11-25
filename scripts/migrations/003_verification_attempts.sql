DROP PROCEDURE IF EXISTS _migrate_verification_attempts;
DELIMITER //
CREATE PROCEDURE _migrate_verification_attempts()
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'email_verification_tokens'
          AND COLUMN_NAME = 'failed_attempts'
    ) THEN
        ALTER TABLE email_verification_tokens
            ADD COLUMN failed_attempts INT NOT NULL DEFAULT 0;
    END IF;

    IF EXISTS (
        SELECT 1 FROM information_schema.STATISTICS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'users'
          AND INDEX_NAME = 'codigo' AND COLUMN_NAME = 'codigo' AND NON_UNIQUE = 0
    ) THEN
        ALTER TABLE users DROP INDEX codigo;
    END IF;
END//
DELIMITER ;
CALL _migrate_verification_attempts();
DROP PROCEDURE _migrate_verification_attempts;
