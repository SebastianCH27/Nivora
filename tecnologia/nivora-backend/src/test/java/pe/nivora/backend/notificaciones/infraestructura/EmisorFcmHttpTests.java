package pe.nivora.backend.notificaciones.infraestructura;
import java.net.*;
import java.net.http.*;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.*;
import com.sun.net.httpserver.HttpServer;
import tools.jackson.databind.json.JsonMapper;
import pe.nivora.backend.acceso.dominio.CodigoSuministro;
import pe.nivora.backend.notificaciones.dominio.*;
import static org.junit.jupiter.api.Assertions.*;

class EmisorFcmHttpTests {
    final JsonMapper json=new JsonMapper();
    final Instant ahora=Instant.parse("2026-12-02T12:00:00Z");
    EmisorFcmHttp emisor=new EmisorFcmHttp(URI.create("https://fcm.googleapis.com/v1/projects/prueba/messages:send"),()->"credencial",json,HttpClient.newHttpClient());
    @Test void distingueAceptacionDeTokenNoRegistrado() {
        assertEquals(EmisorFcm.Resultado.ACEPTADA,emisor.interpretar(200,new byte[0],"",ahora).resultado());
        var cuerpo="{\"error\":{\"details\":[{\"@type\":\"type.googleapis.com/google.firebase.fcm.v1.FcmError\",\"errorCode\":\"UNREGISTERED\"}]}}";
        assertEquals(EmisorFcm.Resultado.EXPIRADA,emisor.interpretar(404,cuerpo.getBytes(),"",ahora).resultado());
        assertEquals(EmisorFcm.Resultado.RECHAZADA,emisor.interpretar(404,"{}".getBytes(),"",ahora).resultado());
    }
    @Test void reintentosYLimitesDeEspera() {
        for(int estado:List.of(401,429,500,503)) assertEquals(EmisorFcm.Resultado.TEMPORAL,emisor.interpretar(estado,new byte[0],"",ahora).resultado());
        assertEquals(ahora.plusSeconds(120),emisor.interpretar(429,new byte[0],"120",ahora).reintentarDesde());
        assertEquals(ahora.plusSeconds(86400),emisor.interpretar(503,new byte[0],"999999",ahora).reintentarDesde());
        for(int estado:List.of(302,400,403)) assertEquals(EmisorFcm.Resultado.RECHAZADA,emisor.interpretar(estado,new byte[0],"",ahora).resultado());
    }
    @Test void envioHttpV1UsaDatosYSoloUnaInstalacion() throws Exception {
        var servidor=HttpServer.create(new InetSocketAddress("127.0.0.1",0),0);
        var recibido=new java.util.concurrent.CompletableFuture<String>();
        servidor.createContext("/send",q->{
            assertEquals("Bearer credencial",q.getRequestHeaders().getFirst("Authorization"));
            recibido.complete(new String(q.getRequestBody().readAllBytes(),java.nio.charset.StandardCharsets.UTF_8));
            q.sendResponseHeaders(200,0);q.getResponseBody().close();
        });servidor.start();
        try {
            var local=new EmisorFcmHttp(URI.create("http://127.0.0.1:"+servidor.getAddress().getPort()+"/send"),()->"credencial",json,HttpClient.newBuilder().followRedirects(HttpClient.Redirect.NEVER).build());
            var r=new RepositorioFcm.Reserva(UUID.randomUUID().toString(),UUID.randomUUID().toString(),new Notificacion.Clave(Notificacion.Tipo.ALERTA_CONSUMO,YearMonth.of(2026,12)),0,new CodigoSuministro("13100390"),ahora,new TokenFcm("token_fcm_para_prueba_123456789"));
            assertEquals(EmisorFcm.Resultado.ACEPTADA,local.enviar(r,ahora).resultado());
            var mensaje=json.readTree(recibido.get()).get("message");assertFalse(mensaje.has("notification"));
            assertEquals(r.tokenFcm().valor(),mensaje.get("token").asText());assertEquals("13100390",mensaje.get("data").get("suministro").asText());
            assertEquals("HIGH",mensaje.get("android").get("priority").asText());assertEquals("600s",mensaje.get("android").get("ttl").asText());
        } finally {servidor.stop(0);}
    }
    @Test void falloAlObtenerCredencialSeReintentaSinExponerla() throws Exception {
        var local=new EmisorFcmHttp(URI.create("https://fcm.googleapis.com/send"),()->{throw new java.io.IOException("no imprimir");},json,HttpClient.newHttpClient());
        var r=new RepositorioFcm.Reserva("id","reserva",new Notificacion.Clave(Notificacion.Tipo.RECIBO_DISPONIBLE,YearMonth.of(2026,12)),0,new CodigoSuministro("1"),ahora,new TokenFcm("token_fcm_para_prueba_123456789"));
        assertEquals(EmisorFcm.Resultado.TEMPORAL,local.enviar(r,ahora).resultado());
    }
    @Test void tokenOpacoNoSeImprimeYRechazaFormatoPeligroso() {
        var token=new TokenFcm("token_fcm_para_prueba_123456789");assertFalse(token.toString().contains(token.valor()));
        for(var valor:List.of("corto","a".repeat(4097),"https://ejemplo.com/token","dato con espacios 1234567890")) assertThrows(IllegalArgumentException.class,()->new TokenFcm(valor));
    }
    @Test void archivoInvalidoNoExponeRutaNiContenido() throws Exception {
        var archivo=java.nio.file.Files.createTempFile("nivora-cuenta-", ".json");
        try {
            java.nio.file.Files.writeString(archivo,"{\"private_key\":\"secreto_de_prueba\"}");
            var error=assertThrows(IllegalArgumentException.class,()->EmisorFcmHttp.desdeArchivo(archivo,json));
            assertFalse(error.toString().contains(archivo.toString()));assertFalse(error.toString().contains("secreto_de_prueba"));assertNull(error.getCause());
        } finally {java.nio.file.Files.delete(archivo);}
    }

    @Test void pruebaTecnicaUsaMismoCanalConIdentidadPropiaYTtlCorto() throws Exception {
        var servidor=HttpServer.create(new InetSocketAddress("127.0.0.1",0),0);
        var recibidos=new java.util.concurrent.LinkedBlockingQueue<String>();
        servidor.createContext("/send",q->{
            assertEquals("Bearer credencial",q.getRequestHeaders().getFirst("Authorization"));
            recibidos.add(new String(q.getRequestBody().readAllBytes(),java.nio.charset.StandardCharsets.UTF_8));
            q.sendResponseHeaders(200,0);q.getResponseBody().close();
        });servidor.start();
        try {
            var local=new EmisorFcmHttp(URI.create("http://127.0.0.1:"+servidor.getAddress().getPort()+"/send"),()->"credencial",json,HttpClient.newHttpClient());
            var token=new TokenFcm("token_fcm_para_prueba_123456789");String previo=null;
            for (int i=0;i<2;i++) {
                assertEquals(EmisorFcm.Resultado.ACEPTADA,local.probar(new CodigoSuministro("13100390"),token,ahora).resultado());
                var mensaje=json.readTree(recibidos.take()).get("message");var datos=mensaje.get("data");
                assertEquals("PRUEBA",datos.get("tipo").asText());assertEquals("13100390",datos.get("suministro").asText());
                var id=datos.get("id").asText();assertTrue(id.startsWith("PRUEBA:"));UUID.fromString(id.substring(7));
                assertNotEquals(previo,id);previo=id;
                assertEquals("60s",mensaje.get("android").get("ttl").asText());assertFalse(mensaje.has("notification"));
                assertEquals(token.valor(),mensaje.get("token").asText());assertFalse(datos.has("dni"));assertFalse(datos.has("token"));
            }
        } finally {servidor.stop(0);}
    }
}
