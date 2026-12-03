package pe.nivora.backend.notificaciones.infraestructura;
import java.nio.file.Path;
import java.time.Clock;
import org.slf4j.*;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.*;
import org.springframework.context.annotation.*;
import org.springframework.scheduling.annotation.*;
import tools.jackson.databind.json.JsonMapper;
import pe.nivora.backend.notificaciones.aplicacion.DespacharFcm;
import pe.nivora.backend.notificaciones.dominio.*;

@Configuration(proxyBeanMethods=false)
@EnableScheduling
@ConditionalOnWebApplication(type=ConditionalOnWebApplication.Type.SERVLET)
@ConditionalOnProperty(name="nivora.fcm.habilitado",havingValue="true")
public class FcmConfiguracion {
    private static final Logger LOG=LoggerFactory.getLogger(FcmConfiguracion.class);
    private final DespacharFcm despachar;
    public FcmConfiguracion(DespacharFcm despachar) {this.despachar=despachar;}
    @Bean static EmisorFcm emisorFcm(@Value("${NIVORA_FCM_CREDENCIALES:}") String archivo,JsonMapper json) {
        if (archivo.isBlank()) throw new IllegalArgumentException("Configura NIVORA_FCM_CREDENCIALES con un archivo fuera del repositorio.");
        return EmisorFcmHttp.desdeArchivo(Path.of(archivo),json);
    }
    @Bean static DespacharFcm despacharFcm(RepositorioFcm repositorio,EmisorFcm emisor,Clock reloj) {return new DespacharFcm(repositorio,emisor,reloj);}
    @Scheduled(initialDelayString="${nivora.fcm.intervalo-ms:10000}",fixedDelayString="${nivora.fcm.intervalo-ms:10000}")
    public void ejecutar() {
        try {despachar.ejecutar();}
        catch(InterruptedException error) {Thread.currentThread().interrupt();}
        catch(RuntimeException error) {LOG.warn("No se pudo completar el ciclo FCM. Causa: {}.",error.getClass().getSimpleName());}
    }
}
