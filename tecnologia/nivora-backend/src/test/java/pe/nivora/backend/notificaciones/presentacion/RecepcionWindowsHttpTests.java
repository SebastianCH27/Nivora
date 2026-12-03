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
class RecepcionWindowsHttpTests {
    @LocalServerPort int puerto;
    @MockitoBean SesionesConsulta sesiones;
    @MockitoBean RepositorioWns repo;
    @MockitoBean EmisorWns emisor;
    final HttpClient cliente=HttpClient.newHttpClient();
    final UUID id=UUID.randomUUID();final CodigoSuministro suministro=new CodigoSuministro("13100390");
    final TokenConsulta canal=new TokenConsulta("nc_"+"A".repeat(43));String ruta;
    @BeforeEach void preparar() {
        ruta="/api/v1/acceso/consulta/notificaciones/dispositivos/"+id+"/recepcion-windows";
        when(sesiones.autenticar(canal)).thenReturn(Optional.of(new SesionConsulta("sesion",suministro,"Prueba",Instant.now(),Instant.now().plusSeconds(600))));
        when(repo.registrar(eq(suministro),eq(id),any(),any())).thenReturn(RepositorioWns.Registro.GUARDADA);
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
        var respuesta=pedir("PUT","Bearer "+canal.valor(),"{\"canal\":\"https://equipo.notify.windows.com/?token=token_wns_de_prueba_123456789\"}");
        assertEquals(204,respuesta.statusCode(),respuesta.body());assertEquals("",respuesta.body());
        assertTrue(respuesta.headers().firstValue("Cache-Control").orElse("").contains("no-store"));
        verify(repo).registrar(eq(suministro),eq(id),eq(new CanalWns("https://equipo.notify.windows.com/?token=token_wns_de_prueba_123456789")),any());
    }
    @Test void consultaSoloRegistroSinCredenciales() throws Exception {
        when(repo.consultar(suministro,id)).thenReturn(Optional.of(new RepositorioWns.Recepcion(Instant.parse("2026-12-02T12:00:00Z"),false)));
        var respuesta=pedir("GET","Bearer "+canal.valor(),null);assertEquals(200,respuesta.statusCode());
        assertTrue(respuesta.body().contains("\"registrada\":true"));assertFalse(respuesta.body().contains(canal.valor()));assertFalse(respuesta.body().contains("token_wns"));
    }
    @Test void retiraSinModificarOtraInstalacion() throws Exception {
        assertEquals(204,pedir("DELETE","Bearer "+canal.valor(),null).statusCode());verify(repo).eliminar(suministro,id);
    }
    @Test void rechazaExtrasDuplicadosYNumeros() throws Exception {
        for(var cuerpo:List.of("{\"canal\":123}","{\"canal\":\"https://equipo.notify.windows.com/?token=token_wns_de_prueba_123456789\",\"dni\":\"00000000\"}","{\"canal\":\"a\",\"canal\":\"b\"}","{} {}"))
            assertEquals(400,pedir("PUT","Bearer "+canal.valor(),cuerpo).statusCode());
    }
    @Test void preferenciaInactivaYTokenAjenoDevuelvenConflicto() throws Exception {
        for(var resultado:List.of(RepositorioWns.Registro.PREFERENCIA_INACTIVA,RepositorioWns.Registro.CANAL_AJENO)) {
            when(repo.registrar(eq(suministro),eq(id),any(),any())).thenReturn(resultado);
            assertEquals(409,pedir("PUT","Bearer "+canal.valor(),"{\"canal\":\"https://equipo.notify.windows.com/?token=token_wns_de_prueba_123456789\"}").statusCode());
        }
    }
    @Test void indisponibilidadNoPublicaDetallesSql() throws Exception {
        when(repo.consultar(suministro,id)).thenThrow(new RepositorioWns.NoDisponible(new RuntimeException("secreto_sql")));
        var respuesta=pedir("GET","Bearer "+canal.valor(),null);assertEquals(503,respuesta.statusCode());assertFalse(respuesta.body().contains("secreto_sql"));
    }
    @Test void sinEmisorElAltaExplicaIndisponibilidadYLaBajaFunciona() throws Exception {
        var fabrica=new org.springframework.beans.factory.support.StaticListableBeanFactory();
        var controlador=new RecepcionWindowsController(repo,fabrica.getBeanProvider(EmisorWns.class),
            new pe.nivora.backend.acceso.presentacion.LectorSolicitudAdministrativa(new tools.jackson.databind.json.JsonMapper()),Clock.systemUTC());
        var principal=new pe.nivora.backend.acceso.infraestructura.seguridad.PrincipalConsulta(canal,
            new SesionConsulta("sesion",suministro,"Prueba",Instant.now(),Instant.now().plusSeconds(600)));
        var solicitud=new org.springframework.mock.web.MockHttpServletRequest();
        assertEquals(503,controlador.registrar(principal,id.toString(),solicitud).getStatusCode().value());
        assertEquals(204,controlador.retirar(principal,id.toString()).getStatusCode().value());
        verify(repo).eliminar(suministro,id);
    }


    @Test void pruebaExigeSesionYUsaSoloElReceptorDeLaSesion() throws Exception {
        ruta+="/prueba";assertEquals(401,pedir("POST",null,"{}").statusCode());
        var receptor=new CanalWns("https://equipo.notify.windows.com/?token=token_wns_de_prueba_123456789");
        when(repo.reservarPrueba(eq(suministro),eq(id),any())).thenReturn(Optional.of(new RepositorioWns.Prueba(receptor,null)));
        when(emisor.probar(eq(suministro),eq(receptor),any())).thenReturn(new EmisorWns.Respuesta(EmisorWns.Resultado.ACEPTADA,null));
        var respuesta=pedir("POST","Bearer "+canal.valor(),"{}");
        assertEquals(204,respuesta.statusCode(),respuesta.body());assertEquals("",respuesta.body());
        assertTrue(respuesta.headers().firstValue("Cache-Control").orElse("").contains("no-store"));
        verify(emisor).probar(eq(suministro),eq(receptor),any());verify(repo,never()).encolar(any());
    }
    @Test void pruebaRechazaCuerpoConDestinoAlteradoAntesDeReservar() throws Exception {
        ruta+="/prueba";
        for (var cuerpo:List.of("{\"canal\":\"https://equipo.notify.windows.com/?token=token_wns_de_prueba_123456789\"}","{\"suministro\":\"777\"}","{} {}","[]"))
            assertEquals(400,pedir("POST","Bearer "+canal.valor(),cuerpo).statusCode());
        verify(repo,never()).reservarPrueba(any(),any(),any());verifyNoInteractions(emisor);
    }
    @Test void pruebaSinReceptorOConLimiteNoEnvia() throws Exception {
        ruta+="/prueba";when(repo.reservarPrueba(eq(suministro),eq(id),any())).thenReturn(Optional.empty());
        assertEquals(409,pedir("POST","Bearer "+canal.valor(),"{}").statusCode());
        when(repo.reservarPrueba(eq(suministro),eq(id),any())).thenReturn(Optional.of(new RepositorioWns.Prueba(null,Instant.now().plusSeconds(60))));
        var respuesta=pedir("POST","Bearer "+canal.valor(),"{}");assertEquals(429,respuesta.statusCode());
        assertTrue(Long.parseLong(respuesta.headers().firstValue("Retry-After").orElseThrow())>0);verifyNoInteractions(emisor);
    }
    @Test void pruebaNoPresentaRechazoOIndisponibilidadComoAceptacion() throws Exception {
        ruta+="/prueba";var receptor=new CanalWns("https://equipo.notify.windows.com/?token=token_wns_de_prueba_123456789");
        when(repo.reservarPrueba(eq(suministro),eq(id),any())).thenReturn(Optional.of(new RepositorioWns.Prueba(receptor,null)));
        var estados=Map.of(EmisorWns.Resultado.EXPIRADA,410,EmisorWns.Resultado.RECHAZADA,502,EmisorWns.Resultado.TEMPORAL,503);
        for (var estado:estados.entrySet()) {
            when(emisor.probar(eq(suministro),eq(receptor),any())).thenReturn(new EmisorWns.Respuesta(estado.getKey(),null));
            var respuesta=pedir("POST","Bearer "+canal.valor(),"{}");assertEquals(estado.getValue(),respuesta.statusCode(),respuesta.body());
            assertFalse(respuesta.body().contains(receptor.valor()));
        }
    }
}
