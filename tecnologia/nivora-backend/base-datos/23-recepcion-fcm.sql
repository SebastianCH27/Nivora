-- Ejecutar después de 17-configuracion-notificaciones.sql y las tablas de avisos.
-- Incremental: no modifica ni elimina preferencias o suscripciones Web Push.
USE nivora;
CREATE TABLE IF NOT EXISTS dispositivos_fcm (
    id_dispositivo CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    huella_token CHAR(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    token VARCHAR(4096) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    actualizada_en_utc DATETIME(6) NOT NULL,
    PRIMARY KEY (id_dispositivo),
    UNIQUE KEY uq_fcm_token (huella_token)
) ENGINE = InnoDB;
CREATE TABLE IF NOT EXISTS receptores_fcm (
    id_suscripcion CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    codigo_suministro VARCHAR(20) NOT NULL,
    id_dispositivo CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    registrada_en_utc DATETIME(6) NOT NULL,
    expirada_en_utc DATETIME(6) NULL,
    PRIMARY KEY (id_suscripcion),
    UNIQUE KEY uq_fcm_receptor (codigo_suministro, id_dispositivo),
    CONSTRAINT fk_fcm_dispositivo FOREIGN KEY (id_dispositivo) REFERENCES dispositivos_fcm (id_dispositivo),
    CONSTRAINT fk_fcm_preferencia FOREIGN KEY (codigo_suministro, id_dispositivo)
        REFERENCES preferencias_notificaciones_dispositivo (codigo_suministro, id_dispositivo)
) ENGINE = InnoDB;
CREATE TABLE IF NOT EXISTS entregas_fcm (
    id_suscripcion CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    tipo VARCHAR(20) NOT NULL,
    periodo DATE NOT NULL,
    aviso_registrado_en_utc DATETIME(6) NOT NULL,
    estado VARCHAR(12) NOT NULL DEFAULT 'PENDIENTE',
    intentos INT NOT NULL DEFAULT 0,
    proximo_intento_utc DATETIME(6) NOT NULL,
    reserva_token CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NULL,
    reserva_hasta_utc DATETIME(6) NULL,
    PRIMARY KEY (id_suscripcion, tipo, periodo),
    KEY idx_fcm_pendientes (estado, proximo_intento_utc),
    CONSTRAINT fk_fcm_entrega FOREIGN KEY (id_suscripcion) REFERENCES receptores_fcm (id_suscripcion) ON DELETE CASCADE,
    CONSTRAINT chk_fcm_estado CHECK (estado IN ('PENDIENTE', 'ACEPTADA', 'FALLIDA', 'EXPIRADA')),
    CONSTRAINT chk_fcm_tipo CHECK (tipo IN ('ALERTA_CONSUMO', 'RECIBO_DISPONIBLE')),
    CONSTRAINT chk_fcm_reserva CHECK ((reserva_token IS NULL) = (reserva_hasta_utc IS NULL)),
    CONSTRAINT chk_fcm_intentos CHECK (intentos >= 0)
) ENGINE = InnoDB;
