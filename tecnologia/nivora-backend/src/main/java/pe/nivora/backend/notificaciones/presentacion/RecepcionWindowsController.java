package pe.nivora.backend.notificaciones.presentacion;
import java.io.IOException;
import java.time.*;
import java.util.*;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.http.*;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import pe.nivora.backend.acceso.infraestructura.seguridad.PrincipalConsulta;
import pe.nivora.backend.acceso.presentacion.LectorSolicitudAdministrativa;
import pe.nivora.backend.notificaciones.dominio.*;

@RestController
@RequestMapping("/api/v1/acceso/consulta/notificaciones/dispositivos/{id}/recepcion-windows")
public class RecepcionWindowsController {
    private final RepositorioWns repositorio;
    private final ObjectProvider<EmisorWns> emisor;
    private final LectorSolicitudAdministrativa lector;
    private final Clock reloj;
    public RecepcionWindowsController(RepositorioWns repositorio,ObjectProvider<EmisorWns> emisor,LectorSolicitudAdministrativa lector,Clock reloj) {
        this.repositorio=repositorio;this.emisor=emisor;this.lector=lector;this.reloj=reloj;
    }
    @GetMapping(produces=MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<EstadoRecepcionWindows> consultar(@AuthenticationPrincipal PrincipalConsulta principal,@PathVariable("id") String id) {
        var registro=repositorio.consultar(principal.sesion().codigoSuministro(),dispositivo(id));
        return ResponseEntity.ok().cacheControl(CacheControl.noStore()).body(new EstadoRecepcionWindows(id,emisor.getIfAvailable()!=null,
            registro.isPresent()&&!registro.get().expirada(),registro.map(RepositorioWns.Recepcion::registradaEn).orElse(null)));
    }
    @PutMapping
    public ResponseEntity<?> registrar(@AuthenticationPrincipal PrincipalConsulta principal,@PathVariable("id") String id,HttpServletRequest solicitud) throws IOException {
        UUID dispositivo=dispositivo(id);
        if (emisor.getIfAvailable()==null) return problema(503,"La recepción Windows no está habilitada en el servidor.");
        var datos=lector.leer(solicitud,Set.of("canal"),Set.of());
        var canal=new CanalWns(LectorSolicitudAdministrativa.texto(datos,"canal"));
        return switch(repositorio.registrar(principal.sesion().codigoSuministro(),dispositivo,canal,reloj.instant())) {
            case GUARDADA -> sinContenido();
            case PREFERENCIA_INACTIVA -> problema(409,"Activa las notificaciones con permiso concedido antes de registrar la recepción.");
            case CANAL_AJENO -> problema(409,"El receptor pertenece a otra instalación. Vuelve a abrir Nivora en este dispositivo.");
        };
    }
    @PostMapping("/prueba")
    public ResponseEntity<?> probar(@AuthenticationPrincipal PrincipalConsulta principal,@PathVariable("id") String id,HttpServletRequest solicitud) throws IOException {
        UUID dispositivo=dispositivo(id);
        var emisorActual=emisor.getIfAvailable();
        if (emisorActual==null) return problema(503,"La recepción Windows no está habilitada en el servidor.");
        lector.leer(solicitud,Set.of(),Set.of());
        var ahora=reloj.instant();
        var reserva=repositorio.reservarPrueba(principal.sesion().codigoSuministro(),dispositivo,ahora);
        if (reserva.isEmpty()) return problema(409,"Comprueba el registro del receptor y activa las notificaciones con permiso concedido.");
        var prueba=reserva.get();
        if (prueba.reintentarDesde()!=null) {
            long segundos=Math.max(1,(Duration.between(ahora,prueba.reintentarDesde()).toMillis()+999)/1000);
            return ResponseEntity.status(429).cacheControl(CacheControl.noStore()).header("Retry-After",Long.toString(segundos))
                .body(ProblemDetail.forStatusAndDetail(HttpStatus.TOO_MANY_REQUESTS,"Espera antes de enviar otro aviso de prueba."));
        }
        try {
            return switch(emisorActual.probar(principal.sesion().codigoSuministro(),prueba.canal(),ahora).resultado()) {
                case ACEPTADA -> sinContenido();
                case EXPIRADA -> problema(410,"Microsoft WNS indica que el receptor caducó. Registra de nuevo la recepción Windows.");
                case RECHAZADA -> problema(502,"Microsoft WNS rechazó el aviso de prueba. Comprueba la identidad WNS de la app y las credenciales del servidor.");
                case TEMPORAL -> problema(503,"No se pudo enviar el aviso a Microsoft WNS. Comprueba la conexión y vuelve a intentarlo en un minuto.");
            };
        } catch (InterruptedException error) {
            Thread.currentThread().interrupt();
            return problema(503,"Se interrumpió el envío del aviso de prueba. Vuelve a intentarlo en un minuto.");
        }
    }
    @DeleteMapping
    public ResponseEntity<Void> retirar(@AuthenticationPrincipal PrincipalConsulta principal,@PathVariable("id") String id) {
        repositorio.eliminar(principal.sesion().codigoSuministro(),dispositivo(id));return sinContenido();
    }
    private static UUID dispositivo(String id) {var uuid=UUID.fromString(id);if(!uuid.toString().equals(id)) throw new IllegalArgumentException();return uuid;}
    private static ResponseEntity<Void> sinContenido() {return ResponseEntity.noContent().cacheControl(CacheControl.noStore()).build();}
    private static ResponseEntity<ProblemDetail> problema(int estado,String mensaje) {
        var detalle=ProblemDetail.forStatusAndDetail(HttpStatusCode.valueOf(estado),mensaje);detalle.setTitle("Recepción Windows");
        return ResponseEntity.status(estado).cacheControl(CacheControl.noStore()).body(detalle);
    }
    @ExceptionHandler(RepositorioWns.NoDisponible.class) ResponseEntity<ProblemDetail> almacenamiento() {return problema(503,"No se pudo comprobar la recepción Windows. Vuelve a intentarlo.");}
    @ExceptionHandler(IllegalArgumentException.class) ResponseEntity<ProblemDetail> invalida() {return problema(400,"Comprueba el identificador y el canal de recepción Windows.");}
    @ExceptionHandler(LectorSolicitudAdministrativa.FormatoSolicitudException.class) ResponseEntity<ProblemDetail> formato(LectorSolicitudAdministrativa.FormatoSolicitudException e) {return problema(e.estado(),"Envía un objeto JSON UTF-8 válido: solo canal para registrar o un objeto vacío para probar, sin campos duplicados ni adicionales.");}
    public record EstadoRecepcionWindows(String idDispositivo,boolean servicioDisponible,boolean registrada,Instant registradaEn) {}
}
