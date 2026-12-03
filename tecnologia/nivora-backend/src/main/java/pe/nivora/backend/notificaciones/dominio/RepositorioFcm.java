package pe.nivora.backend.notificaciones.dominio;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import pe.nivora.backend.acceso.dominio.CodigoSuministro;

public interface RepositorioFcm {
    Registro registrar(CodigoSuministro suministro, UUID dispositivo, TokenFcm token, Instant ahora);
    Optional<Recepcion> consultar(CodigoSuministro suministro, UUID dispositivo);
    void eliminar(CodigoSuministro suministro, UUID dispositivo);
    Optional<Prueba> reservarPrueba(CodigoSuministro suministro, UUID dispositivo, Instant ahora);
    record Prueba(TokenFcm token, Instant reintentarDesde) {
        public Prueba {
            if ((token == null) == (reintentarDesde == null)) throw new IllegalArgumentException();
        }
        @Override public String toString() { return "PruebaFcm[oculta]"; }
    }
    void encolar(Instant ahora);
    Optional<Reserva> reservar(Instant ahora);
    boolean vigente(Reserva reserva, Instant ahora);
    void finalizar(Reserva reserva, Estado estado, Instant proximoIntento, Instant ahora);
    enum Registro { GUARDADA, PREFERENCIA_INACTIVA, TOKEN_AJENO }
    enum Estado { PENDIENTE, ACEPTADA, FALLIDA, EXPIRADA }
    record Recepcion(Instant registradaEn, boolean expirada) {}
    record Reserva(String idSuscripcion, String tokenReserva, Notificacion.Clave aviso, int intentos,
            CodigoSuministro suministro, Instant registradaEn, TokenFcm tokenFcm) {
        @Override public String toString() { return "ReservaFcm[oculta]"; }
    }
    class NoDisponible extends RuntimeException {
        public NoDisponible(Throwable causa) { super("No se pudo comprobar la recepción Android.", causa); }
    }
}
