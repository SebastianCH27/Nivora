package pe.nivora.backend.notificaciones.infraestructura;

import java.io.*;
import java.net.*;
import java.net.http.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.time.*;
import java.time.format.DateTimeFormatter;
import java.util.*;
import java.util.function.Function;
import tools.jackson.databind.json.JsonMapper;
import pe.nivora.backend.acceso.dominio.CodigoSuministro;
import pe.nivora.backend.notificaciones.dominio.*;

public final class EmisorWnsHttp implements EmisorWns {
    private final URI autoridad;
    private final String cliente;
    private final String secreto;
    private final JsonMapper json;
    private final HttpClient http;
    private final Function<CanalWns, URI> destino;
    private String token;
    private Instant vence = Instant.MIN;

    public static EmisorWnsHttp desdeArchivo(String cliente, String inquilino, Path archivo, JsonMapper json) {
        try {
            if (Files.size(archivo) > 4096) throw new IOException();
            String secreto = Files.readString(archivo, StandardCharsets.UTF_8).replaceFirst("^\\uFEFF", "").strip();
            if (secreto.isEmpty() || secreto.length() > 2048 || secreto.chars().anyMatch(Character::isWhitespace)) throw new IOException();
            String id = UUID.fromString(cliente).toString();
            String tenant = UUID.fromString(inquilino).toString();
            return new EmisorWnsHttp(URI.create("https://login.microsoftonline.com/"+tenant+"/oauth2/v2.0/token"), id, secreto,
                json, HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(4)).followRedirects(HttpClient.Redirect.NEVER).build(),
                canal -> URI.create(canal.valor()));
        } catch (IOException | RuntimeException error) {
            throw new IllegalArgumentException("Comprueba los identificadores WNS y el archivo de secreto fuera del repositorio.");
        }
    }
    // Constructor de transporte para pruebas en servidor HTTP local, no configurable desde la API.
    EmisorWnsHttp(URI autoridad, String cliente, String secreto, JsonMapper json, HttpClient http, Function<CanalWns, URI> destino) {
        this.autoridad=autoridad; this.cliente=cliente; this.secreto=secreto; this.json=json; this.http=http; this.destino=destino;
    }
    @Override public Respuesta enviar(RepositorioWns.Reserva r, Instant ahora) throws InterruptedException {
        return enviarDatos(r.canalWns(), Map.of("v","1","id",r.aviso().tipo().name()+":"+r.aviso().periodo(),
            "suministro",r.suministro().valor(),"tipo",r.aviso().tipo().name(),"periodo",r.aviso().periodo().toString(),
            "registradaEn",r.registradaEn().toString()), 600, ahora);
    }
    @Override public Respuesta probar(CodigoSuministro suministro, CanalWns canal, Instant ahora) throws InterruptedException {
        return enviarDatos(canal, Map.of("v","1","id","PRUEBA:"+UUID.randomUUID(),"suministro",suministro.valor(),
            "tipo","PRUEBA","periodo",YearMonth.from(ahora.atZone(ZoneOffset.UTC)).toString(),"registradaEn",ahora.toString()),60,ahora);
    }
    private Respuesta enviarDatos(CanalWns canal, Map<String,String> datos, int ttl, Instant ahora) throws InterruptedException {
        try {
            var peticion=HttpRequest.newBuilder(destino.apply(canal)).timeout(Duration.ofSeconds(12))
                .header("Authorization","Bearer "+autorizar(ahora)).header("X-WNS-Type","wns/raw")
                .header("X-WNS-TTL",Integer.toString(ttl)).header("Content-Type","application/octet-stream")
                .POST(HttpRequest.BodyPublishers.ofString(json.writeValueAsString(datos),StandardCharsets.UTF_8)).build();
            var respuesta=http.send(peticion,HttpResponse.BodyHandlers.ofInputStream());
            try(var cuerpo=respuesta.body()) { cuerpo.readNBytes(65536); }
            if (respuesta.statusCode()==401) synchronized(this) {token=null;vence=Instant.MIN;}
            return interpretar(respuesta.statusCode(),respuesta.headers().firstValue("Retry-After").orElse(""),ahora);
        } catch(IOException error) {return new Respuesta(Resultado.TEMPORAL,null);}
    }
    private synchronized String autorizar(Instant ahora) throws IOException, InterruptedException {
        if(token!=null && ahora.isBefore(vence)) return token;
        var campos=Map.of("client_id",cliente,"client_secret",secreto,"grant_type","client_credentials","scope","https://wns.windows.com/.default");
        var formulario=String.join("&",campos.entrySet().stream().map(e->URLEncoder.encode(e.getKey(),StandardCharsets.UTF_8)+"="+URLEncoder.encode(e.getValue(),StandardCharsets.UTF_8)).toList());
        var q=HttpRequest.newBuilder(autoridad).timeout(Duration.ofSeconds(12)).header("Content-Type","application/x-www-form-urlencoded")
            .POST(HttpRequest.BodyPublishers.ofString(formulario,StandardCharsets.UTF_8)).build();
        var r=http.send(q,HttpResponse.BodyHandlers.ofInputStream());
        try(var cuerpo=r.body()) {
            byte[] bytes=cuerpo.readNBytes(65537);
            if(r.statusCode()!=200 || bytes.length>65536) throw new IOException("No se obtuvo autorizacion WNS.");
            var d=json.readTree(bytes);
            String valor=d.path("access_token").asText();long segundos=d.path("expires_in").asLong();
            if(!"Bearer".equalsIgnoreCase(d.path("token_type").asText()) || valor.isBlank() || valor.length()>16384 ||
                valor.chars().anyMatch(c -> c <= 32 || c >= 127) || segundos<=0) throw new IOException();
            token=valor;vence=ahora.plusSeconds(Math.max(1,Math.min(86400,segundos)-60));return token;
        } catch(RuntimeException error) {throw new IOException("No se obtuvo autorizacion WNS.");}
    }
    Respuesta interpretar(int estado,String retry,Instant ahora) {
        if(estado==200) return new Respuesta(Resultado.ACEPTADA,null);
        if(estado==404 || estado==410) return new Respuesta(Resultado.EXPIRADA,null);
        if(estado==401 || estado==429 || estado>=500) {
            Instant desde=null;
            try {desde=ahora.plusSeconds(Math.max(0,Math.min(86400,Long.parseLong(retry))));}
            catch(NumberFormatException error) {
                try {desde=ZonedDateTime.parse(retry,DateTimeFormatter.RFC_1123_DATE_TIME).toInstant();}
                catch(java.time.format.DateTimeParseException ignorado) {}
            }
            if(desde!=null) desde=desde.isBefore(ahora)?ahora:desde.isAfter(ahora.plusSeconds(86400))?ahora.plusSeconds(86400):desde;
            return new Respuesta(Resultado.TEMPORAL,desde);
        }
        return new Respuesta(Resultado.RECHAZADA,null);
    }
    @Override public String toString() { return "EmisorWnsHttp[credenciales ocultas]"; }
}
