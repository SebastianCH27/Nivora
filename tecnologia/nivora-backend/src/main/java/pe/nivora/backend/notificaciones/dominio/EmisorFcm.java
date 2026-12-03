package pe.nivora.backend.notificaciones.dominio;
import java.time.Instant;
public interface EmisorFcm {
    Respuesta enviar(RepositorioFcm.Reserva reserva, Instant ahora) throws InterruptedException;
    default Respuesta probar(pe.nivora.backend.acceso.dominio.CodigoSuministro suministro, TokenFcm token, Instant ahora) throws InterruptedException {
        return new Respuesta(Resultado.RECHAZADA, null);
    }
    enum Resultado { ACEPTADA, EXPIRADA, RECHAZADA, TEMPORAL }
    record Respuesta(Resultado resultado, Instant reintentarDesde) {}
}
