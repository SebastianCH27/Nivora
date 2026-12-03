-- Ejecutar después de 23-recepcion-fcm.sql. No altera avisos ni recibos.
USE nivora;
CREATE TABLE IF NOT EXISTS pruebas_recepcion_fcm (
    id_suscripcion CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    ultima_solicitud_en_utc DATETIME(6) NOT NULL,
    PRIMARY KEY (id_suscripcion),
    CONSTRAINT fk_fcm_prueba FOREIGN KEY (id_suscripcion)
        REFERENCES receptores_fcm (id_suscripcion) ON DELETE CASCADE
) ENGINE = InnoDB;
