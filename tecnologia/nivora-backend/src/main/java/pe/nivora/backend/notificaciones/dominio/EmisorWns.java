package pe.nivora.backend.notificaciones.dominio;
import java.time.Instant;
public interface EmisorWns {
    Respuesta enviar(RepositorioWns.Reserva reserva, Instant ahora) throws InterruptedException;
    default Respuesta probar(pe.nivora.backend.acceso.dominio.CodigoSuministro suministro, CanalWns canal, Instant ahora) throws InterruptedException {
        return new Respuesta(Resultado.RECHAZADA, null);
    }
    enum Resultado { ACEPTADA, EXPIRADA, RECHAZADA, TEMPORAL }
    record Respuesta(Resultado resultado, Instant reintentarDesde) {}
}
