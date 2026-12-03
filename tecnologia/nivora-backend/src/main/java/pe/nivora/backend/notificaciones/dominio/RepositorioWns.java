package pe.nivora.backend.notificaciones.dominio;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import pe.nivora.backend.acceso.dominio.CodigoSuministro;

public interface RepositorioWns {
    Registro registrar(CodigoSuministro suministro, UUID dispositivo, CanalWns canal, Instant ahora);
    Optional<Recepcion> consultar(CodigoSuministro suministro, UUID dispositivo);
    void eliminar(CodigoSuministro suministro, UUID dispositivo);
    Optional<Prueba> reservarPrueba(CodigoSuministro suministro, UUID dispositivo, Instant ahora);
    record Prueba(CanalWns canal, Instant reintentarDesde) {
        public Prueba {
            if ((canal == null) == (reintentarDesde == null)) throw new IllegalArgumentException();
        }
        @Override public String toString() { return "PruebaWns[oculta]"; }
    }
    void encolar(Instant ahora);
    Optional<Reserva> reservar(Instant ahora);
    boolean vigente(Reserva reserva, Instant ahora);
    void finalizar(Reserva reserva, Estado estado, Instant proximoIntento, Instant ahora);
    enum Registro { GUARDADA, PREFERENCIA_INACTIVA, CANAL_AJENO }
    enum Estado { PENDIENTE, ACEPTADA, FALLIDA, EXPIRADA }
    record Recepcion(Instant registradaEn, boolean expirada) {}
    record Reserva(String idSuscripcion, String tokenReserva, Notificacion.Clave aviso, int intentos,
            CodigoSuministro suministro, Instant registradaEn, CanalWns canalWns) {
        @Override public String toString() { return "ReservaWns[oculta]"; }
    }
    class NoDisponible extends RuntimeException {
        public NoDisponible(Throwable causa) { super("No se pudo comprobar la recepción Windows.", causa); }
    }
}
