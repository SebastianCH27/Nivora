package pe.nivora.backend.notificaciones.presentacion;
import java.net.*;
import java.net.http.*;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.*;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import pe.nivora.backend.acceso.aplicacion.SesionesConsulta;
import pe.nivora.backend.acceso.dominio.CodigoSuministro;
import pe.nivora.backend.acceso.dominio.consulta.*;
import pe.nivora.backend.notificaciones.dominio.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

@SpringBootTest(webEnvironment=SpringBootTest.WebEnvironment.RANDOM_PORT)
@ActiveProfiles("test")
class RecepcionAndroidHttpTests {
    @LocalServerPort int puerto;
    @MockitoBean SesionesConsulta sesiones;
    @MockitoBean RepositorioFcm repo;
    @MockitoBean EmisorFcm emisor;
    final HttpClient cliente=HttpClient.newHttpClient();
    final UUID id=UUID.randomUUID();final CodigoSuministro suministro=new CodigoSuministro("13100390");
    final TokenConsulta token=new TokenConsulta("nc_"+"A".repeat(43));String ruta;
    @BeforeEach void preparar() {
        ruta="/api/v1/acceso/consulta/notificaciones/dispositivos/"+id+"/recepcion-android";
        when(sesiones.autenticar(token)).thenReturn(Optional.of(new SesionConsulta("sesion",suministro,"Prueba",Instant.now(),Instant.now().plusSeconds(600))));
        when(repo.registrar(eq(suministro),eq(id),any(),any())).thenReturn(RepositorioFcm.Registro.GUARDADA);
        when(repo.consultar(suministro,id)).thenReturn(Optional.empty());
    }
    HttpResponse<String> pedir(String metodo,String auth,String cuerpo) throws Exception {
        var q=HttpRequest.newBuilder(URI.create("http://127.0.0.1:"+puerto+ruta));
        if(auth!=null)q.header("Authorization",auth);
        if(cuerpo!=null)q.header("Content-Type","application/json");
        return cliente.send(q.method(metodo,cuerpo==null?HttpRequest.BodyPublishers.noBody():HttpRequest.BodyPublishers.ofString(cuerpo)).build(),HttpResponse.BodyHandlers.ofString());
    }
    @Test void exigeSesionDeConsulta() throws Exception {
        for(var metodo:List.of("GET","PUT","DELETE"))assertEquals(401,pedir(metodo,null,metodo.equals("PUT")?"{}":null).statusCode());
        assertEquals(401,pedir("GET","Bearer "+"A".repeat(43),null).statusCode());
    }
    @Test void registraConAlcanceDeSesionSinPublicarToken() throws Exception {
        var respuesta=pedir("PUT","Bearer "+token.valor(),"{\"token\":\"token_fcm_de_prueba_123456789\"}");
        assertEquals(204,respuesta.statusCode(),respuesta.body());assertEquals("",respuesta.body());
        assertTrue(respuesta.headers().firstValue("Cache-Control").orElse("").contains("no-store"));
        verify(repo).registrar(eq(suministro),eq(id),eq(new TokenFcm("token_fcm_de_prueba_123456789")),any());
    }
    @Test void consultaSoloRegistroSinCredenciales() throws Exception {
        when(repo.consultar(suministro,id)).thenReturn(Optional.of(new RepositorioFcm.Recepcion(Instant.parse("2026-12-02T12:00:00Z"),false)));
        var respuesta=pedir("GET","Bearer "+token.valor(),null);assertEquals(200,respuesta.statusCode());
        assertTrue(respuesta.body().contains("\"registrada\":true"));assertFalse(respuesta.body().contains(token.valor()));assertFalse(respuesta.body().contains("token_fcm"));
    }
    @Test void retiraSinModificarOtraInstalacion() throws Exception {
        assertEquals(204,pedir("DELETE","Bearer "+token.valor(),null).statusCode());verify(repo).eliminar(suministro,id);
    }
    @Test void rechazaExtrasDuplicadosYNumeros() throws Exception {
        for(var cuerpo:List.of("{\"token\":123}","{\"token\":\"token_fcm_de_prueba_123456789\",\"dni\":\"00000000\"}","{\"token\":\"a\",\"token\":\"b\"}","{} {}"))
            assertEquals(400,pedir("PUT","Bearer "+token.valor(),cuerpo).statusCode());
    }
    @Test void preferenciaInactivaYTokenAjenoDevuelvenConflicto() throws Exception {
        for(var resultado:List.of(RepositorioFcm.Registro.PREFERENCIA_INACTIVA,RepositorioFcm.Registro.TOKEN_AJENO)) {
            when(repo.registrar(eq(suministro),eq(id),any(),any())).thenReturn(resultado);
            assertEquals(409,pedir("PUT","Bearer "+token.valor(),"{\"token\":\"token_fcm_de_prueba_123456789\"}").statusCode());
        }
    }
    @Test void indisponibilidadNoPublicaDetallesSql() throws Exception {
        when(repo.consultar(suministro,id)).thenThrow(new RepositorioFcm.NoDisponible(new RuntimeException("secreto_sql")));
        var respuesta=pedir("GET","Bearer "+token.valor(),null);assertEquals(503,respuesta.statusCode());assertFalse(respuesta.body().contains("secreto_sql"));
    }
    @Test void sinEmisorElAltaExplicaIndisponibilidadYLaBajaFunciona() throws Exception {
        var fabrica=new org.springframework.beans.factory.support.StaticListableBeanFactory();
        var controlador=new RecepcionAndroidController(repo,fabrica.getBeanProvider(EmisorFcm.class),
            new pe.nivora.backend.acceso.presentacion.LectorSolicitudAdministrativa(new tools.jackson.databind.json.JsonMapper()),Clock.systemUTC());
        var principal=new pe.nivora.backend.acceso.infraestructura.seguridad.PrincipalConsulta(token,
            new SesionConsulta("sesion",suministro,"Prueba",Instant.now(),Instant.now().plusSeconds(600)));
        var solicitud=new org.springframework.mock.web.MockHttpServletRequest();
        assertEquals(503,controlador.registrar(principal,id.toString(),solicitud).getStatusCode().value());
        assertEquals(204,controlador.retirar(principal,id.toString()).getStatusCode().value());
        verify(repo).eliminar(suministro,id);
    }


    @Test void pruebaExigeSesionYUsaSoloElReceptorDeLaSesion() throws Exception {
        ruta+="/prueba";assertEquals(401,pedir("POST",null,"{}").statusCode());
        var receptor=new TokenFcm("token_fcm_de_prueba_123456789");
        when(repo.reservarPrueba(eq(suministro),eq(id),any())).thenReturn(Optional.of(new RepositorioFcm.Prueba(receptor,null)));
        when(emisor.probar(eq(suministro),eq(receptor),any())).thenReturn(new EmisorFcm.Respuesta(EmisorFcm.Resultado.ACEPTADA,null));
        var respuesta=pedir("POST","Bearer "+token.valor(),"{}");
        assertEquals(204,respuesta.statusCode(),respuesta.body());assertEquals("",respuesta.body());
        assertTrue(respuesta.headers().firstValue("Cache-Control").orElse("").contains("no-store"));
        verify(emisor).probar(eq(suministro),eq(receptor),any());verify(repo,never()).encolar(any());
    }
    @Test void pruebaRechazaCuerpoConDestinoAlteradoAntesDeReservar() throws Exception {
        ruta+="/prueba";
        for (var cuerpo:List.of("{\"token\":\"token_fcm_de_prueba_123456789\"}","{\"suministro\":\"777\"}","{} {}","[]"))
            assertEquals(400,pedir("POST","Bearer "+token.valor(),cuerpo).statusCode());
        verify(repo,never()).reservarPrueba(any(),any(),any());verifyNoInteractions(emisor);
    }
    @Test void pruebaSinReceptorOConLimiteNoEnvia() throws Exception {
        ruta+="/prueba";when(repo.reservarPrueba(eq(suministro),eq(id),any())).thenReturn(Optional.empty());
        assertEquals(409,pedir("POST","Bearer "+token.valor(),"{}").statusCode());
        when(repo.reservarPrueba(eq(suministro),eq(id),any())).thenReturn(Optional.of(new RepositorioFcm.Prueba(null,Instant.now().plusSeconds(60))));
        var respuesta=pedir("POST","Bearer "+token.valor(),"{}");assertEquals(429,respuesta.statusCode());
        assertTrue(Long.parseLong(respuesta.headers().firstValue("Retry-After").orElseThrow())>0);verifyNoInteractions(emisor);
    }
    @Test void pruebaNoPresentaRechazoOIndisponibilidadComoAceptacion() throws Exception {
        ruta+="/prueba";var receptor=new TokenFcm("token_fcm_de_prueba_123456789");
        when(repo.reservarPrueba(eq(suministro),eq(id),any())).thenReturn(Optional.of(new RepositorioFcm.Prueba(receptor,null)));
        var estados=Map.of(EmisorFcm.Resultado.EXPIRADA,410,EmisorFcm.Resultado.RECHAZADA,502,EmisorFcm.Resultado.TEMPORAL,503);
        for (var estado:estados.entrySet()) {
            when(emisor.probar(eq(suministro),eq(receptor),any())).thenReturn(new EmisorFcm.Respuesta(estado.getKey(),null));
            var respuesta=pedir("POST","Bearer "+token.valor(),"{}");assertEquals(estado.getValue(),respuesta.statusCode(),respuesta.body());
            assertFalse(respuesta.body().contains(receptor.valor()));
        }
    }
}
