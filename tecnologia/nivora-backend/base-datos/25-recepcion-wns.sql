-- Recepcion nativa Windows por WNS. Ejecutar tras 17-configuracion-notificaciones.sql.
-- Ejecutar después de 17-configuracion-notificaciones.sql y las tablas de avisos.
-- Incremental: no modifica ni elimina preferencias o suscripciones Web Push.
USE nivora;
CREATE TABLE IF NOT EXISTS dispositivos_wns (
    id_dispositivo CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    huella_canal CHAR(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    canal VARCHAR(4096) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    actualizada_en_utc DATETIME(6) NOT NULL,
    PRIMARY KEY (id_dispositivo),
    UNIQUE KEY uq_wns_canal (huella_canal)
) ENGINE = InnoDB;
CREATE TABLE IF NOT EXISTS receptores_wns (
    id_suscripcion CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    codigo_suministro VARCHAR(20) NOT NULL,
    id_dispositivo CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    registrada_en_utc DATETIME(6) NOT NULL,
    expirada_en_utc DATETIME(6) NULL,
    PRIMARY KEY (id_suscripcion),
    UNIQUE KEY uq_wns_receptor (codigo_suministro, id_dispositivo),
    CONSTRAINT fk_wns_dispositivo FOREIGN KEY (id_dispositivo) REFERENCES dispositivos_wns (id_dispositivo),
    CONSTRAINT fk_wns_preferencia FOREIGN KEY (codigo_suministro, id_dispositivo)
        REFERENCES preferencias_notificaciones_dispositivo (codigo_suministro, id_dispositivo)
) ENGINE = InnoDB;
CREATE TABLE IF NOT EXISTS entregas_wns (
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
    KEY idx_wns_pendientes (estado, proximo_intento_utc),
    CONSTRAINT fk_wns_entrega FOREIGN KEY (id_suscripcion) REFERENCES receptores_wns (id_suscripcion) ON DELETE CASCADE,
    CONSTRAINT chk_wns_estado CHECK (estado IN ('PENDIENTE', 'ACEPTADA', 'FALLIDA', 'EXPIRADA')),
    CONSTRAINT chk_wns_tipo CHECK (tipo IN ('ALERTA_CONSUMO', 'RECIBO_DISPONIBLE')),
    CONSTRAINT chk_wns_reserva CHECK ((reserva_token IS NULL) = (reserva_hasta_utc IS NULL)),
    CONSTRAINT chk_wns_intentos CHECK (intentos >= 0)
) ENGINE = InnoDB;

-- Limite por receptor para el aviso tecnico. No altera avisos ni recibos.
CREATE TABLE IF NOT EXISTS pruebas_recepcion_wns (
    id_suscripcion CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    ultima_solicitud_en_utc DATETIME(6) NOT NULL,
    PRIMARY KEY (id_suscripcion),
    CONSTRAINT fk_wns_prueba FOREIGN KEY (id_suscripcion)
        REFERENCES receptores_wns (id_suscripcion) ON DELETE CASCADE
) ENGINE = InnoDB;
