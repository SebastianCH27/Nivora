package pe.nivora.backend.notificaciones.infraestructura;
import java.nio.file.Path;
import java.time.Clock;
import org.slf4j.*;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.*;
import org.springframework.context.annotation.*;
import org.springframework.scheduling.annotation.*;
import tools.jackson.databind.json.JsonMapper;
import pe.nivora.backend.notificaciones.aplicacion.DespacharWns;
import pe.nivora.backend.notificaciones.dominio.*;

@Configuration(proxyBeanMethods=false)
@EnableScheduling
@ConditionalOnWebApplication(type=ConditionalOnWebApplication.Type.SERVLET)
@ConditionalOnProperty(name="nivora.wns.habilitado",havingValue="true")
public class WnsConfiguracion {
    private static final Logger LOG=LoggerFactory.getLogger(WnsConfiguracion.class);
    private final DespacharWns despachar;
    public WnsConfiguracion(DespacharWns despachar) {this.despachar=despachar;}
    @Bean static EmisorWns emisorWns(@Value("${NIVORA_WNS_SECRETO:}") String archivo,
        @Value("${NIVORA_WNS_CLIENTE:d5dc9335-89d3-415c-95af-83eb505893d3}") String cliente,
        @Value("${NIVORA_WNS_INQUILINO:f95774ac-9a23-433b-9872-2515910da8a3}") String inquilino,JsonMapper json) {
        if(archivo.isBlank()) throw new IllegalArgumentException("Configura NIVORA_WNS_SECRETO con un archivo fuera del repositorio.");
        return EmisorWnsHttp.desdeArchivo(cliente,inquilino,Path.of(archivo),json);
    }
    @Bean static DespacharWns despacharWns(RepositorioWns repositorio,EmisorWns emisor,Clock reloj) {return new DespacharWns(repositorio,emisor,reloj);}
    @Scheduled(initialDelayString="${nivora.wns.intervalo-ms:10000}",fixedDelayString="${nivora.wns.intervalo-ms:10000}")
    public void ejecutar() {
        try {despachar.ejecutar();}
        catch(InterruptedException e) {Thread.currentThread().interrupt();}
        catch(RuntimeException e) {LOG.warn("No se pudo completar el ciclo WNS. Causa: {}.",e.getClass().getSimpleName());}
    }
}
