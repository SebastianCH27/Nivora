package pe.nivora.backend.notificaciones.infraestructura;
import java.sql.Connection;
import java.time.*;
import java.util.*;
import org.junit.jupiter.api.*;
import org.springframework.core.io.FileSystemResource;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.*;
import org.springframework.jdbc.datasource.init.ResourceDatabasePopulator;
import pe.nivora.backend.acceso.dominio.CodigoSuministro;
import pe.nivora.backend.notificaciones.aplicacion.DespacharWns;
import pe.nivora.backend.notificaciones.dominio.*;
import pe.nivora.backend.notificaciones.dominio.RepositorioConfiguracionNotificaciones.*;
import static org.junit.jupiter.api.Assertions.*;
import static pe.nivora.backend.compartido.infraestructura.sincronizacion.ProgramacionSincronizacionJdbc.utc;

class RecepcionWnsJdbcTests {
    static final Instant AHORA=Instant.parse("2026-12-02T12:00:00Z");
    final CodigoSuministro suministro=new CodigoSuministro("13100390");
    final UUID id=UUID.randomUUID();
    final CanalWns canal=new CanalWns("https://equipo.notify.windows.com/?token=canal_de_prueba_123456789");
    JdbcTemplate jdbc; Connection esquema; RepositorioWnsJdbc repo; RepositorioConfiguracionNotificacionesJdbc prefs;
    @BeforeEach void preparar() throws Exception {
        var ds=new DriverManagerDataSource("jdbc:h2:mem:wns_"+UUID.randomUUID()+";MODE=MySQL;DATABASE_TO_LOWER=TRUE;DB_CLOSE_DELAY=-1;INIT=CREATE SCHEMA IF NOT EXISTS nivora\\;SET SCHEMA nivora","sa","");
        esquema=ds.getConnection();var sql=new ResourceDatabasePopulator();
        for(var archivo:List.of("02-suministros.sql","07-administradores.sql","12-recibos.sql","14-alertas-consumo.sql","15-avisos-recibo.sql","17-configuracion-notificaciones.sql","25-recepcion-wns.sql"))sql.addScript(new FileSystemResource("base-datos/"+archivo));
        sql.populate(esquema);jdbc=new JdbcTemplate(ds);var tx=new DataSourceTransactionManager(ds);
        repo=new RepositorioWnsJdbc(jdbc,tx);prefs=new RepositorioConfiguracionNotificacionesJdbc(jdbc,tx);
        jdbc.update("INSERT INTO suministros VALUES (?, 'Prueba', ?)",suministro.valor(),utc(AHORA));preferencia(id,true,AHORA);
    }
    @AfterEach void cerrar() throws Exception {esquema.close();}
    void preferencia(UUID dispositivo,boolean valor,Instant fecha) {prefs.guardarPreferencia(suministro,new Preferencia(dispositivo,Permiso.CONCEDIDO,valor,fecha));}
    void alta() {assertEquals(RepositorioWns.Registro.GUARDADA,repo.registrar(suministro,id,canal,AHORA));}
    void alerta(String periodo,Instant fecha) {jdbc.update("INSERT INTO alertas_consumo VALUES (?,CAST(? AS DATE),2200,2000,?,?)",suministro.valor(),periodo,utc(fecha),utc(fecha));}
    String estado() {return jdbc.queryForObject("SELECT estado FROM entregas_wns",String.class);}
    @Test void altaIdempotenteYConsultaSinToken() {
        alta();alta();assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM receptores_wns",Integer.class));
        assertEquals(AHORA,repo.consultar(suministro,id).orElseThrow().registradaEn());
        assertFalse(repo.consultar(suministro,id).orElseThrow().toString().contains(canal.valor()));
    }
    @Test void rechazaPreferenciaInactiva() {
        preferencia(id,false,AHORA);assertEquals(RepositorioWns.Registro.PREFERENCIA_INACTIVA,repo.registrar(suministro,id,canal,AHORA));
        assertTrue(repo.consultar(suministro,id).isEmpty());
    }
    @Test void tokenNoPuedeReasignarseAOtroUuidYNoDestruyeElAnterior() {
        alta();var otro=UUID.randomUUID();preferencia(otro,true,AHORA);
        var propio=new CanalWns("https://equipo.notify.windows.com/?token=otro_token_de_prueba_123456789");repo.registrar(suministro,otro,propio,AHORA);
        assertEquals(RepositorioWns.Registro.CANAL_AJENO,repo.registrar(suministro,otro,canal,AHORA));
        assertEquals(propio.valor(),jdbc.queryForObject("SELECT canal FROM dispositivos_wns WHERE id_dispositivo=?",String.class,otro.toString()));
        assertTrue(repo.consultar(suministro,id).isPresent());
    }
    @Test void mismoUuidPuedeAtenderVariosSuministrosYBajaSoloAfectaUno() {
        alta();var otro=new CodigoSuministro("777");jdbc.update("INSERT INTO suministros VALUES (?, 'Prueba', ?)",otro.valor(),utc(AHORA));
        prefs.guardarPreferencia(otro,new Preferencia(id,Permiso.CONCEDIDO,true,AHORA));
        assertEquals(RepositorioWns.Registro.GUARDADA,repo.registrar(otro,id,canal,AHORA));
        repo.eliminar(suministro,id);assertTrue(repo.consultar(suministro,id).isEmpty());assertTrue(repo.consultar(otro,id).isPresent());
    }
    @Test void soloEncolaNuevosYSinDuplicar() {
        alta();alerta("2026-10-01",AHORA.minusSeconds(1));alerta("2026-11-01",AHORA);repo.encolar(AHORA);repo.encolar(AHORA);
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM entregas_wns",Integer.class));
        var r=repo.reservar(AHORA).orElseThrow();assertEquals(canal,r.canalWns());assertTrue(repo.vigente(r,AHORA));
        preferencia(id,false,AHORA.plusSeconds(1));assertFalse(repo.vigente(r,AHORA.plusSeconds(1)));
    }
    @Test void reactivacionNoReenviaAvisosAnteriores() {
        alta();alerta("2026-11-01",AHORA);repo.encolar(AHORA);
        preferencia(id,false,AHORA.plusSeconds(1));preferencia(id,true,AHORA.plusSeconds(2));
        assertTrue(repo.reservar(AHORA.plusSeconds(3)).isEmpty());
    }
    @Test void bajaEliminaLaColaYConservaOtraInstalacion() {
        alta();alerta("2026-11-01",AHORA);repo.encolar(AHORA);repo.eliminar(suministro,UUID.randomUUID());
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM entregas_wns",Integer.class));repo.eliminar(suministro,id);
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM entregas_wns",Integer.class));
    }
    @Test void reservaVencidaNoFinalizaOtraReserva() {
        alta();alerta("2026-11-01",AHORA);repo.encolar(AHORA);var primera=repo.reservar(AHORA).orElseThrow();
        var nueva=repo.reservar(AHORA.plusSeconds(60)).orElseThrow();repo.finalizar(primera,RepositorioWns.Estado.ACEPTADA,AHORA,AHORA.plusSeconds(60));
        assertEquals("PENDIENTE",estado());assertTrue(repo.vigente(nueva,AHORA.plusSeconds(60)));
    }
    @Test void respuestaDelTokenViejoNoInvalidaElNuevo() {
        alta();alerta("2026-11-01",AHORA);repo.encolar(AHORA);var vieja=repo.reservar(AHORA).orElseThrow();
        var nuevo=new CanalWns("https://equipo.notify.windows.com/?token=token_nuevo_de_prueba_123456789");repo.registrar(suministro,id,nuevo,AHORA.plusSeconds(1));
        assertFalse(repo.vigente(vieja,AHORA.plusSeconds(1)));repo.finalizar(vieja,RepositorioWns.Estado.EXPIRADA,AHORA,AHORA.plusSeconds(1));
        assertFalse(repo.consultar(suministro,id).orElseThrow().expirada());assertEquals("PENDIENTE",estado());
        assertEquals(nuevo,repo.reservar(AHORA.plusSeconds(1)).orElseThrow().canalWns());
    }
    @Test void tokenNoRegistradoExpiraReceptorYCola() {
        alta();alerta("2026-11-01",AHORA);repo.encolar(AHORA);var r=repo.reservar(AHORA).orElseThrow();repo.finalizar(r,RepositorioWns.Estado.EXPIRADA,AHORA,AHORA);
        assertTrue(repo.consultar(suministro,id).orElseThrow().expirada());assertEquals("EXPIRADA",estado());
    }
    @Test void seisFallosTemporalesAgotanIntentos() throws Exception {
        alta();alerta("2026-11-01",AHORA);var ahora=AHORA;
        EmisorWns emisor=(r,t)->new EmisorWns.Respuesta(EmisorWns.Resultado.TEMPORAL,null);
        for(int i=0;i<6;i++) {new DespacharWns(repo,emisor,Clock.fixed(ahora,ZoneOffset.UTC)).ejecutar();ahora=ahora.plusSeconds(30L<<i);}
        assertEquals("FALLIDA",estado());assertEquals(6,jdbc.queryForObject("SELECT intentos FROM entregas_wns",Integer.class));
    }
    @Test void registroExpiradoSePuedeRenovarSinRecuperarColaVieja() {
        alta();alerta("2026-11-01",AHORA);repo.encolar(AHORA);var r=repo.reservar(AHORA).orElseThrow();repo.finalizar(r,RepositorioWns.Estado.EXPIRADA,AHORA,AHORA);
        assertEquals(RepositorioWns.Registro.GUARDADA,repo.registrar(suministro,id,new CanalWns("https://equipo.notify.windows.com/?token=nuevo_token_para_renovar_12345"),AHORA.plusSeconds(10)));
        assertFalse(repo.consultar(suministro,id).orElseThrow().expirada());repo.encolar(AHORA.plusSeconds(10));assertTrue(repo.reservar(AHORA.plusSeconds(10)).isEmpty());
    }

    @Test void pruebaTecnicaSeLimitaYNoGeneraAvisosDeNegocio() {
        alta();var primera=repo.reservarPrueba(suministro,id,AHORA).orElseThrow();
        assertEquals(canal,primera.canal());assertNull(primera.reintentarDesde());
        assertFalse(primera.toString().contains(canal.valor()));
        var segunda=repo.reservarPrueba(suministro,id,AHORA.plusSeconds(59)).orElseThrow();
        assertNull(segunda.canal());assertEquals(AHORA.plusSeconds(60),segunda.reintentarDesde());
        assertEquals(canal,repo.reservarPrueba(suministro,id,AHORA.plusSeconds(60)).orElseThrow().canal());
        for (var tabla:List.of("alertas_consumo","avisos_recibo","entregas_wns"))
            assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM "+tabla,Integer.class));
        repo.eliminar(suministro,id);
        assertEquals(0,jdbc.queryForObject("SELECT COUNT(*) FROM pruebas_recepcion_wns",Integer.class));
    }
    @Test void pruebaRequiereReceptorVigenteYPreferenciaDelSuministro() {
        assertTrue(repo.reservarPrueba(suministro,id,AHORA).isEmpty());alta();
        assertTrue(repo.reservarPrueba(new CodigoSuministro("777"),id,AHORA).isEmpty());
        assertTrue(repo.reservarPrueba(suministro,UUID.randomUUID(),AHORA).isEmpty());
        preferencia(id,false,AHORA);assertTrue(repo.reservarPrueba(suministro,id,AHORA).isEmpty());
        prefs.guardarPreferencia(suministro,new Preferencia(id,Permiso.DENEGADO,false,AHORA));
        assertTrue(repo.reservarPrueba(suministro,id,AHORA).isEmpty());
        preferencia(id,true,AHORA);jdbc.update("UPDATE receptores_wns SET expirada_en_utc=?",utc(AHORA));
        assertTrue(repo.reservarPrueba(suministro,id,AHORA).isEmpty());
    }
    @Test void dosSolicitudesSimultaneasSoloReservanUnEnvio() throws Exception {
        alta();
        try(var hilos=java.util.concurrent.Executors.newFixedThreadPool(2)) {
            var inicio=new java.util.concurrent.CountDownLatch(1);
            java.util.concurrent.Callable<Boolean> enviar=()->{inicio.await();return repo.reservarPrueba(suministro,id,AHORA).orElseThrow().canal()!=null;};
            var a=hilos.submit(enviar);var c=hilos.submit(enviar);inicio.countDown();
            assertNotEquals(a.get(10,java.util.concurrent.TimeUnit.SECONDS),c.get(10,java.util.concurrent.TimeUnit.SECONDS));
        }
        assertEquals(1,jdbc.queryForObject("SELECT COUNT(*) FROM pruebas_recepcion_wns",Integer.class));
    }
}
