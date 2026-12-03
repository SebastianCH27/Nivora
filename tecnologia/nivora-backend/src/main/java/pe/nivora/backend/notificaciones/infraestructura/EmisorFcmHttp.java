package pe.nivora.backend.notificaciones.infraestructura;

import java.io.*;
import java.net.URI;
import java.net.http.*;
import java.nio.file.*;
import java.time.*;
import java.time.format.DateTimeFormatter;
import java.util.*;
import com.google.auth.oauth2.ServiceAccountCredentials;
import tools.jackson.databind.json.JsonMapper;
import pe.nivora.backend.acceso.dominio.TokenOpaco;
import pe.nivora.backend.notificaciones.dominio.*;

public final class EmisorFcmHttp implements EmisorFcm {
    @FunctionalInterface interface Autorizacion { String obtener() throws IOException; }
    private final URI destino;
    private final Autorizacion autorizacion;
    private final HttpClient http;
    private final JsonMapper json;

    public static EmisorFcmHttp desdeArchivo(Path archivo, JsonMapper json) {
        try {
            if (Files.size(archivo)>65536) throw new IOException();
            byte[] contenido=Files.readAllBytes(archivo);
            var datos=json.readTree(contenido);
            if (!"service_account".equals(datos.path("type").asText()) ||
                !"https://oauth2.googleapis.com/token".equals(datos.path("token_uri").asText())) throw new IOException();
            var credenciales=ServiceAccountCredentials.fromStream(new ByteArrayInputStream(contenido))
                .createScoped(List.of("https://www.googleapis.com/auth/firebase.messaging"));
            String proyecto=credenciales.getProjectId();
            if (proyecto==null || !proyecto.matches("[a-z][a-z0-9-]{4,28}[a-z0-9]")) throw new IOException();
            return new EmisorFcmHttp(URI.create("https://fcm.googleapis.com/v1/projects/"+proyecto+"/messages:send"), () -> {
                credenciales.refreshIfExpired();
                return credenciales.getAccessToken().getTokenValue();
            },json,HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(4)).followRedirects(HttpClient.Redirect.NEVER).build());
        } catch (IOException | RuntimeException error) {
            // No incluir ruta, contenido de credenciales ni excepciones del proveedor.
            throw new IllegalArgumentException("Comprueba el archivo de cuenta de servicio Firebase configurado fuera del repositorio.");
        }
    }
    EmisorFcmHttp(URI destino, Autorizacion autorizacion, JsonMapper json, HttpClient http) {
        this.destino=destino;this.autorizacion=autorizacion;this.json=json;this.http=http;
    }
    @Override public Respuesta enviar(RepositorioFcm.Reserva r, Instant ahora) throws InterruptedException {
        var datos=Map.of("v","1","id",r.aviso().tipo().name()+":"+r.aviso().periodo(),
            "suministro",r.suministro().valor(),"tipo",r.aviso().tipo().name(),
            "periodo",r.aviso().periodo().toString(),"registradaEn",r.registradaEn().toString());
        return enviarDatos(r.tokenFcm(), datos, "600s", ahora);
    }
    @Override public Respuesta probar(pe.nivora.backend.acceso.dominio.CodigoSuministro suministro, TokenFcm token, Instant ahora) throws InterruptedException {
        // Aviso técnico independiente; no crea notificaciones de negocio.
        var datos=Map.of("v","1","id","PRUEBA:"+UUID.randomUUID(),"suministro",suministro.valor(),
            "tipo","PRUEBA","periodo",YearMonth.from(ahora.atZone(ZoneOffset.UTC)).toString(),"registradaEn",ahora.toString());
        return enviarDatos(token, datos, "60s", ahora);
    }
    private Respuesta enviarDatos(TokenFcm token, Map<String,String> datos, String ttl, Instant ahora) throws InterruptedException {
        try {
            var android=Map.of("priority","HIGH","ttl",ttl,"collapse_key",TokenOpaco.huellaDe(datos.get("suministro")+"/"+datos.get("id")),
                "restricted_package_name","pe.nivora.nivora_frontend");
            var cuerpo=json.writeValueAsString(Map.of("message",Map.of("token",token.valor(),"data",datos,"android",android)));
            var peticion=HttpRequest.newBuilder(destino).timeout(Duration.ofSeconds(12))
                .header("Authorization","Bearer "+autorizacion.obtener()).header("Content-Type","application/json; charset=utf-8")
                .POST(HttpRequest.BodyPublishers.ofString(cuerpo)).build();
            var respuesta=http.send(peticion,HttpResponse.BodyHandlers.ofInputStream());
            try(var entrada=respuesta.body()) {
                var contenido=entrada.readNBytes(65537);
                if (contenido.length>65536) return new Respuesta(Resultado.TEMPORAL,null);
                return interpretar(respuesta.statusCode(),contenido,respuesta.headers().firstValue("Retry-After").orElse(""),ahora);
            }
        } catch (IOException error) { return new Respuesta(Resultado.TEMPORAL,null); }
    }
    Respuesta interpretar(int estado, byte[] contenido, String reintentar, Instant ahora) {
        if (estado>=200 && estado<300) return new Respuesta(Resultado.ACEPTADA,null);
        if (estado==404) {
            try {
                for(var detalle:json.readTree(contenido).path("error").path("details")) {
                    if ("type.googleapis.com/google.firebase.fcm.v1.FcmError".equals(detalle.path("@type").asText()) &&
                        "UNREGISTERED".equals(detalle.path("errorCode").asText())) return new Respuesta(Resultado.EXPIRADA,null);
                }
            } catch (RuntimeException ignorado) { /* Nunca confundir un error genérico con un token vencido. */ }
        }
        if (estado==429 || estado==401 || estado>=500) return new Respuesta(Resultado.TEMPORAL,reintentarDesde(reintentar,ahora));
        return new Respuesta(Resultado.RECHAZADA,null);
    }
    private static Instant reintentarDesde(String valor, Instant ahora) {
        try {
            long segundos=Long.parseLong(valor);
            return ahora.plusSeconds(Math.max(0,Math.min(86400,segundos)));
        } catch (NumberFormatException error) {
            try {
                var fecha=ZonedDateTime.parse(valor,DateTimeFormatter.RFC_1123_DATE_TIME).toInstant();
                if (fecha.isBefore(ahora)) return ahora;
                return fecha.isAfter(ahora.plusSeconds(86400))?ahora.plusSeconds(86400):fecha;
            } catch (java.time.format.DateTimeParseException invalido) { return null; }
        }
    }
}
