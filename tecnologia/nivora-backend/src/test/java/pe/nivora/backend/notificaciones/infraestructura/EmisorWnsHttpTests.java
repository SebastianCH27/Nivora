package pe.nivora.backend.notificaciones.infraestructura;

import com.sun.net.httpserver.HttpServer;
import java.net.*;
import java.net.http.*;
import java.nio.charset.StandardCharsets;
import java.time.*;
import java.util.*;
import java.util.concurrent.*;
import java.util.concurrent.atomic.*;
import org.junit.jupiter.api.*;
import tools.jackson.databind.json.JsonMapper;
import pe.nivora.backend.acceso.dominio.CodigoSuministro;
import pe.nivora.backend.notificaciones.dominio.*;
import static org.junit.jupiter.api.Assertions.*;

class EmisorWnsHttpTests {
    final JsonMapper json=new JsonMapper();final Instant ahora=Instant.parse("2026-12-03T08:00:00Z");
    final CanalWns canal=new CanalWns("https://equipo.notify.windows.com/?token=canal_privado");
    HttpServer servidor;URI base;AtomicInteger auth=new AtomicInteger(),estado=new AtomicInteger(200);
    LinkedBlockingQueue<String> datos=new LinkedBlockingQueue<>();String formulario;
    @BeforeEach void preparar() throws Exception {
        servidor=HttpServer.create(new InetSocketAddress("127.0.0.1",0),0);base=URI.create("http://127.0.0.1:"+servidor.getAddress().getPort());
        servidor.createContext("/token",q->{auth.incrementAndGet();formulario=new String(q.getRequestBody().readAllBytes(),StandardCharsets.UTF_8);
            byte[] b="{\"access_token\":\"credencial_privada\",\"token_type\":\"Bearer\",\"expires_in\":3600}".getBytes(StandardCharsets.UTF_8);
            q.sendResponseHeaders(200,b.length);q.getResponseBody().write(b);q.close();});
        servidor.createContext("/send",q->{
            assertEquals("Bearer credencial_privada",q.getRequestHeaders().getFirst("Authorization"));
            assertEquals("wns/raw",q.getRequestHeaders().getFirst("X-WNS-Type"));
            assertEquals("application/octet-stream",q.getRequestHeaders().getFirst("Content-Type"));
            datos.add(new String(q.getRequestBody().readAllBytes(),StandardCharsets.UTF_8));
            q.sendResponseHeaders(estado.get(),-1);q.close();});servidor.start();
    }
    @AfterEach void cerrar(){servidor.stop(0);}
    EmisorWnsHttp emisor(){return new EmisorWnsHttp(base.resolve("/token"),"cliente","secreto+A&B=C",json,
        HttpClient.newBuilder().followRedirects(HttpClient.Redirect.NEVER).build(),c->base.resolve("/send"));}
    @Test void soloCanalesHttpsMicrosoftSinCredencialesFragmentosOPuertosAjenos() {
        for(String s:List.of("http://equipo.notify.windows.com/?token=x","https://ejemplo.com/?token=x",
            "https://equipo.notify.windows.com.ejemplo.org/?token=x","https://equipo.notify.windows.com:444/?token=x",
            "https://u:clave@equipo.notify.windows.com/?token=x","https://equipo.notify.windows.com/?token=x#parte",
            "https://equipo.notify.windows.com/","https://127.0.0.1/?token=x","x".repeat(4097))) {
            var e=assertThrows(IllegalArgumentException.class,()->new CanalWns(s));assertFalse(e.toString().contains("clave"));
        }
        assertEquals(canal,new CanalWns("HTTPS://EQUIPO.NOTIFY.WINDOWS.COM:443/?token=canal_privado"));
        assertFalse(canal.toString().contains("canal_privado"));
    }
    @Test void pruebaTecnicaUsaUuidPropioCacheTokenYNoIncluyeCredencialesEnAviso() throws Exception {
        var e=emisor();String previo=null;
        for(int i=0;i<2;i++){
            assertEquals(EmisorWns.Resultado.ACEPTADA,e.probar(new CodigoSuministro("13100390"),canal,ahora).resultado());
            var d=json.readTree(datos.poll(2,TimeUnit.SECONDS));assertEquals("PRUEBA",d.path("tipo").asText());
            assertEquals("13100390",d.path("suministro").asText());String id=d.path("id").asText();UUID.fromString(id.substring(7));
            assertNotEquals(previo,id);previo=id;assertFalse(d.toString().contains("credencial_privada"));assertFalse(d.has("dni"));
        }
        assertEquals(1,auth.get());assertTrue(formulario.contains("client_secret=secreto%2BA%26B%3DC"));
        assertTrue(formulario.contains("scope=https%3A%2F%2Fwns.windows.com%2F.default"));
    }
    @Test void avisoRealConservaIdentidadPeriodoYSuministro() throws Exception {
        var r=new RepositorioWns.Reserva("id","lease",new Notificacion.Clave(Notificacion.Tipo.RECIBO_DISPONIBLE,YearMonth.of(2026,11)),0,new CodigoSuministro("1"),ahora,canal);
        assertEquals(EmisorWns.Resultado.ACEPTADA,emisor().enviar(r,ahora).resultado());
        var d=json.readTree(datos.poll(2,TimeUnit.SECONDS));assertEquals("RECIBO_DISPONIBLE:2026-11",d.path("id").asText());
        assertEquals(ahora.toString(),d.path("registradaEn").asText());assertFalse(r.toString().contains(canal.valor()));
    }
    @Test void clasificaEstadoDeCanalYCotaReintento() {
        var e=emisor();assertEquals(EmisorWns.Resultado.EXPIRADA,e.interpretar(410,"",ahora).resultado());
        assertEquals(EmisorWns.Resultado.RECHAZADA,e.interpretar(403,"",ahora).resultado());
        assertEquals(EmisorWns.Resultado.RECHAZADA,e.interpretar(302,"",ahora).resultado());
        assertEquals(ahora.plusSeconds(86400),e.interpretar(429,"99999999",ahora).reintentarDesde());
        assertEquals(EmisorWns.Resultado.TEMPORAL,e.interpretar(503,"",ahora).resultado());
    }
    @Test void rechazoDeTokenInvalidaCacheParaIntentoPosterior() throws Exception {
        var e=emisor();estado.set(401);assertEquals(EmisorWns.Resultado.TEMPORAL,e.probar(new CodigoSuministro("1"),canal,ahora).resultado());
        estado.set(200);assertEquals(EmisorWns.Resultado.ACEPTADA,e.probar(new CodigoSuministro("1"),canal,ahora.plusSeconds(30)).resultado());assertEquals(2,auth.get());
    }
    @Test void oauthNoSigueRedirecciones() throws Exception {
        servidor.removeContext("/token");servidor.createContext("/token",q->{q.getResponseHeaders().add("Location",base.resolve("/send").toString());q.sendResponseHeaders(302,-1);q.close();});
        assertEquals(EmisorWns.Resultado.TEMPORAL,emisor().probar(new CodigoSuministro("1"),canal,ahora).resultado());assertTrue(datos.isEmpty());
    }
    @Test void archivoInvalidoNoPublicaRutaContenidoOCausa() throws Exception {
        var p=java.nio.file.Files.createTempFile("nivora-secreto-",".txt");
        try{java.nio.file.Files.writeString(p,"secreto con espacios");var e=assertThrows(IllegalArgumentException.class,()->EmisorWnsHttp.desdeArchivo("id","tenant",p,json));
            assertFalse(e.toString().contains(p.toString()));assertFalse(e.toString().contains("secreto con espacios"));assertNull(e.getCause());}
        finally{java.nio.file.Files.delete(p);}
    }
}
