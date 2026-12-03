package pe.nivora.backend.notificaciones.infraestructura;

import java.time.*;
import java.util.*;
import org.springframework.dao.*;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.*;
import org.springframework.transaction.support.TransactionTemplate;
import pe.nivora.backend.acceso.dominio.CodigoSuministro;
import pe.nivora.backend.acceso.dominio.TokenOpaco;
import pe.nivora.backend.notificaciones.dominio.*;
import static pe.nivora.backend.compartido.infraestructura.sincronizacion.ProgramacionSincronizacionJdbc.utc;

@Repository
public class RepositorioWnsJdbc implements RepositorioWns {
    private static final String ENTREGABLES = """
        FROM entregas_wns e
        JOIN receptores_wns s ON s.id_suscripcion = e.id_suscripcion
        JOIN dispositivos_wns d ON d.id_dispositivo = s.id_dispositivo
        JOIN preferencias_notificaciones_dispositivo p ON p.codigo_suministro = s.codigo_suministro
            AND p.id_dispositivo = s.id_dispositivo
        WHERE e.estado = 'PENDIENTE' AND s.expirada_en_utc IS NULL
            AND p.habilitadas = TRUE AND p.permiso = 'CONCEDIDO'
            AND e.aviso_registrado_en_utc >= p.actualizada_en_utc
        """;
    private final JdbcTemplate jdbc;
    private final TransactionTemplate tx;
    public RepositorioWnsJdbc(JdbcTemplate jdbc, PlatformTransactionManager gestor) {
        this.jdbc = jdbc;
        tx = new TransactionTemplate(gestor);
        tx.setIsolationLevel(TransactionDefinition.ISOLATION_READ_COMMITTED);
        tx.setTimeout(10);
    }
    @Override public Registro registrar(CodigoSuministro suministro, UUID dispositivo, CanalWns canal, Instant ahora) {
        var codigo = suministro.valor(); var id = dispositivo.toString();
        try {
            return tx.execute(t -> {
                if (jdbc.queryForList("""
                    SELECT id_dispositivo FROM preferencias_notificaciones_dispositivo
                    WHERE codigo_suministro = ? AND id_dispositivo = ? AND habilitadas = TRUE
                        AND permiso = 'CONCEDIDO' FOR UPDATE
                    """, String.class, codigo, id).isEmpty()) return Registro.PREFERENCIA_INACTIVA;
                var huellas = jdbc.queryForList("SELECT huella_canal FROM dispositivos_wns WHERE id_dispositivo = ? FOR UPDATE", String.class, id);
                var huella = TokenOpaco.huellaDe(canal.valor());
                if (huellas.isEmpty()) {
                    jdbc.update("INSERT INTO dispositivos_wns VALUES (?, ?, ?, ?)", id, huella, canal.valor(), utc(ahora));
                } else if (!huellas.getFirst().equals(huella)) {
                    jdbc.update("UPDATE dispositivos_wns SET huella_canal = ?, canal = ?, actualizada_en_utc = ? WHERE id_dispositivo = ?", huella, canal.valor(), utc(ahora), id);
                }
                if (!jdbc.queryForList("""
                    SELECT id_suscripcion FROM receptores_wns WHERE codigo_suministro = ?
                        AND id_dispositivo = ? AND expirada_en_utc IS NULL FOR UPDATE
                    """, String.class, codigo, id).isEmpty()) return Registro.GUARDADA;
                eliminar(suministro, dispositivo);
                jdbc.update("INSERT INTO receptores_wns (id_suscripcion, codigo_suministro, id_dispositivo, registrada_en_utc) VALUES (?, ?, ?, ?)", UUID.randomUUID().toString(), codigo, id, utc(ahora));
                return Registro.GUARDADA;
            });
        } catch (DuplicateKeyException error) { return Registro.CANAL_AJENO; }
        catch (DataAccessException | TransactionException error) { throw new NoDisponible(error); }
    }
    @Override public Optional<Recepcion> consultar(CodigoSuministro suministro, UUID dispositivo) {
        try {
            return jdbc.query("SELECT registrada_en_utc, expirada_en_utc FROM receptores_wns WHERE codigo_suministro = ? AND id_dispositivo = ?", (fila,i) -> new Recepcion(fila.getObject(1,LocalDateTime.class).toInstant(ZoneOffset.UTC),fila.getObject(2)!=null), suministro.valor(),dispositivo.toString()).stream().findFirst();
        } catch (DataAccessException error) { throw new NoDisponible(error); }
    }
    @Override public void eliminar(CodigoSuministro suministro, UUID dispositivo) {
        try { jdbc.update("DELETE FROM receptores_wns WHERE codigo_suministro = ? AND id_dispositivo = ?", suministro.valor(),dispositivo.toString()); }
        catch (DataAccessException error) { throw new NoDisponible(error); }
    }
    @Override public Optional<Prueba> reservarPrueba(CodigoSuministro suministro, UUID dispositivo, Instant ahora) {
        try {
            return tx.execute(t -> {
                // Serializa las solicitudes del receptor, incluso entre varios procesos.
                var receptores = jdbc.query("""
                    SELECT s.id_suscripcion, d.canal FROM receptores_wns s
                    JOIN dispositivos_wns d ON d.id_dispositivo = s.id_dispositivo
                    JOIN preferencias_notificaciones_dispositivo p ON p.codigo_suministro = s.codigo_suministro
                        AND p.id_dispositivo = s.id_dispositivo
                    WHERE s.codigo_suministro = ? AND s.id_dispositivo = ? AND s.expirada_en_utc IS NULL
                        AND p.habilitadas = TRUE AND p.permiso = 'CONCEDIDO' FOR UPDATE
                    """, (fila,i) -> Map.entry(fila.getString(1), new CanalWns(fila.getString(2))), suministro.valor(), dispositivo.toString());
                if (receptores.isEmpty()) return Optional.empty();
                var receptor = receptores.getFirst();
                var previas = jdbc.query("SELECT ultima_solicitud_en_utc FROM pruebas_recepcion_wns WHERE id_suscripcion = ?",
                    (fila,i) -> fila.getObject(1, LocalDateTime.class).toInstant(ZoneOffset.UTC), receptor.getKey());
                if (!previas.isEmpty() && ahora.isBefore(previas.getFirst().plusSeconds(60))) {
                    return Optional.of(new Prueba(null, previas.getFirst().plusSeconds(60)));
                }
                jdbc.update("""
                    INSERT INTO pruebas_recepcion_wns (id_suscripcion, ultima_solicitud_en_utc) VALUES (?, ?)
                    ON DUPLICATE KEY UPDATE ultima_solicitud_en_utc = ?
                    """, receptor.getKey(), utc(ahora), utc(ahora));
                return Optional.of(new Prueba(receptor.getValue(), null));
            });
        } catch (DataAccessException | TransactionException error) { throw new NoDisponible(error); }
    }
    @Override public void encolar(Instant ahora) {
        jdbc.update("""
            INSERT INTO entregas_wns (id_suscripcion, tipo, periodo, aviso_registrado_en_utc, proximo_intento_utc)
            SELECT s.id_suscripcion, n.tipo, n.periodo, n.registrada, ?
            FROM receptores_wns s
            JOIN preferencias_notificaciones_dispositivo p ON p.codigo_suministro = s.codigo_suministro AND p.id_dispositivo = s.id_dispositivo
            JOIN (
                SELECT codigo_suministro, 'ALERTA_CONSUMO' AS tipo, periodo, detectada_en_utc AS registrada FROM alertas_consumo
                UNION ALL
                SELECT codigo_suministro, 'RECIBO_DISPONIBLE', periodo, registrado_en_utc FROM avisos_recibo
            ) n ON n.codigo_suministro = s.codigo_suministro
            WHERE s.expirada_en_utc IS NULL AND p.habilitadas = TRUE AND p.permiso = 'CONCEDIDO'
                AND n.registrada >= s.registrada_en_utc AND n.registrada >= p.actualizada_en_utc
                AND NOT EXISTS (SELECT 1 FROM entregas_wns e WHERE e.id_suscripcion = s.id_suscripcion AND e.tipo = n.tipo AND e.periodo = n.periodo)
            ORDER BY n.registrada, s.id_suscripcion, n.tipo, n.periodo LIMIT 100
            ON DUPLICATE KEY UPDATE intentos = entregas_wns.intentos
            """, utc(ahora));
    }
    @Override public Optional<Reserva> reservar(Instant ahora) {
        return tx.execute(t -> {
            String tokenReserva = UUID.randomUUID().toString();
            var tareas = jdbc.query("SELECT e.id_suscripcion, e.tipo, e.periodo, e.intentos, s.codigo_suministro, e.aviso_registrado_en_utc, d.canal\n" + ENTREGABLES + """
                AND e.proximo_intento_utc <= ? AND (e.reserva_hasta_utc IS NULL OR e.reserva_hasta_utc <= ?)
                ORDER BY e.proximo_intento_utc, e.id_suscripcion, e.tipo, e.periodo LIMIT 1 FOR UPDATE
                """, (fila,i) -> new Reserva(fila.getString(1),tokenReserva,
                    new Notificacion.Clave(Notificacion.Tipo.valueOf(fila.getString(2)),YearMonth.from(fila.getObject(3,LocalDate.class))),fila.getInt(4),new CodigoSuministro(fila.getString(5)),fila.getObject(6,LocalDateTime.class).toInstant(ZoneOffset.UTC),new CanalWns(fila.getString(7))),utc(ahora),utc(ahora));
            if (tareas.isEmpty()) return Optional.empty();
            var r = tareas.getFirst();
            jdbc.update("UPDATE entregas_wns SET reserva_token = ?, reserva_hasta_utc = ? WHERE id_suscripcion = ? AND tipo = ? AND periodo = ?",tokenReserva,utc(ahora.plusSeconds(60)),r.idSuscripcion(),r.aviso().tipo().name(),r.aviso().periodo().atDay(1));
            return Optional.of(r);
        });
    }
    @Override public boolean vigente(Reserva r, Instant ahora) {
        return !jdbc.queryForList("SELECT e.id_suscripcion\n" + ENTREGABLES + """
            AND e.id_suscripcion = ? AND e.tipo = ? AND e.periodo = ? AND e.reserva_token = ?
            AND e.reserva_hasta_utc > ? AND d.huella_canal = ?
            """,String.class,r.idSuscripcion(),r.aviso().tipo().name(),r.aviso().periodo().atDay(1),r.tokenReserva(),utc(ahora),TokenOpaco.huellaDe(r.canalWns().valor())).isEmpty();
    }
    @Override public void finalizar(Reserva r, Estado estado, Instant proximoIntento, Instant ahora) {
        tx.executeWithoutResult(t -> {
            var huellas=jdbc.queryForList("""
                SELECT d.huella_canal FROM dispositivos_wns d JOIN receptores_wns s ON s.id_dispositivo = d.id_dispositivo
                WHERE s.id_suscripcion = ? FOR UPDATE
                """,String.class,r.idSuscripcion());
            if (huellas.isEmpty()) return;
            if (!huellas.getFirst().equals(TokenOpaco.huellaDe(r.canalWns().valor()))) {
                // Una respuesta del canal viejo no puede invalidar el reemplazo.
                jdbc.update("UPDATE entregas_wns SET reserva_token = NULL, reserva_hasta_utc = NULL WHERE id_suscripcion = ? AND tipo = ? AND periodo = ? AND reserva_token = ?",r.idSuscripcion(),r.aviso().tipo().name(),r.aviso().periodo().atDay(1),r.tokenReserva());
                return;
            }
            int filas=jdbc.update("""
                UPDATE entregas_wns SET estado = ?, intentos = intentos + 1, proximo_intento_utc = ?, reserva_token = NULL, reserva_hasta_utc = NULL
                WHERE id_suscripcion = ? AND tipo = ? AND periodo = ? AND reserva_token = ? AND reserva_hasta_utc > ?
                """,estado.name(),utc(proximoIntento),r.idSuscripcion(),r.aviso().tipo().name(),r.aviso().periodo().atDay(1),r.tokenReserva(),utc(ahora));
            if (filas==1 && estado==Estado.EXPIRADA) {
                jdbc.update("UPDATE receptores_wns SET expirada_en_utc = ? WHERE id_suscripcion = ?",utc(ahora),r.idSuscripcion());
                jdbc.update("UPDATE entregas_wns SET estado = 'EXPIRADA', reserva_token = NULL, reserva_hasta_utc = NULL WHERE id_suscripcion = ? AND estado = 'PENDIENTE'",r.idSuscripcion());
            }
        });
    }
}
