package pe.nivora.backend.acceso.infraestructura.identidad;

import java.io.IOException;
import java.math.BigDecimal;
import java.net.InetSocketAddress;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.security.KeyPairGenerator;
import java.security.interfaces.ECPublicKey;
import java.security.spec.ECGenParameterSpec;
import java.sql.Connection;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.YearMonth;
import java.time.ZoneId;
import java.time.ZoneOffset;
import java.util.List;
import java.util.ArrayList;
import java.util.Base64;
import java.util.HexFormat;
import java.util.Set;
import java.util.stream.Stream;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.AtomicReference;

import javax.sql.DataSource;
import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.TestInstance;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.junit.jupiter.params.provider.MethodSource;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Primary;
import org.springframework.core.io.FileSystemResource;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.init.ResourceDatabasePopulator;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.transaction.PlatformTransactionManager;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;
import pe.nivora.backend.acceso.aplicacion.InicializarAdministracion;
import pe.nivora.backend.acceso.dominio.CodigoSuministro;
import pe.nivora.backend.acceso.dominio.contratos.FuenteIdentidad;
import pe.nivora.backend.lecturas.aplicacion.PoliticaSincronizacion;
import pe.nivora.backend.lecturas.aplicacion.RecuperarLecturasConCorte;
import pe.nivora.backend.lecturas.aplicacion.SincronizarLecturas;
import pe.nivora.backend.lecturas.dominio.EstadoSincronizacion;
import pe.nivora.backend.lecturas.dominio.LecturaAcumulada;
import pe.nivora.backend.lecturas.dominio.LecturaIntervalo;
import pe.nivora.backend.lecturas.aplicacion.ImportarPaginaLecturas;
import pe.nivora.backend.lecturas.infraestructura.empresaagua.FuenteLecturasHttp;
import pe.nivora.backend.compartido.infraestructura.empresaagua.ClienteEmpresaAgua;
import pe.nivora.backend.lecturas.dominio.LoteLecturas;
import pe.nivora.backend.lecturas.dominio.ResultadoIncorporacion;
import pe.nivora.backend.lecturas.dominio.contratos.RepositorioLecturas;
import pe.nivora.backend.lecturas.dominio.contratos.RepositorioSincronizacion;
import pe.nivora.backend.notificaciones.aplicacion.ConfigurarNotificaciones;
import pe.nivora.backend.notificaciones.aplicacion.EvaluarAlertaConsumo;
import pe.nivora.backend.notificaciones.aplicacion.GenerarAvisosRecibo;
import pe.nivora.backend.notificaciones.aplicacion.DespacharWebPush;
import pe.nivora.backend.notificaciones.dominio.EmisorWebPush;
import pe.nivora.backend.notificaciones.dominio.Notificacion;
import pe.nivora.backend.notificaciones.dominio.RepositorioWebPush;
import pe.nivora.backend.notificaciones.infraestructura.RepositorioWebPushJdbc;
import pe.nivora.backend.notificaciones.dominio.RepositorioConfiguracionNotificaciones;
import pe.nivora.backend.recibos.aplicacion.IncorporarRecibos;
import pe.nivora.backend.recibos.aplicacion.SincronizarRecibos;
import pe.nivora.backend.recibos.dominio.ReciboEmitido;
import pe.nivora.backend.recibos.dominio.RecibosEmitidos;
import pe.nivora.backend.recibos.dominio.RepositorioRecibos;
import pe.nivora.backend.recibos.dominio.RepositorioSincronizacionRecibos;
import pe.nivora.backend.tarifas.aplicacion.IncorporarTarifas;
import pe.nivora.backend.tarifas.aplicacion.SincronizarTarifas;
import pe.nivora.backend.tarifas.dominio.HistorialTarifario;
import pe.nivora.backend.tarifas.dominio.RepositorioTarifas;
import pe.nivora.backend.tarifas.dominio.VersionTarifaria;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@ActiveProfiles("test")
@TestInstance(TestInstance.Lifecycle.PER_CLASS)
class AccesoConsultaIntegradoTests {

    private static final String CONSULTA = "/api/v1/acceso/consulta";
    private static final String CONSUMO = CONSULTA + "/consumo-actual";
    private static final String HISTORIAL = CONSULTA + "/historial";
    private static final String ESTADISTICAS = CONSULTA + "/estadisticas";
    private static final String COSTOS = CONSULTA + "/costos";
    private static final String COMPARACION = CONSULTA + "/comparacion";
    private static final String PROYECCION = CONSULTA + "/proyeccion";
    private static final String RECIBOS = CONSULTA + "/recibos";
    private static final String NOTIFICACIONES = CONSULTA + "/notificaciones";
    private static final String DISPOSITIVO = NOTIFICACIONES + "/dispositivos/d782d504-7031-4d2c-b319-94db17e13c58";
    private static final String ADMIN = "/api/v1/acceso/administradores";
    private static final String REGISTROS = "/api/v1/administracion/suministros";
    private static final String ACCESOS = REGISTROS + "/000101/accesos";
    private static final String GESTION_TARIFAS = "/api/v1/administracion/suministros/000101/tarifas";
    private static final String CONTROL_ALERTAS = "/api/v1/administracion/notificaciones/alertas-consumo";
    private static final String PERIODOS = "/api/v1/administracion/periodos-mensuales";
    private static final String SUPERVISION = "/api/v1/supervision/suministros/000101/lecturas";
    private static final String SUPERVISION_RECIBOS = "/api/v1/supervision/suministros/000101/recibos";
    private static final String INCIDENCIAS = "/api/v1/supervision/suministros/000101/incidencias";
    private static final String DNI = "00000001";
    private static final String TOKEN_PROVEEDOR = "token-ficticio-integracion";
    private static final String SOLICITUD = "{\"codigoSuministro\":\"000101\",\"dni\":\"00000001\"}";
    private static final String CLAVE_ADMIN = "Frase ficticia de administracion";
    private static final Instant AHORA = Instant.parse("2026-11-11T13:00:00Z");
    private static final AtomicReference<Instant> instantePrueba = new AtomicReference<>(AHORA);
    private static final List<String> SCRIPTS = List.of("02-suministros.sql", "03-lecturas.sql",
        "04-recuperacion-lecturas.sql", "05-contexto-recuperacion-lecturas.sql",
        "06-sincronizacion-lecturas.sql", "07-administradores.sql",
        "08-sesiones-administrativas.sql", "09-sesiones-consulta.sql", "10-tarifas.sql",
        "11-gestion-tarifas.sql", "12-recibos.sql", "13-sincronizacion-recibos.sql",
        "14-alertas-consumo.sql", "15-avisos-recibo.sql", "16-notificaciones-leidas.sql",
        "17-configuracion-notificaciones.sql", "18-entregas-web-push.sql", "19-incidencias-sincronizacion-recibos.sql",
        "20-periodos-mensuales.sql", "22-sincronizacion-tarifas.sql");

    private static final Respuesta AGUA_OK = new Respuesta(200, "application/json",
        "{\"codigoSuministro\":\"000101\",\"titular\":\"Titular ficticio\"}");
    private static final Respuesta IDENTIDAD_OK = new Respuesta(200, "application/json",
        "{\"dni\":\"00000001\",\"nombres\":\"Persona\",\"apellidoPaterno\":\"Ficticia\"}");
    private static final Respuesta CAIDA = new Respuesta(503, "application/json", "{}");
    private static final Respuesta PRIMERA_PAGINA_LECTURAS = new Respuesta(200, "application/json", """
        {"fuente":"empresa-agua","codigoSuministro":"000101","tipoMedicion":"ACUMULADA","unidad":"L",
         "lecturas":[{"idLectura":"1","idMedidor":"1","fechaMedicion":"2026-11-01T05:00:00Z","valorLitros":100}],
         "hayMas":true,"siguienteDespuesDe":"1"}
        """);
    private static final AtomicReference<Respuesta> paginaLecturasPendiente = new AtomicReference<>(CAIDA);
    private static final List<String> consultasPaginasLecturas = new CopyOnWriteArrayList<>();
    private static final AtomicReference<Respuesta> agua = new AtomicReference<>(AGUA_OK);
    private static final AtomicReference<Respuesta> tarifasProveedor = new AtomicReference<>(CAIDA);
    private static final AtomicReference<Respuesta> recibosProveedor = new AtomicReference<>(CAIDA);
    private static final AtomicReference<Respuesta> identidad = new AtomicReference<>(IDENTIDAD_OK);
    private static final AtomicInteger llamadasAgua = new AtomicInteger();
    private static final AtomicInteger llamadasTarifas = new AtomicInteger();
    private static final AtomicInteger llamadasRecibos = new AtomicInteger();
    private static final AtomicInteger llamadasIdentidad = new AtomicInteger();
    private static final AtomicReference<String> peticionAgua = new AtomicReference<>();
    private static final AtomicReference<PeticionIdentidad> peticionIdentidad = new AtomicReference<>();
    private static final HttpServer fuentes = iniciarFuentes();

    @Autowired private DataSource datos;
    @Autowired private JdbcTemplate jdbc;
    @Autowired private JsonMapper json;
    @Autowired private InicializarAdministracion inicializar;
    @Autowired private RepositorioLecturas repositorioLecturas;
    @Autowired private RepositorioSincronizacion programacionLecturas;
    @Autowired private RecuperarLecturasConCorte recuperarLecturas;
    @Autowired private EvaluarAlertaConsumo evaluarAlertaConsumo;
    @Autowired private GenerarAvisosRecibo generarAvisosRecibo;
    @Autowired private RepositorioConfiguracionNotificaciones configuracionNotificaciones;
    @Autowired private RepositorioTarifas tarifas;
    @Autowired private IncorporarTarifas incorporarTarifas;
    @Autowired private SincronizarTarifas sincronizarTarifas;
    @Autowired private RepositorioRecibos recibos;
    @Autowired private IncorporarRecibos incorporarRecibos;
    @Autowired private RepositorioSincronizacionRecibos programacionRecibos;
    @Autowired private RepositorioWebPush colaWebPush;
    @Autowired private PlatformTransactionManager transacciones;
    @Autowired private EmisorControlado emisorPrueba;
    @Value("${local.server.port}") private int puerto;

    private Connection esquema;
    private final HttpClient http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(4)).build();

    @DynamicPropertySource
    static void propiedades(DynamicPropertyRegistry registro) {
        registro.add("spring.datasource.url", () -> "jdbc:h2:mem:nivora_acceso_integrado;MODE=MySQL;"
            + "DATABASE_TO_LOWER=TRUE;DB_CLOSE_DELAY=-1;INIT=CREATE SCHEMA IF NOT EXISTS nivora\\;SET SCHEMA nivora");
        registro.add("nivora.empresa-agua.url-base", () -> origen().toString());
    }

    @TestConfiguration(proxyBeanMethods = false)
    static class ConfiguracionPrueba {
        @Bean @Primary FuenteIdentidad fuenteIdentidadDePrueba(JsonMapper json) {
            return new FuenteIdentidadApisPeru(origen(), TOKEN_PROVEEDOR, json);
        }

        @Bean @Primary Clock relojDePrueba() {
            return new RelojPrueba(ZoneOffset.UTC);
        }

        @Bean EmisorControlado emisorControlado() {
            return new EmisorControlado();
        }
    }

    @BeforeEach
    void preparar() throws Exception {
        instantePrueba.set(AHORA);
        if (esquema == null) {
            esquema = datos.getConnection();
        }
        var scripts = SCRIPTS.stream().map(s -> new FileSystemResource("base-datos/" + s))
            .toArray(FileSystemResource[]::new);
        new ResourceDatabasePopulator(scripts).populate(esquema);
        for (String tabla : List.of("sesiones_consulta", "limites_acceso_consulta",
                "sesiones_administrativas", "limites_acceso_administrativo",
                "tarifas_publicaciones", "publicaciones_periodos_mensuales", "auditoria_administradores",
                "configuracion_alertas_consumo",
                "administradores", "lecturas",
                "incidencias_lecturas", "incidencias_recuperacion_lecturas", "incidencias_sincronizacion_recibos",
                "control_incorporacion_lecturas",
                "contexto_recuperacion_lecturas", "progreso_recuperacion_lecturas",
                "programacion_sincronizacion_lecturas", "tarifas_asignaciones", "tarifas_historiales",
                "tarifas_versiones", "programacion_sincronizacion_recibos", "programacion_sincronizacion_tarifas", "notificaciones_leidas",
                "suscripciones_web_push", "preferencias_notificaciones_dispositivo", "avisos_recibo", "recibos",
                "alertas_consumo", "suministros")) {
            jdbc.execute("DELETE FROM " + tabla);
        }
        agua.set(AGUA_OK);
        paginaLecturasPendiente.set(CAIDA);
        consultasPaginasLecturas.clear();
        tarifasProveedor.set(CAIDA);
        recibosProveedor.set(CAIDA);
        identidad.set(IDENTIDAD_OK);
        llamadasAgua.set(0);
        llamadasTarifas.set(0);
        llamadasRecibos.set(0);
        llamadasIdentidad.set(0);
        peticionAgua.set(null);
        peticionIdentidad.set(null);
        emisorPrueba.envios.clear();
        emisorPrueba.respuesta = new EmisorWebPush.Respuesta(EmisorWebPush.Resultado.TEMPORAL, AHORA.plusSeconds(90));
    }

    @AfterAll
    void cerrar() throws Exception {
        fuentes.stop(0);
        if (esquema != null) {
            esquema.close();
        }
        http.close();
    }

    @ParameterizedTest
    @MethodSource("contratosDeConsulta")
    void contratoDeConsultaConservaElSuministroYEquivaleEntreSesiones(ContratoConsulta contrato) throws Exception {
        var propia = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var otroDispositivo = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        agua.set(new Respuesta(200, "application/json", AGUA_OK.cuerpo().replace("000101", "000202")));
        var ajena = token(enviar("POST", CONSULTA + "/sesiones",
            SOLICITUD.replace("000101", "000202"), null, 201));
        lectura("empresa-agua", "1", "000101", "2026-10-01T05:00:00", 100);
        lectura("empresa-agua", "2", "000101", "2026-11-01T05:00:00", 2100);
        lectura("empresa-agua", "3", "000101", "2026-11-11T05:00:00", 4300);
        lectura("empresa-agua", "4", "000202", "2026-10-01T05:00:00", 500);
        lectura("empresa-agua", "5", "000202", "2026-11-01T05:00:00", 10500);
        lectura("empresa-agua", "6", "000202", "2026-11-11T05:00:00", 19500);
        recibos.guardar(new RecibosEmitidos(new CodigoSuministro("000101"),
            List.of(recibo("REC-101-10", YearMonth.of(2026, 10)))), AHORA);
        recibos.guardar(new RecibosEmitidos(new CodigoSuministro("000202"),
            List.of(recibo("REC-202-10", YearMonth.of(2026, 10)))), AHORA);
        assertEquals(2, generarAvisosRecibo.ejecutar());
        agua.set(CAIDA);
        identidad.set(CAIDA);

        var respuesta = enviar("GET", contrato.ruta(), null, propia, 200);
        assertTrue(respuesta.headers().firstValue("Content-Type").orElseThrow().startsWith("application/json"));
        var datos = json.readTree(respuesta.body());
        assertEquals("000101", datos.path("codigoSuministro").stringValue());
        assertTrue(datos.at(contrato.campo()).isString());
        assertEquals(contrato.propio(), datos.at(contrato.campo()).stringValue());
        assertFalse(respuesta.body().contains(DNI));
        assertFalse(respuesta.body().contains(propia));
        assertFalse(respuesta.body().contains("REC-202-10"));
        assertEquals(datos, consultarJson(contrato.ruta(), otroDispositivo));
        String separador = contrato.ruta().contains("?") ? "&" : "?";
        assertEquals(datos, consultarJson(contrato.ruta() + separador + "codigoSuministro=000202", propia));
        var otrosDatos = consultarJson(contrato.ruta() + separador + "codigoSuministro=000101", ajena);
        assertEquals("000202", otrosDatos.path("codigoSuministro").stringValue());
        assertEquals(contrato.ajeno(), otrosDatos.at(contrato.campo()).stringValue());

        comprobarProblema(enviar("GET", contrato.ruta(), null, null, 401), 401);
        var admin = iniciarAdminTarifas();
        comprobarProblema(enviar("GET", contrato.ruta(), null, admin, 401), 401);
        enviar("DELETE", CONSULTA + "/sesion", null, propia, 204);
        comprobarProblema(enviar("GET", contrato.ruta(), null, propia, 401), 401);
        assertEquals(datos, consultarJson(contrato.ruta(), otroDispositivo));
        assertEquals(3, llamadasAgua.get());
        assertEquals(3, llamadasIdentidad.get());
    }

    static Stream<ContratoConsulta> contratosDeConsulta() {
        return Stream.of(
            new ContratoConsulta(CONSUMO, "/consumo/litros", "2200", "9000"),
            new ContratoConsulta(HISTORIAL + "?meses=1", "/periodos/0/consumo/litros", "2000", "10000"),
            new ContratoConsulta(ESTADISTICAS + "?meses=1", "/comparacion/actual/consumo/litros", "2200", "9000"),
            new ContratoConsulta(COSTOS + "?meses=1", "/actual/consumo/litros", "2200", "9000"),
            new ContratoConsulta(COMPARACION, "/comparado/estimacion/consumo/litros", "2200", "9000"),
            new ContratoConsulta(PROYECCION, "/observado/litros", "2200", "9000"),
            new ContratoConsulta(RECIBOS, "/recibos/0/numeroRecibo", "REC-101-10", "REC-202-10"),
            new ContratoConsulta(NOTIFICACIONES, "/notificaciones/0/recibo/numeroRecibo", "REC-101-10", "REC-202-10"));
    }

    @ParameterizedTest
    @MethodSource("operacionesAdministrativas")
    void contratoAdministrativoRequierePermisoAntesDeConsultarOEscribir(OperacionAdministrativa operacion)
            throws Exception {
        var consulta = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var admin = iniciarAdminTarifas();
        var datosGuardados = contarConfiguraciones();
        comprobarProblema(enviar(operacion.metodo(), operacion.ruta(), operacion.cuerpo(), null, 401), 401);
        var errorConsulta = enviar(operacion.metodo(), operacion.ruta(), operacion.cuerpo(), consulta, 401);
        comprobarProblema(errorConsulta, 401);
        assertFalse(errorConsulta.body().contains(consulta));
        jdbc.update("UPDATE administradores SET cambio_clave_requerido = TRUE WHERE usuario = 'admin'");
        var errorPermiso = enviar(operacion.metodo(), operacion.ruta(), operacion.cuerpo(), admin, 403);
        comprobarProblema(errorPermiso, 403);
        assertFalse(errorPermiso.body().contains(admin));
        assertEquals(datosGuardados, contarConfiguraciones());

        jdbc.update("UPDATE administradores SET cambio_clave_requerido = FALSE WHERE usuario = 'admin'");
        var valida = enviar(operacion.metodo(), operacion.ruta(), operacion.cuerpo(), admin, operacion.estado());
        assertTrue(valida.headers().firstValue("Content-Type").orElseThrow().startsWith("application/json"));
        assertEquals(1, llamadasAgua.get());
        assertEquals(1, llamadasIdentidad.get());
    }

    static Stream<OperacionAdministrativa> operacionesAdministrativas() {
        return Stream.of(
            new OperacionAdministrativa("GET", REGISTROS, null, 200),
            new OperacionAdministrativa("GET", ACCESOS, null, 200),
            new OperacionAdministrativa("GET", GESTION_TARIFAS, null, 200),
            new OperacionAdministrativa("PUT", GESTION_TARIFAS, solicitudTarifa(0, 1, "2026-12-01", null), 200),
            new OperacionAdministrativa("GET", CONTROL_ALERTAS, null, 200),
            new OperacionAdministrativa("PUT", CONTROL_ALERTAS, "{\"habilitada\":false}", 200),
            new OperacionAdministrativa("GET", PERIODOS, null, 200),
            new OperacionAdministrativa("PUT", PERIODOS, reglaPeriodo(0, "2026-12", 5), 200),
            new OperacionAdministrativa("GET", SUPERVISION, null, 200),
            new OperacionAdministrativa("GET", SUPERVISION_RECIBOS, null, 200),
            new OperacionAdministrativa("GET", INCIDENCIAS, null, 200),
            new OperacionAdministrativa("POST", SUPERVISION + "/reintentos", null, 202),
            new OperacionAdministrativa("POST", SUPERVISION_RECIBOS + "/reintentos", null, 202));
    }

    @ParameterizedTest
    @ValueSource(strings = {
        "{\"revisionEsperada\":0,\"desde\":\"2026-12\",\"diaInicio\":5}",
        "{\"revisionEsperada\":\"0\",\"desde\":\"2026-12\",\"diaInicio\":\"5\"}",
        "{\"revisionEsperada\":null,\"desde\":\"2026-12\",\"diaInicio\":5}",
        "{\"revisionEsperada\":\"0\",\"desde\":\"2026-12\",\"diaInicio\":5,\"actor\":\"intruso\"}",
        "{\"revisionEsperada\":\"0\",\"desde\":\"2026-12\",\"diaInicio\":5,\"diaInicio\":6}",
        "{\"revisionEsperada\":\"0\",\"desde\":\"2026-12\",\"diaInicio\":5} {}"
    })
    void contratoDePublicacionRechazaTiposCamposYJsonAmbiguos(String cuerpo) throws Exception {
        var admin = iniciarAdminTarifas();
        comprobarProblema(enviar("PUT", PERIODOS, cuerpo, admin, 400), 400);
        assertEquals(0, jdbc.queryForObject("SELECT COUNT(*) FROM publicaciones_periodos_mensuales", Integer.class));
        assertEquals("0", consultarJson(PERIODOS, admin).path("revision").stringValue());
    }

    @Test
    void laSesionAjenaNoPuedeMarcarAvisosNiRetirarLaSuscripcionDelOtroSuministro() throws Exception {
        var propia = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        prepararAvisosWebPush(propia);
        var suscripcion = jdbc.queryForMap("SELECT endpoint, p256dh, auth FROM suscripciones_web_push");
        agua.set(new Respuesta(200, "application/json", AGUA_OK.cuerpo().replace("000101", "000202")));
        var ajena = token(enviar("POST", CONSULTA + "/sesiones",
            SOLICITUD.replace("000101", "000202"), null, 201));
        comprobarProblema(enviar("PUT", NOTIFICACIONES + "/RECIBO_DISPONIBLE-2026-10/leida", null, ajena, 404), 404);
        assertEquals(0, jdbc.queryForObject("SELECT COUNT(*) FROM notificaciones_leidas", Integer.class));
        enviar("PUT", DISPOSITIVO, "{\"permiso\":\"CONCEDIDO\",\"habilitadas\":true}", ajena, 200);
        var datos = json.createObjectNode();
        datos.put("endpoint", (String) suscripcion.get("endpoint"));
        datos.putObject("keys").put("p256dh", (String) suscripcion.get("p256dh")).put("auth", (String) suscripcion.get("auth"));
        comprobarProblema(enviar("PUT", DISPOSITIVO + "/suscripcion", json.writeValueAsString(datos), ajena, 409), 409);
        enviar("DELETE", DISPOSITIVO + "/suscripcion", null, ajena, 204);
        assertEquals("000101", jdbc.queryForObject("SELECT codigo_suministro FROM suscripciones_web_push", String.class));
        assertEquals(2, consultarJson(NOTIFICACIONES, propia).path("notificaciones").size());
        assertTrue(consultarJson(NOTIFICACIONES, ajena).path("notificaciones").isEmpty());
    }

    private List<Long> contarConfiguraciones() {
        return List.of("publicaciones_periodos_mensuales", "tarifas_publicaciones", "configuracion_alertas_consumo",
                "programacion_sincronizacion_lecturas", "programacion_sincronizacion_recibos", "programacion_sincronizacion_tarifas").stream()
            .map(tabla -> jdbc.queryForObject("SELECT COUNT(*) FROM " + tabla, Long.class)).toList();
    }

    private void comprobarProblema(HttpResponse<String> respuesta, int estado) {
        assertTrue(respuesta.headers().firstValue("Content-Type").orElseThrow().startsWith("application/problem+json"));
        var datos = json.readTree(respuesta.body());
        assertEquals(estado, datos.path("status").intValue());
        assertTrue(datos.path("title").isString());
        assertTrue(datos.path("detail").isString());
        assertFalse(respuesta.body().contains(DNI));
        assertFalse(respuesta.body().contains(CLAVE_ADMIN));
        if (estado == 401) {
            assertEquals("Bearer", respuesta.headers().firstValue("WWW-Authenticate").orElseThrow());
        }
    }

    private record ContratoConsulta(String ruta, String campo, String propio, String ajeno) {}

    private record OperacionAdministrativa(String metodo, String ruta, String cuerpo, int estado) {}

    @Test
    void listaSuministrosLocalesConCursorQueConservaLosCeros() throws Exception {
        var admin = iniciarAdminTarifas();
        assertTrue(consultarJson(REGISTROS, admin).path("suministros").isEmpty());
        token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        agua.set(CAIDA);
        identidad.set(CAIDA);
        jdbc.update("INSERT INTO suministros (codigo, titular, verificado_en_utc) VALUES (?, ?, ?)",
            "000202", "Otro titular ficticio", LocalDateTime.ofInstant(AHORA, ZoneOffset.UTC));

        var primera = consultarJson(REGISTROS + "?limite=1", admin);
        assertEquals("000101", primera.at("/suministros/0/codigoSuministro").stringValue());
        assertEquals("Titular ficticio", primera.at("/suministros/0/titular").stringValue());
        assertEquals(AHORA.toString(), primera.at("/suministros/0/verificadoEn").stringValue());
        assertTrue(primera.path("hayMas").booleanValue());
        assertEquals("000101", primera.path("siguienteDespuesDe").stringValue());

        var segunda = consultarJson(REGISTROS + "?limite=1&despuesDe=000101", admin);
        assertEquals("000202", segunda.at("/suministros/0/codigoSuministro").stringValue());
        assertFalse(segunda.path("hayMas").booleanValue());
        assertTrue(segunda.path("siguienteDespuesDe").isNull());
        assertTrue(consultarJson(REGISTROS + "/000202/accesos", admin).path("accesos").isEmpty());
        enviar("GET", REGISTROS + "/000999/accesos", null, admin, 404);
    }

    @Test
    void paginaAccesosPorSuministroConDniCompletoParaAdministracion() throws Exception {
        var consulta = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        identidad.set(new Respuesta(200, "application/json", IDENTIDAD_OK.cuerpo().replace(DNI, "00000042")));
        token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD.replace(DNI, "00000042"), null, 201));
        instantePrueba.set(AHORA.plusSeconds(1));
        identidad.set(IDENTIDAD_OK);
        token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        enviar("DELETE", CONSULTA + "/sesion", null, consulta, 204);
        agua.set(new Respuesta(200, "application/json", AGUA_OK.cuerpo().replace("000101", "000202")));
        token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD.replace("000101", "000202"), null, 201));

        var admin = iniciarAdminTarifas();
        var primera = consultarJson(ACCESOS + "?limite=1", admin);
        assertEquals("000101", primera.path("codigoSuministro").stringValue());
        assertEquals(AHORA.plusSeconds(1).toString(), primera.at("/accesos/0/creadaEn").stringValue());
        assertEquals(DNI, primera.at("/accesos/0/dni").stringValue());
        assertTrue(primera.path("hayMas").booleanValue());
        var segunda = consultarJson(ACCESOS + "?limite=1&antesDe="
            + primera.path("siguienteAntesDe").stringValue(), admin);
        assertTrue(segunda.path("hayMas").booleanValue());
        var tercera = consultarJson(ACCESOS + "?limite=1&antesDe="
            + segunda.path("siguienteAntesDe").stringValue(), admin);
        assertFalse(tercera.path("hayMas").booleanValue());
        assertTrue(tercera.path("siguienteAntesDe").isNull());

        var accesos = List.of(segunda.at("/accesos/0"), tercera.at("/accesos/0"));
        assertEquals(List.of(DNI, "00000042"), accesos.stream()
            .map(acceso -> acceso.path("dni").stringValue()).sorted().toList());
        var revocada = accesos.stream().filter(acceso -> !acceso.path("revocadaEn").isNull()).findFirst().orElseThrow();
        assertEquals(AHORA.plusSeconds(1).toString(), revocada.path("revocadaEn").stringValue());
        var historial = enviar("GET", ACCESOS, null, admin, 200);
        assertEquals(3, json.readTree(historial.body()).path("accesos").size());
        assertTrue(historial.body().contains(DNI));
        assertFalse(historial.body().contains("dniEnmascarado"));
        assertFalse(historial.body().contains(consulta));
        assertFalse(historial.body().contains("Persona Ficticia"));
    }

    @Test
    void dniCompletoSoloSeEntregaConSesionAdministrativaYPermisoDeAccesos() throws Exception {
        var consulta = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var admin = iniciarAdminTarifas();
        comprobarProblema(enviar("GET", ACCESOS, null, null, 401), 401);
        comprobarProblema(enviar("GET", ACCESOS, null, consulta, 401), 401);
        jdbc.update("UPDATE administradores SET cambio_clave_requerido = TRUE WHERE usuario = 'admin'");
        comprobarProblema(enviar("GET", ACCESOS, null, admin, 403), 403);
        jdbc.update("UPDATE administradores SET cambio_clave_requerido = FALSE WHERE usuario = 'admin'");
        var autorizada = enviar("GET", ACCESOS, null, admin, 200);
        assertEquals(DNI, json.readTree(autorizada.body()).at("/accesos/0/dni").stringValue());
        assertEquals("no-store", autorizada.headers().firstValue("Cache-Control").orElseThrow());
        assertFalse(autorizada.body().contains(consulta));
        assertFalse(autorizada.body().contains(admin));
        assertFalse(autorizada.body().contains(CLAVE_ADMIN));
        jdbc.update("UPDATE administradores SET activa = FALSE WHERE usuario = 'admin'");
        comprobarProblema(enviar("GET", ACCESOS, null, admin, 401), 401);
    }

    @Test
    void requierePermisoParaConsultarRegistrosYValidaLaPaginacion() throws Exception {
        enviar("GET", REGISTROS, null, null, 401);
        enviar("GET", ACCESOS, null, null, 401);
        var consulta = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        enviar("GET", ACCESOS, null, consulta, 401);
        var admin = iniciarAdminTarifas();
        enviar("GET", REGISTROS + "?limite=0", null, admin, 400);
        enviar("GET", REGISTROS + "?despuesDe=abc", null, admin, 400);
        enviar("GET", ACCESOS + "?limite=101", null, admin, 400);
        enviar("GET", ACCESOS + "?antesDe=incorrecto", null, admin, 400);
        enviar("GET", REGISTROS + "/abc/accesos", null, admin, 400);
        jdbc.update("UPDATE administradores SET cambio_clave_requerido = TRUE WHERE usuario = 'admin'");
        enviar("GET", REGISTROS, null, admin, 403);
        enviar("GET", ACCESOS, null, admin, 403);
    }

    @Test
    void consultaAmbasFuentesHttpConLosDatosCorrectosYRegistraElAcceso() throws Exception {
        var respuesta = enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201);
        var inicio = json.readTree(respuesta.body());
        var sesion = inicio.path("sesion");
        assertEquals("CONSULTA", sesion.path("rol").stringValue());
        assertEquals("Persona Ficticia", sesion.path("nombre").stringValue());
        assertEquals("000101", sesion.path("codigoSuministro").stringValue());
        assertEquals("GET /api/v1/suministros/000101", peticionAgua.get());
        assertEquals(new PeticionIdentidad("GET", "/api/v1/dni/" + DNI, "token=" + TOKEN_PROVEEDOR, null),
            peticionIdentidad.get());
        assertEquals(1, llamadasAgua.get());
        assertEquals(1, llamadasIdentidad.get());
        assertEquals(DNI, jdbc.queryForObject("SELECT dni_utilizado FROM sesiones_consulta", String.class));
        assertEquals("Persona Ficticia", jdbc.queryForObject(
            "SELECT nombre_consultado FROM sesiones_consulta", String.class));
        assertFalse(respuesta.body().contains(DNI));
        assertFalse(respuesta.body().contains(TOKEN_PROVEEDOR));
    }

    @Test
    void distingueSuministroAusenteDeUnaRutaExternaIncorrecta() throws Exception {
        agua.set(new Respuesta(404, "application/problem+json",
            "{\"status\":404,\"title\":\"Suministro no encontrado\","
                + "\"instance\":\"/api/v1/suministros/000101\"}"));
        enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 401);
        agua.set(new Respuesta(404, "application/problem+json",
            "{\"status\":404,\"title\":\"Not Found\",\"instance\":\"/otra-ruta\"}"));
        enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 503);
        assertEquals(2, llamadasAgua.get());
        assertEquals(0, llamadasIdentidad.get());
        assertSinAccesos();
    }

    @ParameterizedTest
    @ValueSource(ints = {401, 429, 503})
    void losFallosDeIdentidadInterrumpenElInicioSinExponerDatos(int estado) throws Exception {
        identidad.set(new Respuesta(estado, "application/json",
            "{\"message\":\"" + DNI + " " + TOKEN_PROVEEDOR + "\"}"));
        var respuesta = enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 503);
        assertEquals(1, llamadasIdentidad.get());
        assertFalse(respuesta.body().contains(DNI));
        assertFalse(respuesta.body().contains(TOKEN_PROVEEDOR));
        assertSinAccesos();
    }

    @Test
    void unHttp200SinIdentidadConfirmadaTampocoCreaSesion() throws Exception {
        identidad.set(new Respuesta(200, "application/json",
            "{\"success\":false,\"message\":\"Sin resultado\"}"));
        enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 503);
        assertSinAccesos();
    }

    @Test
    void unaCaidaExternaConservaSesionesYPermisosYElCierreRevocaElToken() throws Exception {
        String consulta = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        agua.set(CAIDA);
        identidad.set(CAIDA);
        enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 503);

        inicializar.ejecutar("admin", "Admin de prueba", CLAVE_ADMIN.toCharArray());
        String admin = token(enviar("POST", ADMIN + "/sesiones",
            "{\"usuario\":\"admin\",\"clave\":\"" + CLAVE_ADMIN + "\"}", null, 201));
        enviar("GET", CONSULTA + "/sesion", null, consulta, 200);
        enviar("GET", CONSULTA + "/sesion", null, admin, 401);
        enviar("GET", SUPERVISION, null, consulta, 401);
        enviar("GET", SUPERVISION, null, admin, 200);
        enviar("GET", CONSUMO, null, admin, 401);
        enviar("GET", HISTORIAL, null, admin, 401);
        enviar("GET", ESTADISTICAS, null, admin, 401);
        enviar("GET", COSTOS, null, admin, 401);
        enviar("GET", PROYECCION, null, admin, 401);
        enviar("DELETE", CONSULTA + "/sesion", null, consulta, 204);
        enviar("GET", CONSULTA + "/sesion", null, consulta, 401);
        assertEquals(2, llamadasAgua.get());
        assertEquals(1, llamadasIdentidad.get());
        assertEquals(1, jdbc.queryForObject(
            "SELECT COUNT(*) FROM sesiones_consulta WHERE revocada_en_utc IS NOT NULL", Integer.class));
    }

    @Test
    void consultaSoloElConsumoDelSuministroDeLaSesionConLasFuentesCaidas() throws Exception {
        enviar("GET", CONSUMO, null, null, 401);
        String sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        agua.set(CAIDA);
        identidad.set(CAIDA);
        jdbc.update("INSERT INTO suministros (codigo, titular, verificado_en_utc) VALUES (?, ?, ?)",
            "000102", "Otro titular ficticio", LocalDateTime.parse("2026-11-01T00:00:00"));
        lectura("empresa-agua", "1", "000101", "2026-11-01T04:59:59.999999", 50);
        lectura("empresa-agua", "2", "000101", "2026-11-01T05:00:00", 100);
        lectura("empresa-agua", "3", "000101", "2026-11-03T05:00:00", 1350);
        lectura("empresa-agua", "4", "000101", "2026-11-11T13:00:00.000001", 9000);
        lectura("empresa-agua", "5", "000102", "2026-11-10T05:00:00", 10000);
        lectura("otra-fuente", "6", "000101", "2026-11-05T05:00:00", 5000);

        var respuesta = enviar("GET", CONSUMO + "?codigoSuministro=000102", null, sesion, 200);
        var cuerpo = json.readTree(respuesta.body());
        var consumo = cuerpo.path("consumo");
        assertEquals("000101", cuerpo.path("codigoSuministro").stringValue());
        assertEquals("2026-11", cuerpo.path("periodo").stringValue());
        assertEquals("America/Lima", cuerpo.path("zonaHoraria").stringValue());
        assertEquals("2026-11-01T05:00:00Z", cuerpo.path("inicioMes").stringValue());
        assertEquals("2026-12-01T05:00:00Z", cuerpo.path("finMesExclusivo").stringValue());
        assertEquals("COMPLETO", consumo.path("estado").stringValue());
        assertEquals("1250", consumo.path("litros").stringValue());
        assertEquals("1.250", consumo.path("metrosCubicos").stringValue());
        assertEquals("2", consumo.path("idLecturaInicial").stringValue());
        assertEquals("3", consumo.path("idLecturaFinal").stringValue());
        assertEquals("2026-11-03T05:00:00Z", cuerpo.at("/actualizacion/ultimaLectura").stringValue());
        assertEquals("PENDIENTE", cuerpo.at("/actualizacion/estado").stringValue());
        assertFalse(respuesta.body().contains(DNI));
        assertFalse(respuesta.body().contains("Persona Ficticia"));
        assertFalse(respuesta.body().contains(sesion));
        assertEquals(1, llamadasAgua.get());
        assertEquals(1, llamadasIdentidad.get());
        enviar("DELETE", CONSULTA + "/sesion", null, sesion, 204);
        enviar("GET", CONSUMO, null, sesion, 401);
    }

    @Test
    void mantieneLaFechaDeLaUltimaLecturaCuandoElMesAunNoTieneDatos() throws Exception {
        String sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var vacio = json.readTree(enviar("GET", CONSUMO, null, sesion, 200).body());
        assertEquals("SIN_LECTURAS", vacio.at("/actualizacion/estado").stringValue());
        assertTrue(vacio.at("/actualizacion/ultimaLectura").isNull());

        lectura("empresa-agua", "1", "000101", "2026-10-31T23:00:00", 50);
        var anterior = json.readTree(enviar("GET", CONSUMO, null, sesion, 200).body());
        assertEquals("SIN_DATOS", anterior.at("/consumo/estado").stringValue());
        assertTrue(anterior.at("/consumo/litros").isNull());
        assertEquals("2026-10-31T23:00:00Z", anterior.at("/actualizacion/ultimaLectura").stringValue());

        lectura("empresa-agua", "2", "000101", "2026-11-02T05:00:00", 100);
        lectura("empresa-agua", "3", "000101", "2026-11-03T05:00:00", 110);
        var parcial = json.readTree(enviar("GET", CONSUMO, null, sesion, 200).body());
        assertEquals("PARCIAL", parcial.at("/consumo/estado").stringValue());
        assertEquals("FALTA_LECTURA_INICIAL", parcial.at("/consumo/motivo").stringValue());
        assertEquals("10", parcial.at("/consumo/litros").stringValue());
    }

    @Test
    void diferenciaElCorteCompletoDeUnFalloDeActualizacion() throws Exception {
        String sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        lectura("empresa-agua", "1", "000101", "2026-11-01T05:00:00", 100);
        lectura("empresa-agua", "2", "000101", "2026-11-03T05:00:00", 120);
        LocalDateTime corte = LocalDateTime.parse("2026-11-10T05:00:00");
        jdbc.update("""
            INSERT INTO progreso_recuperacion_lecturas
                (fuente, codigo_suministro, cursor_confirmado, revision, estado, actualizado_en_utc)
            VALUES ('empresa-agua', '000101', '2', 1, 'RECORRIDO_COMPLETO', ?)
            """, corte);
        jdbc.update("""
            INSERT INTO contexto_recuperacion_lecturas
                (fuente, codigo_suministro, hasta_id_lectura, confirmado_hasta_utc,
                    inventario_json, capturado_en_utc)
            VALUES ('empresa-agua', '000101', '5', ?, '[]', ?)
            """, corte, corte);
        var confirmado = json.readTree(enviar("GET", CONSUMO, null, sesion, 200).body());
        assertEquals("CORTE_CONFIRMADO", confirmado.at("/actualizacion/estado").stringValue());
        assertEquals("2026-11-10T05:00:00Z", confirmado.at("/actualizacion/confirmadoHasta").stringValue());

        jdbc.update("UPDATE progreso_recuperacion_lecturas SET estado = 'ERROR_FUENTE'");
        var fallo = json.readTree(enviar("GET", CONSUMO, null, sesion, 200).body());
        assertEquals("CON_INCIDENCIAS", fallo.at("/actualizacion/estado").stringValue());
        assertTrue(fallo.at("/actualizacion/confirmadoHasta").isNull());
        assertEquals(confirmado.path("consumo"), fallo.path("consumo"));
    }

    @Test
    void historialEntregaLosMesesAnterioresConCoberturaYRespetaElSuministroDeLaSesion() throws Exception {
        enviar("GET", HISTORIAL, null, null, 401);
        String sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        agua.set(CAIDA);
        identidad.set(CAIDA);
        jdbc.update("INSERT INTO suministros (codigo, titular, verificado_en_utc) VALUES (?, ?, ?)",
            "000102", "Otro titular ficticio", LocalDateTime.parse("2026-11-01T00:00:00"));
        lectura("empresa-agua", "1", "000101", "2026-06-01T05:00:00", 50);
        lectura("empresa-agua", "2", "000101", "2026-06-15T05:00:00", 40);
        lectura("empresa-agua", "3", "000101", "2026-07-01T05:00:00", 100);
        lectura("empresa-agua", "4", "000101", "2026-07-22T05:00:00", 300);
        lectura("empresa-agua", "5", "000101", "2026-09-02T05:00:00", 500);
        lectura("empresa-agua", "6", "000101", "2026-10-01T05:00:00", 800);
        lectura("empresa-agua", "7", "000101", "2026-11-01T05:00:00", 2050);
        lectura("empresa-agua", "8", "000101", "2026-11-01T05:00:00.000001", 9000);
        lectura("empresa-agua", "9", "000102", "2026-10-10T05:00:00", 10000);
        lectura("otra-fuente", "10", "000101", "2026-10-12T05:00:00", 11000);

        var respuesta = enviar("GET", HISTORIAL + "?meses=5&codigoSuministro=000102", null, sesion, 200);
        var cuerpo = json.readTree(respuesta.body());
        assertEquals("000101", cuerpo.path("codigoSuministro").stringValue());
        assertEquals("America/Lima", cuerpo.path("zonaHoraria").stringValue());
        var periodos = cuerpo.path("periodos");
        assertEquals(5, periodos.size());
        var octubre = periodos.get(0);
        assertEquals("2026-10", octubre.path("periodo").stringValue());
        assertEquals("2026-10-01T05:00:00Z", octubre.path("inicioMes").stringValue());
        assertEquals("2026-11-01T05:00:00Z", octubre.path("finMesExclusivo").stringValue());
        assertEquals("COMPLETO", octubre.at("/consumo/estado").stringValue());
        assertEquals("1250", octubre.at("/consumo/litros").stringValue());
        assertEquals("1.250", octubre.at("/consumo/metrosCubicos").stringValue());
        assertEquals("6", octubre.at("/consumo/idLecturaInicial").stringValue());
        assertEquals("7", octubre.at("/consumo/idLecturaFinal").stringValue());
        var septiembre = periodos.get(1);
        assertEquals("2026-09", septiembre.path("periodo").stringValue());
        assertEquals("PARCIAL", septiembre.at("/consumo/estado").stringValue());
        assertEquals("FALTA_LECTURA_INICIAL", septiembre.at("/consumo/motivo").stringValue());
        assertEquals("6", septiembre.at("/consumo/idLecturaFinal").stringValue());
        assertEquals("2026-08", periodos.get(2).path("periodo").stringValue());
        assertEquals("SIN_DATOS", periodos.get(2).at("/consumo/estado").stringValue());
        assertTrue(periodos.get(2).at("/consumo/litros").isNull());
        assertEquals("FALTA_LECTURA_FINAL", periodos.get(3).at("/consumo/motivo").stringValue());
        assertEquals("200", periodos.get(3).at("/consumo/litros").stringValue());
        assertEquals("INCOMPATIBLE", periodos.get(4).at("/consumo/estado").stringValue());
        assertEquals("RETROCESO_DEL_CONTADOR", periodos.get(4).at("/consumo/motivo").stringValue());
        assertTrue(periodos.get(4).at("/consumo/litros").isNull());

        assertFalse(respuesta.body().contains(DNI));
        assertFalse(respuesta.body().contains("Persona Ficticia"));
        assertFalse(respuesta.body().contains(sesion));
        assertEquals(1, llamadasAgua.get());
        assertEquals(1, llamadasIdentidad.get());
        enviar("DELETE", CONSULTA + "/sesion", null, sesion, 204);
        enviar("GET", HISTORIAL, null, sesion, 401);
    }

    @Test
    void historialAdmiteUnaVentanaAnteriorYSinLecturas() throws Exception {
        String sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var reciente = json.readTree(enviar("GET", HISTORIAL, null, sesion, 200).body()).path("periodos");
        assertEquals(12, reciente.size());
        assertEquals("2026-10", reciente.get(0).path("periodo").stringValue());
        assertEquals("2025-11", reciente.get(11).path("periodo").stringValue());

        var anterior = json.readTree(enviar("GET", HISTORIAL + "?meses=2&hasta=2024-03",
            null, sesion, 200).body()).path("periodos");
        assertEquals(2, anterior.size());
        assertEquals("2024-03", anterior.get(0).path("periodo").stringValue());
        assertEquals("2024-02", anterior.get(1).path("periodo").stringValue());
        assertEquals("2024-03-01T05:00:00Z", anterior.get(1).path("finMesExclusivo").stringValue());
        assertEquals("SIN_DATOS", anterior.get(1).at("/consumo/estado").stringValue());
        assertTrue(anterior.get(1).at("/consumo/metrosCubicos").isNull());
    }

    @ParameterizedTest
    @ValueSource(strings = {"meses=0", "meses=13", "meses=texto", "hasta=2026-11",
        "hasta=2026-12", "hasta=2026-9", "hasta=2026-13", "meses=12&hasta=1000-01"})
    void historialRechazaRangosInvalidos(String consulta) throws Exception {
        String sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var respuesta = enviar("GET", HISTORIAL + "?" + consulta, null, sesion, 400);
        assertEquals("Rango de historial invalido", json.readTree(respuesta.body()).path("title").stringValue());
    }

    @Test
    void estadisticasComparanLosTramosYCalculanElResumenSoloConMesesCompletos() throws Exception {
        enviar("GET", ESTADISTICAS, null, null, 401);
        String sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        agua.set(CAIDA);
        identidad.set(CAIDA);
        jdbc.update("INSERT INTO suministros (codigo, titular, verificado_en_utc) VALUES (?, ?, ?)",
            "000102", "Otro titular ficticio", LocalDateTime.parse("2026-11-01T00:00:00"));
        lectura("empresa-agua", "1", "000101", "2026-06-02T05:00:00", 450);
        lectura("empresa-agua", "2", "000101", "2026-07-01T05:00:00", 500);
        lectura("empresa-agua", "3", "000101", "2026-08-01T05:00:00", 500);
        lectura("empresa-agua", "4", "000101", "2026-09-01T05:00:00", 600);
        lectura("empresa-agua", "5", "000101", "2026-09-15T05:00:00", 590);
        lectura("empresa-agua", "6", "000101", "2026-10-01T05:00:00", 700);
        lectura("empresa-agua", "7", "000101", "2026-11-01T05:00:00", 1000);
        lectura("empresa-agua", "8", "000101", "2026-11-11T12:59:59.999999", 1150);
        lectura("empresa-agua", "9", "000101", "2026-11-11T13:00:00.000001", 9000);
        lectura("empresa-agua", "10", "000102", "2026-11-10T05:00:00", 10000);
        lectura("otra-fuente", "11", "000101", "2026-10-12T05:00:00", 11000);

        var respuesta = enviar("GET", ESTADISTICAS + "?meses=6&codigoSuministro=000102", null, sesion, 200);
        var cuerpo = json.readTree(respuesta.body());
        assertEquals("000101", cuerpo.path("codigoSuministro").stringValue());
        var comparacion = cuerpo.path("comparacion");
        assertEquals("2026-11", comparacion.at("/actual/periodo").stringValue());
        assertEquals("150", comparacion.at("/actual/consumo/litros").stringValue());
        assertEquals("892799.999999", comparacion.at("/actual/duracionSegundos").stringValue());
        assertEquals("2026-10", comparacion.at("/anterior/periodo").stringValue());
        assertEquals("300", comparacion.at("/anterior/consumo/litros").stringValue());
        assertEquals("2678400", comparacion.at("/anterior/duracionSegundos").stringValue());
        assertEquals("-150", comparacion.at("/diferencia/litros").stringValue());
        assertEquals("-0.150", comparacion.at("/diferencia/metrosCubicos").stringValue());
        assertEquals(comparacion.at("/actual/consumo/idLecturaInicial"),
            comparacion.at("/anterior/consumo/idLecturaFinal"));

        var serie = cuerpo.path("serieMensual");
        assertEquals(6, serie.size());
        assertEquals("2026-05", serie.get(0).path("periodo").stringValue());
        assertEquals("SIN_DATOS", serie.get(0).at("/consumo/estado").stringValue());
        assertTrue(serie.get(0).at("/consumo/litros").isNull());
        assertEquals("PARCIAL", serie.get(1).at("/consumo/estado").stringValue());
        assertEquals("50", serie.get(1).at("/consumo/litros").stringValue());
        assertEquals("0", serie.get(2).at("/consumo/litros").stringValue());
        assertEquals("INCOMPATIBLE", serie.get(4).at("/consumo/estado").stringValue());
        assertEquals("2026-10", serie.get(5).path("periodo").stringValue());
        var resumen = cuerpo.path("resumen");
        assertEquals(3, resumen.path("mesesCompletos").intValue());
        assertEquals(1, resumen.path("mesesParciales").intValue());
        assertEquals(1, resumen.path("mesesSinDatos").intValue());
        assertEquals(1, resumen.path("mesesIncompatibles").intValue());
        assertEquals("400", resumen.at("/total/litros").stringValue());
        assertEquals("133.333", resumen.at("/promedio/litros").stringValue());
        assertEquals("0.133333", resumen.at("/promedio/metrosCubicos").stringValue());
        assertEquals("0", resumen.at("/minimo/litros").stringValue());
        assertEquals("300", resumen.at("/maximo/litros").stringValue());

        assertFalse(respuesta.body().contains(DNI));
        assertFalse(respuesta.body().contains(sesion));
        assertEquals(1, llamadasAgua.get());
        assertEquals(1, llamadasIdentidad.get());
        enviar("DELETE", CONSULTA + "/sesion", null, sesion, 204);
        enviar("GET", ESTADISTICAS, null, sesion, 401);
    }

    @Test
    void estadisticasSinMesesCompletosConservanLaSerieYDejanLosTotalesIndefinidos() throws Exception {
        String sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        lectura("empresa-agua", "1", "000101", "2026-10-01T05:00:00", 150);
        lectura("empresa-agua", "2", "000101", "2026-10-02T05:00:00", 175);

        var cuerpo = json.readTree(enviar("GET", ESTADISTICAS, null, sesion, 200).body());
        assertEquals(12, cuerpo.path("serieMensual").size());
        assertEquals("2025-11", cuerpo.at("/serieMensual/0/periodo").stringValue());
        assertEquals("2026-10", cuerpo.at("/serieMensual/11/periodo").stringValue());
        assertEquals("PARCIAL", cuerpo.at("/comparacion/anterior/consumo/estado").stringValue());
        assertEquals("25", cuerpo.at("/comparacion/anterior/consumo/litros").stringValue());
        assertEquals("86400", cuerpo.at("/comparacion/anterior/duracionSegundos").stringValue());
        assertTrue(cuerpo.at("/comparacion/actual/duracionSegundos").isNull());
        assertTrue(cuerpo.at("/comparacion/diferencia").isNull());
        assertEquals(0, cuerpo.at("/resumen/mesesCompletos").intValue());
        assertEquals(11, cuerpo.at("/resumen/mesesSinDatos").intValue());
        for (String campo : List.of("total", "promedio", "minimo", "maximo")) {
            assertTrue(cuerpo.at("/resumen/" + campo).isNull());
        }
        enviar("GET", ESTADISTICAS + "?meses=13", null, sesion, 400);
    }

    @Test
    void consumoHistorialYEstadisticasCoincidenAlCambiarElMesDeLima() throws Exception {
        instantePrueba.set(Instant.parse("2026-11-01T04:59:59.999999Z"));
        String sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        agua.set(CAIDA);
        identidad.set(CAIDA);
        incorporarLectura("1", "2026-10-01T05:00:00Z", 100);
        incorporarLectura("2", "2026-10-31T05:00:00Z", 250);

        var antes = consultarJson(CONSUMO, sesion);
        assertEquals("2026-10", antes.path("periodo").stringValue());
        assertEquals("150", antes.at("/consumo/litros").stringValue());
        var historialAntes = consultarJson(HISTORIAL + "?meses=1", sesion);
        assertEquals("2026-09", historialAntes.at("/periodos/0/periodo").stringValue());
        var comparacionAntes = consultarJson(ESTADISTICAS + "?meses=1", sesion).path("comparacion");
        assertEquals(antes.path("consumo"), comparacionAntes.at("/actual/consumo"));
        assertTrue(comparacionAntes.path("diferencia").isNull());

        instantePrueba.set(Instant.parse("2026-11-01T05:00:01Z"));
        var mesNuevo = consultarJson(CONSUMO, sesion);
        assertEquals("2026-11", mesNuevo.path("periodo").stringValue());
        assertEquals("SIN_DATOS", mesNuevo.at("/consumo/estado").stringValue());
        assertEquals("2026-10-31T05:00:00Z", mesNuevo.at("/actualizacion/ultimaLectura").stringValue());
        var octubreParcial = consultarJson(HISTORIAL + "?meses=1", sesion).at("/periodos/0");
        assertEquals("2026-10", octubreParcial.path("periodo").stringValue());
        assertEquals("PARCIAL", octubreParcial.at("/consumo/estado").stringValue());
        assertEquals("FALTA_LECTURA_FINAL", octubreParcial.at("/consumo/motivo").stringValue());

        incorporarLectura("3", "2026-11-01T05:00:00Z", 300);
        var octubre = consultarJson(HISTORIAL + "?meses=1", sesion).at("/periodos/0");
        assertEquals("COMPLETO", octubre.at("/consumo/estado").stringValue());
        assertEquals("200", octubre.at("/consumo/litros").stringValue());
        assertEquals("3", octubre.at("/consumo/idLecturaFinal").stringValue());

        instantePrueba.set(Instant.parse("2026-11-01T05:00:02Z"));
        incorporarLectura("4", "2026-11-01T05:00:01Z", 300);
        var noviembre = consultarJson(CONSUMO, sesion);
        assertEquals("0", noviembre.at("/consumo/litros").stringValue());
        assertEquals("3", noviembre.at("/consumo/idLecturaInicial").stringValue());
        assertEquals("2026-11-01T05:00:01Z", noviembre.at("/actualizacion/ultimaLectura").stringValue());

        var estadisticas = consultarJson(ESTADISTICAS + "?meses=2", sesion);
        assertEquals(noviembre.path("consumo"), estadisticas.at("/comparacion/actual/consumo"));
        assertEquals(octubre.path("consumo"), estadisticas.at("/comparacion/anterior/consumo"));
        assertEquals("1", estadisticas.at("/comparacion/actual/duracionSegundos").stringValue());
        assertEquals("2678400", estadisticas.at("/comparacion/anterior/duracionSegundos").stringValue());
        assertEquals("-200", estadisticas.at("/comparacion/diferencia/litros").stringValue());
        assertEquals("SIN_DATOS", estadisticas.at("/serieMensual/0/consumo/estado").stringValue());
        assertEquals(octubre, estadisticas.at("/serieMensual/1"));
        assertEquals(1, estadisticas.at("/resumen/mesesCompletos").intValue());
        assertEquals(1, estadisticas.at("/resumen/mesesSinDatos").intValue());
        assertEquals("200", estadisticas.at("/resumen/total/litros").stringValue());
        assertEquals(1, llamadasAgua.get());
        assertEquals(1, llamadasIdentidad.get());

        enviar("DELETE", CONSULTA + "/sesion", null, sesion, 204);
        for (String ruta : List.of(CONSUMO, HISTORIAL, ESTADISTICAS)) {
            enviar("GET", ruta, null, sesion, 401);
        }
    }

    @Test
    void costosUsanElConsumoYLaVersionAplicableDeCadaMes() throws Exception {
        enviar("GET", COSTOS, null, null, 401);
        String sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        agua.set(CAIDA);
        identidad.set(CAIDA);
        incorporarLectura("1", "2026-10-01T05:00:00Z", 100);
        incorporarLectura("2", "2026-11-01T05:00:00Z", 12100);
        incorporarLectura("3", "2026-11-10T05:00:00Z", 32100);

        var octubre = LocalDate.parse("2026-10-01");
        var noviembre = octubre.plusMonths(1);
        var historica = new VersionTarifaria("HUAMANGA-PRUEBA", 1, "Version anterior", octubre,
            new BigDecimal("3.60"), new BigDecimal("18"), List.of(
                tramoCosto("0", "8", "1.16", "0.51"),
                tramoCosto("8", "18", "1.28", "0.56"),
                tramoCosto("18", null, "1.99", "0.89")));
        var vigente = new VersionTarifaria("HUAMANGA-PRUEBA", 2, "Version siguiente", noviembre,
            new BigDecimal("4.60"), historica.igvPorcentaje(), historica.tramos());
        tarifas.guardar(new HistorialTarifario("empresa-agua", new CodigoSuministro("000101"), List.of(
            new HistorialTarifario.Asignacion(historica, noviembre, octubre, noviembre),
            new HistorialTarifario.Asignacion(vigente, null, noviembre, null))), AHORA);

        var resultado = consultarJson(COSTOS + "?meses=2&codigoSuministro=000102", sesion);
        assertEquals("000101", resultado.path("codigoSuministro").stringValue());
        assertEquals("PEN", resultado.path("moneda").stringValue());
        assertEquals("1", resultado.path("revisionTarifaria").stringValue());
        assertEquals("2026-11", resultado.at("/actual/periodo").stringValue());
        assertEquals("20000", resultado.at("/actual/consumo/litros").stringValue());
        assertEquals(2, resultado.at("/actual/tarifa/versionTarifa").intValue());
        assertEquals("49.70", resultado.at("/actual/desglose/totalEstimado").stringValue());
        assertEquals("2.000", resultado.at("/actual/desglose/tramos/2/volumenM3").stringValue());
        var anterior = resultado.at("/anteriores/0");
        assertEquals("2026-10", anterior.path("periodo").stringValue());
        assertEquals("ESTIMADO", anterior.path("estado").stringValue());
        assertEquals("12000", anterior.at("/consumo/litros").stringValue());
        assertEquals("2", anterior.at("/consumo/idLecturaFinal").stringValue());
        assertEquals(1, anterior.at("/tarifa/versionTarifa").intValue());
        assertEquals("28.70", anterior.at("/desglose/totalEstimado").stringValue());
        assertEquals("SIN_CONSUMO_CALCULABLE", resultado.at("/anteriores/1/estado").stringValue());
        assertTrue(resultado.at("/anteriores/1/desglose").isNull());
        assertEquals(1, llamadasAgua.get());
        assertEquals(1, llamadasIdentidad.get());
        enviar("GET", COSTOS + "?meses=13", null, sesion, 400);
        enviar("DELETE", CONSULTA + "/sesion", null, sesion, 204);
        enviar("GET", COSTOS, null, sesion, 401);
    }

    @Test
    void costosIdentificanTarifasIncompatiblesYConceptosNoInformados() throws Exception {
        String sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        incorporarLectura("1", "2026-10-01T05:00:00Z", 100);
        incorporarLectura("2", "2026-11-01T05:00:00Z", 5737);
        incorporarLectura("3", "2026-11-10T05:00:00Z", 7632);

        var sinTarifa = consultarJson(COSTOS + "?meses=1", sesion);
        assertEquals("SIN_TARIFA_COMPATIBLE", sinTarifa.at("/actual/estado").stringValue());
        assertTrue(sinTarifa.at("/actual/desglose").isNull());
        assertTrue(sinTarifa.path("revisionTarifaria").isNull());

        var octubre = LocalDate.parse("2026-10-01");
        var mitad = LocalDate.parse("2026-11-15");
        var tarifa = new VersionTarifaria("DOMESTICA", 1, "Demostracion", octubre,
            new BigDecimal("5.00"), null, List.of(tramoCosto("0", null, "1.50", null)));
        tarifas.guardar(new HistorialTarifario("empresa-agua", new CodigoSuministro("000101"), List.of(
            new HistorialTarifario.Asignacion(tarifa, mitad, octubre, mitad))), AHORA);

        var parcial = consultarJson(COSTOS + "?meses=1", sesion);
        assertEquals("SIN_TARIFA_COMPATIBLE", parcial.at("/actual/estado").stringValue());
        assertTrue(parcial.at("/actual/tarifa").isNull());
        assertEquals("CONCEPTOS_INCOMPLETOS", parcial.at("/anteriores/0/estado").stringValue());
        assertEquals("13.46", parcial.at("/anteriores/0/desglose/subtotalConocido").stringValue());
        assertTrue(parcial.at("/anteriores/0/desglose/alcantarillado").isNull());
        assertTrue(parcial.at("/anteriores/0/desglose/igv").isNull());
        assertTrue(parcial.at("/anteriores/0/desglose/totalEstimado").isNull());
    }

    @Test
    void proyeccionUsaLaUltimaMedicionYAplicaLosTramosAlVolumenDelMes() throws Exception {
        enviar("GET", PROYECCION, null, null, 401);
        String sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        agua.set(CAIDA);
        identidad.set(CAIDA);
        incorporarLectura("1", "2026-11-01T05:00:00Z", 100);
        incorporarLectura("2", "2026-11-11T05:00:00Z", 4100);
        jdbc.update("INSERT INTO suministros (codigo, titular, verificado_en_utc) VALUES (?, ?, ?)",
            "000102", "Otro titular ficticio", LocalDateTime.parse("2026-11-01T00:00:00"));
        lectura("empresa-agua", "3", "000102", "2026-11-01T05:00:00", 9000);

        var noviembre = LocalDate.parse("2026-11-01");
        var tarifa = new VersionTarifaria("PROYECCION-PRUEBA", 1, "Demostracion", noviembre,
            new BigDecimal("5.00"), new BigDecimal("18"), List.of(
                tramoCosto("0", "10", "1.50", "0.50"), tramoCosto("10", null, "2.20", "0.80")));
        tarifas.guardar(new HistorialTarifario("empresa-agua", new CodigoSuministro("000101"), List.of(
            new HistorialTarifario.Asignacion(tarifa, null, noviembre, null))), AHORA);

        var resultado = consultarJson(PROYECCION + "?codigoSuministro=000102", sesion);
        assertEquals("000101", resultado.path("codigoSuministro").stringValue());
        assertEquals("America/Lima", resultado.path("zonaHoraria").stringValue());
        assertEquals("2026-11", resultado.path("periodo").stringValue());
        assertEquals(AHORA.toString(), resultado.path("calculadoEn").stringValue());
        assertEquals("PROYECTADO", resultado.path("estado").stringValue());
        assertEquals("RITMO_PROMEDIO_CONSTANTE", resultado.at("/supuestos/metodo").stringValue());
        assertEquals(86400, resultado.at("/supuestos/minimoObservadoSegundos").intValue());
        assertEquals("4000", resultado.at("/observado/litros").stringValue());
        assertEquals("2026-11-11T05:00:00Z", resultado.at("/observado/hasta").stringValue());
        assertEquals("864000", resultado.at("/proyeccion/segundosObservados").stringValue());
        assertEquals("2592000", resultado.at("/proyeccion/segundosDelMes").stringValue());
        assertEquals("12000", resultado.at("/proyeccion/litros").stringValue());
        assertEquals("12.000", resultado.at("/proyeccion/metrosCubicos").stringValue());
        assertEquals("400.000", resultado.at("/proyeccion/promedioLitrosPorDia").stringValue());
        assertEquals("ESTIMADO", resultado.at("/costoProyectado/estado").stringValue());
        assertEquals("1", resultado.at("/costoProyectado/revisionTarifaria").stringValue());
        assertEquals("2.000", resultado.at("/costoProyectado/desglose/tramos/1/volumenM3").stringValue());
        assertEquals("5.00", resultado.at("/costoProyectado/desglose/cargoFijo").stringValue());
        assertEquals("36.58", resultado.at("/costoProyectado/desglose/totalEstimado").stringValue());
        assertEquals(1, llamadasAgua.get());
        assertEquals(1, llamadasIdentidad.get());
        enviar("DELETE", CONSULTA + "/sesion", null, sesion, 204);
        enviar("GET", PROYECCION, null, sesion, 401);
    }

    @Test
    void proyeccionDistingueFaltaDeLecturasDeFaltaDeTarifaYConceptos() throws Exception {
        String sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var sinLecturas = consultarJson(PROYECCION, sesion);
        assertEquals("SIN_CONSUMO_CALCULABLE", sinLecturas.path("estado").stringValue());
        assertTrue(sinLecturas.path("proyeccion").isNull());
        assertTrue(sinLecturas.path("costoProyectado").isNull());

        incorporarLectura("1", "2026-11-01T05:00:00Z", 100);
        incorporarLectura("2", "2026-11-01T15:00:00Z", 130);
        var pocoTiempo = consultarJson(PROYECCION, sesion);
        assertEquals("TIEMPO_INSUFICIENTE", pocoTiempo.path("estado").stringValue());
        assertEquals("30", pocoTiempo.at("/observado/litros").stringValue());
        assertTrue(pocoTiempo.path("proyeccion").isNull());

        incorporarLectura("3", "2026-11-10T05:00:00Z", 1995);
        var sinTarifa = consultarJson(PROYECCION, sesion);
        assertEquals("6317", sinTarifa.at("/proyeccion/litros").stringValue());
        assertEquals("SIN_TARIFA_COMPATIBLE", sinTarifa.at("/costoProyectado/estado").stringValue());
        assertTrue(sinTarifa.at("/costoProyectado/desglose").isNull());

        var noviembre = LocalDate.parse("2026-11-01");
        var mitad = noviembre.plusDays(14);
        var tarifa = new VersionTarifaria("DOMESTICA", 1, "Demostracion", noviembre,
            new BigDecimal("5.00"), null, List.of(tramoCosto("0", null, "1.50", null)));
        var suministro = new CodigoSuministro("000101");
        tarifas.guardar(new HistorialTarifario("empresa-agua", suministro, List.of(
            new HistorialTarifario.Asignacion(tarifa, null, noviembre, mitad))), AHORA);
        var vence = consultarJson(PROYECCION, sesion);
        assertEquals("6317", vence.at("/proyeccion/litros").stringValue());
        assertEquals("SIN_TARIFA_COMPATIBLE", vence.at("/costoProyectado/estado").stringValue());

        tarifas.guardar(new HistorialTarifario("empresa-agua", suministro, List.of(
            new HistorialTarifario.Asignacion(tarifa, null, noviembre, null))), AHORA);
        var incompleto = consultarJson(PROYECCION, sesion);
        assertEquals("6317", incompleto.at("/proyeccion/litros").stringValue());
        assertEquals("CONCEPTOS_INCOMPLETOS", incompleto.at("/costoProyectado/estado").stringValue());
        assertEquals("2", incompleto.at("/costoProyectado/revisionTarifaria").stringValue());
        assertEquals("14.48", incompleto.at("/costoProyectado/desglose/subtotalConocido").stringValue());
        assertTrue(incompleto.at("/costoProyectado/desglose/totalEstimado").isNull());
    }

    @Test
    void publicacionTarifariaSeUsaEnCostosYProyeccionSinAlterarMesesAnteriores() throws Exception {
        var sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var admin = iniciarAdminTarifas();
        incorporarLectura("1", "2026-10-01T05:00:00Z", 100);
        incorporarLectura("2", "2026-11-01T05:00:00Z", 1100);
        incorporarLectura("3", "2026-11-11T05:00:00Z", 3100);
        var octubre = LocalDate.parse("2026-10-01");
        var tarifa = new VersionTarifaria("DOMESTICA", 1, "Importada", octubre, new BigDecimal("5.00"),
            null, List.of(tramoCosto("0", null, "1.50", null)));
        var suministro = new CodigoSuministro("000101");
        var historial = new HistorialTarifario("empresa-agua", suministro, List.of(
            new HistorialTarifario.Asignacion(tarifa, null, octubre, null)));
        tarifas.guardar(historial, AHORA);

        var anterior = consultarJson(GESTION_TARIFAS, admin);
        assertEquals("0", anterior.path("revisionAdministrativa").stringValue());
        assertEquals("1", anterior.at("/importada/revision").stringValue());
        enviar("PUT", GESTION_TARIFAS, solicitudTarifa(0, 1, "2026-11-01", null), admin, 200);

        var actualizacion = new HistorialTarifario("empresa-agua", suministro, List.of(
            new HistorialTarifario.Asignacion(tarifa, null, octubre, LocalDate.parse("2027-03-01"))));
        tarifas.guardar(actualizacion, AHORA.plusSeconds(1));
        var costos = consultarJson(COSTOS + "?meses=1", sesion);
        assertEquals("2", costos.path("revisionTarifaria").stringValue());
        assertEquals("1", costos.path("revisionTarifariaAdministrativa").stringValue());
        assertEquals("nivora", costos.at("/actual/tarifa/fuenteTarifaria").stringValue());
        assertEquals("10.00", costos.at("/actual/desglose/totalEstimado").stringValue());
        assertEquals("empresa-agua", costos.at("/anteriores/0/tarifa/fuenteTarifaria").stringValue());
        assertEquals("6.50", costos.at("/anteriores/0/desglose/subtotalConocido").stringValue());
        var proyeccion = consultarJson(PROYECCION, sesion);
        assertEquals("6000", proyeccion.at("/proyeccion/litros").stringValue());
        assertEquals("nivora", proyeccion.at("/costoProyectado/fuenteTarifaria").stringValue());
        assertEquals("20.00", proyeccion.at("/costoProyectado/desglose/totalEstimado").stringValue());

        enviar("PUT", GESTION_TARIFAS, solicitudTarifa(1, 2, "2026-11-15", null), admin, 200);
        assertEquals("SIN_TARIFA_COMPATIBLE",
            consultarJson(COSTOS, sesion).at("/actual/estado").stringValue());
        assertEquals("SIN_TARIFA_COMPATIBLE",
            consultarJson(PROYECCION, sesion).at("/costoProyectado/estado").stringValue());
    }

    @Test
    void publicacionTarifariaConservaLaRevisionYLosExtremosDeLaVigenciaAnterior() throws Exception {
        token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var admin = iniciarAdminTarifas();
        var primera = solicitudTarifa(0, 1, "2026-11-01", null);
        var segunda = solicitudTarifa(1, 2, "2026-12-01", "2027-01-01");
        enviar("PUT", GESTION_TARIFAS, primera, admin, 200);
        var publicada = json.readTree(enviar("PUT", GESTION_TARIFAS, segunda, admin, 200).body());
        assertEquals("admin", publicada.path("publicadoPor").stringValue());
        assertEquals("2", publicada.at("/historial/revision").stringValue());
        var vigencias = publicada.at("/historial/asignaciones");
        assertEquals(3, vigencias.size());
        assertEquals("2026-12-01", vigencias.at("/0/aplicableHasta").stringValue());
        assertEquals(2, vigencias.at("/1/versionTarifa").intValue());
        assertEquals("2027-01-01", vigencias.at("/2/aplicableDesde").stringValue());
        assertEquals(1, vigencias.at("/2/versionTarifa").intValue());
        assertTrue(vigencias.at("/2/aplicableHasta").isNull());
        var original = consultarJson(GESTION_TARIFAS + "/revisiones/1", admin);
        assertEquals(1, original.at("/historial/asignaciones").size());
        assertTrue(original.at("/historial/asignaciones/0/aplicableHasta").isNull());

        enviar("PUT", GESTION_TARIFAS, segunda, admin, 409);
        var intentoInmutable = primera.replace("\"revisionEsperada\":\"0\"", "\"revisionEsperada\":\"2\"")
            .replace("\"cargoFijo\":5.00", "\"cargoFijo\":6.00");
        enviar("PUT", GESTION_TARIFAS, intentoInmutable, admin, 409);
        assertEquals("2", consultarJson(GESTION_TARIFAS, admin).path("revisionAdministrativa").stringValue());
        enviar("GET", GESTION_TARIFAS + "/revisiones/3", null, admin, 404);
    }

    @Test
    void gestionTarifariaExigePermisoYValidaFechasTramosYPrecision() throws Exception {
        var sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var primera = solicitudTarifa(0, 1, "2026-11-01", null);
        enviar("GET", GESTION_TARIFAS, null, null, 401);
        enviar("PUT", GESTION_TARIFAS, primera, sesion, 401);
        var admin = iniciarAdminTarifas();
        enviar("GET", GESTION_TARIFAS.replace("000101", "000999"), null, admin, 404);
        enviar("PUT", GESTION_TARIFAS, primera.replace("2026-11-01", "2026-11-31"), admin, 400);
        enviar("PUT", GESTION_TARIFAS, primera.replace("\"desdeM3\":0", "\"desdeM3\":1"), admin, 400);
        enviar("PUT", GESTION_TARIFAS, primera.replace("2.00", "2.00000000000000001"), admin, 400);
        enviar("PUT", GESTION_TARIFAS, primera.replace("\"desdeM3\":0", "\"desdeM3\":0,\"desdeM3\":0"), admin, 400);
        assertEquals("0", consultarJson(GESTION_TARIFAS, admin).path("revisionAdministrativa").stringValue());
        jdbc.update("UPDATE administradores SET cambio_clave_requerido = TRUE WHERE usuario = 'admin'");
        enviar("PUT", GESTION_TARIFAS, primera, admin, 403);
    }

    @Test
    void tarifasAutomaticasDelSuministroNuevoHabilitanCostosProyeccionYComparacion() throws Exception {
        tarifasProveedor.set(respuestaTarifaria(tarifaImportada(1, "2026-10-01", null, "5.00")));
        var sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        incorporarLectura("1", "2026-10-01T05:00:00Z", 100);
        incorporarLectura("2", "2026-11-01T05:00:00Z", 1100);
        incorporarLectura("3", "2026-11-11T05:00:00Z", 3100);
        assertEquals("SIN_TARIFA_COMPATIBLE", consultarJson(COSTOS + "?meses=1", sesion).at("/actual/estado").stringValue());
        assertEquals(0, llamadasTarifas.get());

        var intento = sincronizarTarifas.ejecutarCiclo().getFirst();
        assertTrue(intento.programacionConfirmada());
        assertEquals("ACTUALIZADO", intento.estado().name());
        var costos = consultarJson(COSTOS + "?meses=1", sesion);
        assertEquals("ESTIMADO", costos.at("/actual/estado").stringValue());
        assertEquals("10.62", costos.at("/actual/desglose/totalEstimado").stringValue());
        assertEquals("8.26", costos.at("/anteriores/0/desglose/totalEstimado").stringValue());
        assertEquals("20.06", consultarJson(PROYECCION, sesion).at("/costoProyectado/desglose/totalEstimado").stringValue());
        var comparacion = consultarJson(COMPARACION, sesion);
        assertEquals("PARCIAL", comparacion.path("estado").stringValue());
        assertEquals("2.36", comparacion.path("diferenciaCostoEstimado").stringValue());
        assertTrue(sincronizarTarifas.ejecutarCiclo().isEmpty());
        assertEquals(1, llamadasTarifas.get());
    }

    @ParameterizedTest
    @ValueSource(strings = {"caida", "incompatible", "ausencia", "conflicto"})
    void tarifasAutomaticasConservanLosCostosDuranteElFalloYRecuperanUnaVersionNueva(String caso) throws Exception {
        tarifasProveedor.set(respuestaTarifaria(tarifaImportada(1, "2026-10-01", null, "5.00")));
        var sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        incorporarLectura("1", "2026-11-01T05:00:00Z", 1100);
        incorporarLectura("2", "2026-11-11T05:00:00Z", 3100);
        sincronizarTarifas.ejecutarCiclo();
        instantePrueba.set(AHORA.plusSeconds(300));
        tarifasProveedor.set(switch (caso) {
            case "caida" -> CAIDA;
            case "incompatible" -> new Respuesta(200, "application/json", "{\"asignaciones\":[]}");
            case "ausencia" -> new Respuesta(404, "application/problem+json",
                "{\"status\":404,\"title\":\"Suministro no encontrado\",\"instance\":\"/api/v1/suministros/000101/tarifas\"}");
            case "conflicto" -> respuestaTarifaria(tarifaImportada(1, "2026-10-01", null, "9.00"));
            default -> throw new AssertionError(caso);
        });
        var fallo = sincronizarTarifas.ejecutarCiclo().getFirst();
        assertEquals(switch (caso) { case "ausencia" -> "SUMINISTRO_NO_ENCONTRADO";
            case "conflicto" -> "CONFLICTO"; default -> "ERROR_FUENTE"; }, fallo.estado().name());
        assertEquals(AHORA.plusSeconds(330), fallo.proximoIntento());
        var conservado = consultarJson(COSTOS + "?meses=1", sesion);
        assertEquals("1", conservado.path("revisionTarifaria").stringValue());
        assertEquals("10.62", conservado.at("/actual/desglose/totalEstimado").stringValue());
        assertEquals(1, jdbc.queryForObject("SELECT COUNT(*) FROM tarifas_historiales", Integer.class));

        tarifasProveedor.set(respuestaTarifaria(tarifaImportada(1, "2026-10-01", "2026-11-01", "5.00"),
            tarifaImportada(2, "2026-11-01", null, "9.00")));
        instantePrueba.set(AHORA.plusSeconds(330));
        assertEquals("ACTUALIZADO", sincronizarTarifas.ejecutarCiclo().getFirst().estado().name());
        var actualizado = consultarJson(COSTOS + "?meses=1", sesion);
        assertEquals("2", actualizado.path("revisionTarifaria").stringValue());
        assertEquals("15.34", actualizado.at("/actual/desglose/totalEstimado").stringValue());
        assertEquals(2, jdbc.queryForObject("SELECT COUNT(*) FROM tarifas_historiales", Integer.class));
        assertEquals(0, jdbc.queryForObject("SELECT fallos_consecutivos FROM programacion_sincronizacion_tarifas", Integer.class));
    }

    @Test
    void elRefrescoAutomaticoConservaLaPrioridadDeLaTarifaAdministrativa() throws Exception {
        tarifasProveedor.set(respuestaTarifaria(tarifaImportada(1, "2026-10-01", null, "5.00")));
        var sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        incorporarLectura("1", "2026-11-01T05:00:00Z", 1100);
        incorporarLectura("2", "2026-11-11T05:00:00Z", 3100);
        sincronizarTarifas.ejecutarCiclo();
        var admin = iniciarAdminTarifas();
        enviar("PUT", GESTION_TARIFAS, solicitudTarifa(0, 1, "2026-11-01", null), admin, 200);
        tarifasProveedor.set(respuestaTarifaria(tarifaImportada(1, "2026-10-01", "2026-11-01", "5.00"),
            tarifaImportada(2, "2026-11-01", null, "9.00")));
        instantePrueba.set(AHORA.plusSeconds(300));
        sincronizarTarifas.ejecutarCiclo();
        var costos = consultarJson(COSTOS + "?meses=1", sesion);
        assertEquals("2", costos.path("revisionTarifaria").stringValue());
        assertEquals("1", costos.path("revisionTarifariaAdministrativa").stringValue());
        assertEquals("nivora", costos.at("/actual/tarifa/fuenteTarifaria").stringValue());
        assertEquals("10.00", costos.at("/actual/desglose/totalEstimado").stringValue());
    }

    @Test
    void tarifasImportadasYPublicadasSeAplicanAlCambiarDeMesEnLima() throws Exception {
        var suministro = new CodigoSuministro("000101");
        var noviembre = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var admin = iniciarAdminTarifas();
        incorporarLectura("1", "2026-11-01T05:00:00Z", 2100);
        incorporarLectura("2", "2026-11-11T05:00:00Z", 6100);
        tarifasProveedor.set(respuestaTarifaria(tarifaImportada(1, "2026-10-01", null, "5.00")));
        assertEquals(1L, incorporarTarifas.ejecutar(suministro).orElseThrow().revision());

        enviar("PUT", GESTION_TARIFAS, solicitudTarifa(0, 1, "2026-12-01", null), admin, 200);
        var costoNoviembre = consultarJson(COSTOS + "?meses=1", noviembre).path("actual");
        assertEquals("empresa-agua", costoNoviembre.at("/tarifa/fuenteTarifaria").stringValue());
        assertEquals("1", costoNoviembre.at("/tarifa/revisionTarifaria").stringValue());
        assertEquals("4000", costoNoviembre.at("/consumo/litros").stringValue());
        assertEquals("15.34", costoNoviembre.at("/desglose/totalEstimado").stringValue());
        var proyeccionNoviembre = consultarJson(PROYECCION, noviembre);
        assertEquals("12000", proyeccionNoviembre.at("/proyeccion/litros").stringValue());
        assertEquals("36.58", proyeccionNoviembre.at("/costoProyectado/desglose/totalEstimado").stringValue());
        enviar("DELETE", CONSULTA + "/sesion", null, noviembre, 204);
        enviar("DELETE", ADMIN + "/sesion", null, admin, 204);

        instantePrueba.set(Instant.parse("2026-12-11T13:00:00Z"));
        var diciembre = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        incorporarLectura("3", "2026-12-01T05:00:00Z", 12100);
        incorporarLectura("4", "2026-12-11T05:00:00Z", 14100);
        tarifasProveedor.set(respuestaTarifaria(
            tarifaImportada(1, "2026-10-01", "2026-12-01", "5.00"),
            tarifaImportada(2, "2026-12-01", null, "9.00")));
        assertEquals(2L, incorporarTarifas.ejecutar(suministro).orElseThrow().revision());
        tarifasProveedor.set(CAIDA);
        assertThrows(IllegalStateException.class, () -> incorporarTarifas.ejecutar(suministro));
        agua.set(CAIDA);
        identidad.set(CAIDA);

        var costos = consultarJson(COSTOS + "?meses=1", diciembre);
        assertEquals("2", costos.path("revisionTarifaria").stringValue());
        assertEquals("1", costos.path("revisionTarifariaAdministrativa").stringValue());
        var cerrado = costos.at("/anteriores/0");
        assertEquals("2026-11", cerrado.path("periodo").stringValue());
        assertEquals("2026-12-01T05:00:00Z", cerrado.path("finMesExclusivo").stringValue());
        assertEquals("3", cerrado.at("/consumo/idLecturaFinal").stringValue());
        assertEquals("10000", cerrado.at("/consumo/litros").stringValue());
        assertEquals("empresa-agua", cerrado.at("/tarifa/fuenteTarifaria").stringValue());
        assertEquals(1, cerrado.at("/tarifa/versionTarifa").intValue());
        assertEquals("29.50", cerrado.at("/desglose/totalEstimado").stringValue());

        var actual = costos.path("actual");
        assertEquals("2026-12", actual.path("periodo").stringValue());
        assertEquals("3", actual.at("/consumo/idLecturaInicial").stringValue());
        assertEquals("4", actual.at("/consumo/idLecturaFinal").stringValue());
        assertEquals("2000", actual.at("/consumo/litros").stringValue());
        assertEquals("nivora", actual.at("/tarifa/fuenteTarifaria").stringValue());
        assertEquals("1", actual.at("/tarifa/revisionTarifaria").stringValue());
        assertEquals("10.00", actual.at("/desglose/totalEstimado").stringValue());

        var proyeccion = consultarJson(PROYECCION, diciembre);
        assertEquals(instantePrueba.get().toString(), proyeccion.path("calculadoEn").stringValue());
        assertEquals("2026-12-11T05:00:00Z", proyeccion.at("/observado/hasta").stringValue());
        assertEquals("RITMO_PROMEDIO_CONSTANTE", proyeccion.at("/supuestos/metodo").stringValue());
        assertEquals("6200", proyeccion.at("/proyeccion/litros").stringValue());
        assertEquals("nivora", proyeccion.at("/costoProyectado/fuenteTarifaria").stringValue());
        assertEquals("1", proyeccion.at("/costoProyectado/revisionTarifaria").stringValue());
        assertEquals("20.50", proyeccion.at("/costoProyectado/desglose/totalEstimado").stringValue());
        assertEquals(3, llamadasTarifas.get());
        assertEquals(2, llamadasAgua.get());
        assertEquals(2, llamadasIdentidad.get());
        enviar("DELETE", CONSULTA + "/sesion", null, diciembre, 204);
    }

    private static Respuesta respuestaTarifaria(String... asignaciones) {
        var cuerpo = """
            {"fuente":"empresa-agua","codigoSuministro":"000101","moneda":"PEN","zonaFechas":"America/Lima",
             "asignaciones":[%s]}
            """.formatted(String.join(",", asignaciones));
        return new Respuesta(200, "application/json", cuerpo);
    }

    private static String tarifaImportada(int version, String desde, String hasta, String cargo) {
        var fin = hasta == null ? "null" : "\"" + hasta + "\"";
        return """
            {"codigoTarifa":"DOMESTICA","versionTarifa":%d,"nombreTarifa":"Tarifa importada",
             "vigenteDesde":"%s","vigenteHasta":%s,"asignadaDesde":"%s","asignadaHasta":null,
             "aplicableDesde":"%s","aplicableHasta":%s,"cargoFijo":%s,"igvPorcentaje":18,
             "tramos":[{"desdeM3":0,"hastaM3":10,"precioPorM3":1.50,"precioAlcantarilladoPorM3":0.50},
                       {"desdeM3":10,"hastaM3":null,"precioPorM3":2.20,"precioAlcantarilladoPorM3":0.80}]}
            """.formatted(version, desde, fin, desde, desde, fin, cargo);
    }

    @Test
    void consultaLosRecibosPropiosEnOrdenYPaginaAunqueLaFuenteEsteCaida() throws Exception {
        var sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var propio = new CodigoSuministro("000101");
        var ajeno = new CodigoSuministro("000102");
        jdbc.update("INSERT INTO suministros (codigo, titular, verificado_en_utc) VALUES (?, ?, ?)",
            ajeno.valor(), "Otra persona ficticia", LocalDateTime.parse("2026-11-01T00:00:00"));
        var octubre = recibo("REC-101-10", YearMonth.of(2026, 10));
        var septiembre = recibo("REC-101-09", YearMonth.of(2026, 9));
        recibos.guardar(new RecibosEmitidos(propio, List.of(octubre, septiembre)), AHORA);
        recibos.guardar(new RecibosEmitidos(ajeno, List.of(recibo("REC-102-10", YearMonth.of(2026, 10)))), AHORA);
        agua.set(CAIDA);
        identidad.set(CAIDA);

        var primera = consultarJson(RECIBOS + "?limite=1&codigoSuministro=000102", sesion);
        assertEquals("000101", primera.path("codigoSuministro").stringValue());
        assertEquals("PEN", primera.path("moneda").stringValue());
        assertEquals("America/Lima", primera.path("zonaFechas").stringValue());
        assertEquals(1, primera.path("recibos").size());
        var ultimo = primera.at("/recibos/0");
        assertEquals("REC-101-10", ultimo.path("numeroRecibo").stringValue());
        assertEquals("2026-10", ultimo.path("periodo").stringValue());
        assertEquals("5637.125", ultimo.path("consumoLitros").stringValue());
        assertEquals("13.46", ultimo.path("importeTotal").stringValue());
        assertEquals("2026-11-01", ultimo.path("fechaDisponibilidad").stringValue());
        assertEquals("2026-11-08", ultimo.path("fechaVencimiento").stringValue());
        assertEquals("DOMESTICA", ultimo.path("codigoTarifa").stringValue());
        assertEquals(1, ultimo.path("versionTarifa").intValue());
        assertEquals(AHORA.toString(), ultimo.path("recibidoEn").stringValue());
        assertTrue(primera.path("hayMas").booleanValue());
        assertEquals("2026-10", primera.path("siguienteAntesDe").stringValue());

        var anterior = consultarJson(RECIBOS + "?limite=1&antesDe=2026-10", sesion);
        assertEquals("REC-101-09", anterior.at("/recibos/0/numeroRecibo").stringValue());
        assertFalse(anterior.path("hayMas").booleanValue());
        assertTrue(anterior.path("siguienteAntesDe").isNull());
        assertTrue(consultarJson(RECIBOS + "?antesDe=2026-09", sesion).path("recibos").isEmpty());
        var completos = consultarJson(RECIBOS, sesion).path("recibos");
        assertEquals(2, completos.size());
        assertEquals(ultimo, completos.get(0));
        assertEquals(1, llamadasAgua.get());
        assertEquals(1, llamadasIdentidad.get());
    }

    @Test
    void consultaRecibosExigeSesionDeConsultaVigenteYDevuelveListaVacia() throws Exception {
        enviar("GET", RECIBOS, null, null, 401);
        enviar("GET", RECIBOS, null, iniciarAdminTarifas(), 401);
        var sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var resultado = consultarJson(RECIBOS, sesion);
        assertTrue(resultado.path("recibos").isArray());
        assertTrue(resultado.path("recibos").isEmpty());
        assertFalse(resultado.path("hayMas").booleanValue());
        assertTrue(resultado.path("siguienteAntesDe").isNull());
        enviar("DELETE", CONSULTA + "/sesion", null, sesion, 204);
        enviar("GET", RECIBOS, null, sesion, 401);
    }

    @ParameterizedTest
    @ValueSource(strings = {"limite=0", "limite=61", "limite=abc", "antesDe=2026-13", "antesDe=2026-10-01"})
    void consultaRecibosRechazaParametrosInvalidos(String parametro) throws Exception {
        var sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var respuesta = enviar("GET", RECIBOS + "?" + parametro, null, sesion, 400);
        assertEquals("Parametros invalidos", json.readTree(respuesta.body()).path("title").stringValue());
    }

    @Test
    void consultaRecibosInformaElFalloDelAlmacenamientoLocal() throws Exception {
        var sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        jdbc.execute("DROP TABLE avisos_recibo");
        jdbc.execute("DROP TABLE recibos");
        var respuesta = enviar("GET", RECIBOS, null, sesion, 503);
        assertEquals("Recibos no disponibles", json.readTree(respuesta.body()).path("title").stringValue());
    }

    @ParameterizedTest
    @ValueSource(booleans = {false, true})
    void consultasYBandejaContinuanDuranteFallosDePushYDeLaEmpresa(boolean empresaCaida) throws Exception {
        var sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        prepararAvisosWebPush(sesion);
        var rutas = List.of(CONSUMO, COSTOS, COMPARACION, PROYECCION, HISTORIAL, ESTADISTICAS, RECIBOS, NOTIFICACIONES);
        var antes = new ArrayList<JsonNode>();
        for (String ruta : rutas) {
            antes.add(consultarJson(ruta, sesion));
        }
        if (empresaCaida) {
            agua.set(CAIDA);
            identidad.set(CAIDA);
            recibosProveedor.set(CAIDA);
        }

        var reloj = new RelojPrueba(ZoneOffset.UTC);
        new DespacharWebPush(colaWebPush, emisorPrueba, reloj).ejecutar();
        assertEquals(2, emisorPrueba.envios.size());
        assertEquals(Set.of(Notificacion.Tipo.ALERTA_CONSUMO, Notificacion.Tipo.RECIBO_DISPONIBLE),
            emisorPrueba.envios.stream().map(Notificacion.Clave::tipo).collect(java.util.stream.Collectors.toSet()));
        assertEquals(List.of(1, 1), jdbc.queryForList("SELECT intentos FROM entregas_web_push", Integer.class));
        assertEquals(2, jdbc.queryForObject("SELECT COUNT(*) FROM entregas_web_push WHERE estado = 'PENDIENTE'",
            Integer.class));
        for (int i = 0; i < rutas.size(); i++) {
            assertEquals(antes.get(i), consultarJson(rutas.get(i), sesion), rutas.get(i));
        }
        assertEquals(1, llamadasAgua.get());
        assertEquals(1, llamadasIdentidad.get());
        assertEquals(0, llamadasRecibos.get());
        assertEquals(0, llamadasTarifas.get());

        // Una nueva instancia recupera de JDBC el calendario y las entregas pendientes.
        var colaReiniciada = new RepositorioWebPushJdbc(jdbc, transacciones);
        var nuevoDespachador = new DespacharWebPush(colaReiniciada, emisorPrueba, reloj);
        instantePrueba.set(AHORA.plusSeconds(89));
        nuevoDespachador.ejecutar();
        assertEquals(2, emisorPrueba.envios.size());
        instantePrueba.set(AHORA.plusSeconds(90));
        emisorPrueba.respuesta = new EmisorWebPush.Respuesta(EmisorWebPush.Resultado.ACEPTADA, null);
        nuevoDespachador.ejecutar();
        nuevoDespachador.ejecutar();
        assertEquals(4, emisorPrueba.envios.size());
        assertEquals(List.of(2, 2), jdbc.queryForList("SELECT intentos FROM entregas_web_push", Integer.class));
        assertEquals(2, jdbc.queryForObject("SELECT COUNT(*) FROM entregas_web_push WHERE estado = 'ACEPTADA'",
            Integer.class));
        assertEquals(antes.get(rutas.indexOf(RECIBOS)), consultarJson(RECIBOS, sesion));
        assertEquals(antes.get(rutas.indexOf(NOTIFICACIONES)), consultarJson(NOTIFICACIONES, sesion));
        var actual = consultarJson(CONSUMO, sesion);
        assertEquals(antes.getFirst().path("consumo"), actual.path("consumo"));
        assertEquals("2200", actual.at("/consumo/litros").stringValue());
    }

    @Test
    void desactivarUnDispositivoDetieneLosReintentosYConservaLaBandeja() throws Exception {
        var sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        prepararAvisosWebPush(sesion);
        var bandeja = consultarJson(NOTIFICACIONES, sesion);
        var recibo = consultarJson(RECIBOS, sesion);
        var reloj = new RelojPrueba(ZoneOffset.UTC);
        new DespacharWebPush(colaWebPush, emisorPrueba, reloj).ejecutar();
        assertEquals(2, emisorPrueba.envios.size());
        instantePrueba.set(AHORA.plusSeconds(1));
        enviar("PUT", DISPOSITIVO, "{\"permiso\":\"CONCEDIDO\",\"habilitadas\":false}", sesion, 200);

        instantePrueba.set(AHORA.plusSeconds(90));
        emisorPrueba.respuesta = new EmisorWebPush.Respuesta(EmisorWebPush.Resultado.ACEPTADA, null);
        new DespacharWebPush(new RepositorioWebPushJdbc(jdbc, transacciones), emisorPrueba, reloj).ejecutar();
        assertEquals(2, emisorPrueba.envios.size());
        assertEquals(2, jdbc.queryForObject("SELECT COUNT(*) FROM entregas_web_push", Integer.class));
        enviar("DELETE", DISPOSITIVO + "/suscripcion", null, sesion, 204);
        assertEquals(0, jdbc.queryForObject("SELECT COUNT(*) FROM entregas_web_push", Integer.class));
        assertEquals(0, jdbc.queryForObject("SELECT COUNT(*) FROM suscripciones_web_push", Integer.class));
        assertEquals(bandeja, consultarJson(NOTIFICACIONES, sesion));
        assertEquals(recibo, consultarJson(RECIBOS, sesion));
    }

    private void prepararAvisosWebPush(String sesion) throws Exception {
        enviar("PUT", DISPOSITIVO, "{\"permiso\":\"CONCEDIDO\",\"habilitadas\":true}", sesion, 200);
        var generador = KeyPairGenerator.getInstance("EC");
        generador.initialize(new ECGenParameterSpec("secp256r1"));
        var punto = ((ECPublicKey) generador.generateKeyPair().getPublic()).getW();
        var publica = Base64.getUrlEncoder().withoutPadding().encodeToString(HexFormat.of()
            .parseHex("04%064x%064x".formatted(punto.getAffineX(), punto.getAffineY())));
        var suscripcion = json.createObjectNode();
        suscripcion.put("endpoint", "https://fcm.googleapis.com/fcm/send/prueba-integrada");
        suscripcion.putObject("keys").put("p256dh", publica)
            .put("auth", Base64.getUrlEncoder().withoutPadding().encodeToString(new byte[16]));
        enviar("PUT", DISPOSITIVO + "/suscripcion", json.writeValueAsString(suscripcion), sesion, 204);
        incorporarLectura("1", "2026-10-01T05:00:00Z", 100);
        incorporarLectura("2", "2026-11-01T05:00:00Z", 2100);
        incorporarLectura("3", "2026-11-11T05:00:00Z", 4300);
        var suministro = new CodigoSuministro("000101");
        assertEquals(EvaluarAlertaConsumo.Estado.GENERADA, evaluarAlertaConsumo.ejecutar(suministro).estado());
        recibos.guardar(new RecibosEmitidos(suministro, List.of(recibo("REC-101-10", YearMonth.of(2026, 10)))), AHORA);
        assertEquals(1, generarAvisosRecibo.ejecutar());
        assertEquals(2, consultarJson(NOTIFICACIONES, sesion).path("notificaciones").size());
    }

    @Test
    void flujoAdministrativoRecuperaLecturasYRecibosConCalendarioPublicado() throws Exception {
        var administrador = iniciarAdminTarifas();
        var regla = json.readTree(enviar("PUT", PERIODOS, reglaPeriodo(0, "2026-12", 5), administrador, 200).body());
        assertEquals("1", regla.path("revision").stringValue());
        assertEquals("admin", regla.path("publicadaPor").stringValue());

        var diaDePrueba = Instant.parse("2026-12-02T13:00:00Z");
        instantePrueba.set(diaDePrueba);
        enviar("GET", PERIODOS, null, administrador, 401);
        var admin = autenticarAdmin();
        var consulta = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var calendario = consultarJson(PERIODOS, admin);
        assertEquals("1", calendario.path("revision").stringValue());
        assertEquals("2026-11", calendario.at("/actual/periodo").stringValue());
        assertEquals("2026-12-05T05:00:00Z", calendario.at("/actual/finMesExclusivo").stringValue());
        assertEquals("000101", consultarJson(REGISTROS, admin).at("/suministros/0/codigoSuministro").stringValue());
        var accesos = enviar("GET", ACCESOS, null, admin, 200);
        assertEquals(DNI, json.readTree(accesos.body()).at("/accesos/0/dni").stringValue());
        assertFalse(accesos.body().contains(consulta));

        var reloj = new RelojPrueba(ZoneOffset.UTC);
        var lecturas = new SincronizarLecturas("empresa-agua", programacionLecturas,
            codigo -> recuperarLecturas.ejecutar(codigo, 1, 2),
            new PoliticaSincronizacion(1, 1, 2, Duration.ofSeconds(60), Duration.ofSeconds(300),
                Duration.ofSeconds(1), Duration.ofSeconds(30), Duration.ofSeconds(1800)), reloj);
        var sincronizarRecibos = new SincronizarRecibos(programacionRecibos, incorporarRecibos,
            new SincronizarRecibos.Politica(1, 60, Duration.ofSeconds(60),
                Duration.ofSeconds(300), Duration.ofSeconds(30), Duration.ofSeconds(1800)), reloj);
        var emitidos = new Respuesta(200, "application/json", """
            {"codigoSuministro":"000101","moneda":"PEN","recibos":[
              {"numeroRecibo":"EA-202611-000101","periodo":"2026-11-01","consumoLitros":5637,
               "cargoFijo":5.00,"importeConsumo":8.46,"importeTotal":13.46,
               "fechaDisponibilidad":"2026-12-01","fechaVencimiento":"2026-12-08","codigoTarifa":"DOMESTICA","versionTarifa":1}
            ]}
            """);
        recibosProveedor.set(emitidos);
        assertEquals(new RepositorioRecibos.Incorporacion(1, 0),
            incorporarRecibos.ejecutar(new CodigoSuministro("000101"), 60).orElseThrow());
        recibosProveedor.set(CAIDA);
        agua.set(CAIDA);
        identidad.set(CAIDA);

        var falloLecturas = lecturas.ejecutarCiclo().getFirst();
        var falloRecibos = sincronizarRecibos.ejecutarCiclo().getFirst();
        assertEquals(EstadoSincronizacion.ERROR_FUENTE, falloLecturas.estado());
        assertEquals(RepositorioSincronizacionRecibos.Estado.ERROR_FUENTE, falloRecibos.estado());
        var lecturasDuranteCaida = consultarJson(SUPERVISION, admin);
        assertEquals(1, lecturasDuranteCaida.at("/almacenamiento/lecturasGuardadas").intValue());
        assertEquals("1", lecturasDuranteCaida.at("/recuperacion/cursorConfirmado").stringValue());
        assertEquals("ERROR_FUENTE", consultarJson(SUPERVISION_RECIBOS, admin).at("/programacion/ultimoResultado").stringValue());
        var abiertas = consultarJson(INCIDENCIAS, admin).path("incidencias");
        assertEquals(2, abiertas.size());
        assertTrue(abiertas.valueStream().allMatch(i -> "ABIERTA".equals(i.path("estado").stringValue())));
        var reciboDuranteCaida = consultarJson(RECIBOS, consulta).at("/recibos/0");
        assertEquals("13.46", reciboDuranteCaida.path("importeTotal").stringValue());
        assertEquals("2026-12-01T05:00:00Z", reciboDuranteCaida.at("/periodoFacturado/finExclusivo").stringValue());
        assertEquals("2026-12-05T05:00:00Z", reciboDuranteCaida.at("/periodoAnalisis/finExclusivo").stringValue());
        assertFalse(reciboDuranteCaida.path("coincideConPeriodoAnalisis").booleanValue());
        enviar("POST", SUPERVISION + "/reintentos", null, consulta, 401);
        enviar("POST", SUPERVISION_RECIBOS + "/reintentos", null, consulta, 401);
        assertTrue(lecturas.ejecutarCiclo().isEmpty());
        assertTrue(sincronizarRecibos.ejecutarCiclo().isEmpty());

        var reintento = diaDePrueba.plusSeconds(5);
        instantePrueba.set(reintento);
        enviar("POST", SUPERVISION + "/reintentos", null, admin, 202);
        enviar("POST", SUPERVISION_RECIBOS + "/reintentos", null, admin, 202);
        paginaLecturasPendiente.set(new Respuesta(200, "application/json", """
            {"fuente":"empresa-agua","codigoSuministro":"000101","tipoMedicion":"ACUMULADA","unidad":"L",
             "lecturas":[{"idLectura":"2","idMedidor":"1","fechaMedicion":"2026-12-02T05:00:00Z","valorLitros":500}],
             "hayMas":false,"siguienteDespuesDe":"2"}
            """));
        recibosProveedor.set(emitidos);
        var lecturaRecuperada = lecturas.ejecutarCiclo().getFirst();
        assertEquals(EstadoSincronizacion.RECORRIDO_COMPLETO, lecturaRecuperada.estado());
        assertEquals(new ResultadoIncorporacion(1, 0, 0), lecturaRecuperada.recuperacion().incorporacion());
        assertEquals(new RepositorioRecibos.Incorporacion(0, 1), sincronizarRecibos.ejecutarCiclo().getFirst().incorporacion());
        assertEquals(List.of("0", "1", "1"), consultasPaginasLecturas);
        var supervision = consultarJson(SUPERVISION, admin);
        assertEquals("2", supervision.at("/recuperacion/cursorConfirmado").stringValue());
        assertEquals(2, supervision.at("/almacenamiento/lecturasGuardadas").intValue());
        assertEquals(reintento.toString(), supervision.at("/programacion/ultimoExito").stringValue());
        var cerradas = consultarJson(INCIDENCIAS, admin).path("incidencias");
        assertEquals(2, cerradas.size());
        assertTrue(cerradas.valueStream().allMatch(i -> "RESUELTA".equals(i.path("estado").stringValue())
            && reintento.toString().equals(i.path("ultimaResolucion").stringValue())));
        assertEquals(reciboDuranteCaida, consultarJson(RECIBOS, consulta).at("/recibos/0"));

        enviar("DELETE", ADMIN + "/sesion", null, admin, 204);
        enviar("GET", ACCESOS, null, admin, 401);
        enviar("POST", SUPERVISION_RECIBOS + "/reintentos", null, admin, 401);
        var consumo = consultarJson(CONSUMO, consulta);
        assertEquals("2026-11", consumo.path("periodo").stringValue());
        assertEquals("400", consumo.at("/consumo/litros").stringValue());
        assertEquals(1, llamadasAgua.get());
        assertEquals(1, llamadasIdentidad.get());
    }

    @Test
    void publicaPeriodosFuturosYConservaLasRevisiones() throws Exception {
        enviar("GET", PERIODOS, null, null, 401);
        var consulta = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        enviar("PUT", PERIODOS, reglaPeriodo(0, "2026-12", 5), consulta, 401);
        var admin = iniciarAdminTarifas();
        var vacio = consultarJson(PERIODOS, admin);
        assertEquals("0", vacio.path("revision").stringValue());
        assertEquals(1, vacio.path("diaInicioPredeterminado").intValue());
        assertTrue(vacio.path("reglas").isEmpty());
        assertEquals("2026-11-01T05:00:00Z", vacio.at("/actual/inicioMes").stringValue());

        enviar("PUT", PERIODOS, reglaPeriodo(0, "2026-11", 5), admin, 400);
        enviar("PUT", PERIODOS, reglaPeriodo(0, "2026-12", 32), admin, 400);
        enviar("PUT", PERIODOS, reglaPeriodo(0, "2026-13", 5), admin, 400);
        var publicada = enviar("PUT", PERIODOS, reglaPeriodo(0, "2026-12", 5), admin, 200);
        assertEquals("no-store", publicada.headers().firstValue("Cache-Control").orElseThrow());
        assertEquals("admin", json.readTree(publicada.body()).path("publicadaPor").stringValue());
        enviar("PUT", PERIODOS, reglaPeriodo(0, "2026-12", 10), admin, 409);
        enviar("PUT", PERIODOS, reglaPeriodo(1, "2026-12", 6), admin, 200);
        var vista = consultarJson(PERIODOS, admin);
        assertEquals("2", vista.path("revision").stringValue());
        assertEquals(1, vista.path("reglas").size());
        assertEquals(6, vista.at("/reglas/0/diaInicio").intValue());
        assertEquals("2026-12-06T05:00:00Z", vista.at("/actual/finMesExclusivo").stringValue());
        assertEquals(List.of(5, 6), jdbc.queryForList("""
            SELECT dia_inicio FROM publicaciones_periodos_mensuales ORDER BY revision
            """, Integer.class));
        jdbc.update("UPDATE administradores SET cambio_clave_requerido = TRUE WHERE usuario = 'admin'");
        enviar("GET", PERIODOS, null, admin, 403);
        enviar("PUT", PERIODOS, reglaPeriodo(2, "2027-01", 1), admin, 403);
    }

    @Test
    void elCorteConfiguradoSeAplicaAlConsumoEIdentificaLosRecibosConRangosDistintos() throws Exception {
        var admin = iniciarAdminTarifas();
        enviar("PUT", PERIODOS, reglaPeriodo(0, "2026-12", 5), admin, 200);
        enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201);
        lectura("empresa-agua", "1", "000101", "2026-11-01T05:00:00", 100);
        lectura("empresa-agua", "2", "000101", "2026-12-05T05:00:00", 500);
        lectura("empresa-agua", "3", "000101", "2026-12-06T05:00:00", 700);
        instantePrueba.set(Instant.parse("2026-12-05T04:59:59.999999Z"));
        var antes = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        assertEquals("2026-11", consultarJson(CONSUMO, antes).path("periodo").stringValue());
        enviar("GET", HISTORIAL + "?meses=1&hasta=2026-11", null, antes, 400);

        instantePrueba.set(Instant.parse("2026-12-05T05:00:00Z"));
        assertEquals("2026-12", consultarJson(CONSUMO, antes).path("periodo").stringValue());
        var historial = consultarJson(HISTORIAL + "?meses=2", antes);
        assertEquals("2026-12-05T05:00:00Z", historial.at("/periodos/0/finMesExclusivo").stringValue());
        assertEquals("400", historial.at("/periodos/0/consumo/litros").stringValue());
        assertEquals("2026-11-01T05:00:00Z", historial.at("/periodos/1/finMesExclusivo").stringValue());

        instantePrueba.set(Instant.parse("2026-12-06T05:10:00Z"));
        var sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var actual = consultarJson(CONSUMO, sesion);
        assertEquals("2026-12-05T05:00:00Z", actual.path("inicioMes").stringValue());
        assertEquals("2027-01-05T05:00:00Z", actual.path("finMesExclusivo").stringValue());
        assertEquals("200", actual.at("/consumo/litros").stringValue());
        var comparacion = consultarJson(ESTADISTICAS + "?meses=1", sesion).path("comparacion");
        assertEquals("200", comparacion.at("/actual/consumo/litros").stringValue());
        assertEquals("400", comparacion.at("/anterior/consumo/litros").stringValue());
        assertEquals("2026-12-05T05:00:00Z",
            consultarJson(COSTOS + "?meses=1", sesion).at("/actual/inicioMes").stringValue());
        assertEquals("2027-01-05T05:00:00Z", consultarJson(PROYECCION, sesion).path("finMesExclusivo").stringValue());

        var suministro = new CodigoSuministro("000101");
        recibos.guardar(new RecibosEmitidos(suministro, List.of(recibo("REC-101-11", YearMonth.of(2026, 11)))),
            instantePrueba.get());
        var guardado = consultarJson(RECIBOS, sesion).at("/recibos/0");
        assertEquals("2026-11", guardado.path("periodo").stringValue());
        assertEquals("13.46", guardado.path("importeTotal").stringValue());
        assertEquals("2026-12-01T05:00:00Z", guardado.at("/periodoFacturado/finExclusivo").stringValue());
        assertEquals("2026-12-05T05:00:00Z", guardado.at("/periodoAnalisis/finExclusivo").stringValue());
        assertFalse(guardado.path("coincideConPeriodoAnalisis").booleanValue());
    }

    @Test
    void calendarioNoDisponibleDevuelve503EnGestionYConsultas() throws Exception {
        var sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var admin = iniciarAdminTarifas();
        jdbc.execute("DROP TABLE publicaciones_periodos_mensuales");
        enviar("GET", PERIODOS, null, admin, 503);
        enviar("PUT", PERIODOS, reglaPeriodo(0, "2026-12", 5), admin, 503);
        enviar("GET", CONSUMO, null, sesion, 503);
        enviar("GET", RECIBOS, null, sesion, 503);
    }

    private static String reglaPeriodo(long revision, String desde, int dia) {
        return """
            {"revisionEsperada":"%d","desde":"%s","diaInicio":%d}
            """.formatted(revision, desde, dia);
    }

    @Test
    void reintentoRequierePermisoYValidaElSuministroYElProceso() throws Exception {
        String ruta = SUPERVISION_RECIBOS + "/reintentos";
        enviar("POST", ruta, null, null, 401);
        var consulta = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        enviar("POST", ruta, null, consulta, 401);
        var admin = iniciarAdminTarifas();
        enviar("POST", "/api/v1/supervision/suministros/000999/recibos/reintentos", null, admin, 404);
        enviar("POST", "/api/v1/supervision/suministros/000101/tarifas/reintentos", null, admin, 400);
        enviar("POST", "/api/v1/supervision/suministros/abc/recibos/reintentos", null, admin, 400);
        jdbc.execute("DROP TABLE programacion_sincronizacion_recibos");
        enviar("POST", ruta, null, admin, 503);
        jdbc.update("UPDATE administradores SET cambio_clave_requerido = TRUE WHERE usuario = 'admin'");
        enviar("POST", ruta, null, admin, 403);
    }

    @Test
    void reintentoDeRecibosAdelantaSoloSuCalendarioYConservaElUltimoResultado() throws Exception {
        enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201);
        var admin = iniciarAdminTarifas();
        jdbc.update("INSERT INTO suministros VALUES ('000102', 'Otro suministro', '2026-11-11 13:00:00')");
        jdbc.update("""
            INSERT INTO programacion_sincronizacion_recibos
                (fuente, codigo_suministro, proximo_intento_utc, fallos_consecutivos, ultimo_resultado)
            VALUES ('empresa-agua', '000101', '2026-11-11 13:05:00', 2, 'ERROR_FUENTE'),
                   ('empresa-agua', '000102', '2026-11-11 13:10:00', 1, 'ERROR_FUENTE')
            """);
        var ruta = SUPERVISION_RECIBOS + "/reintentos";
        var aceptada = enviar("POST", ruta, null, admin, 202);
        assertEquals(SUPERVISION_RECIBOS, aceptada.headers().firstValue("Location").orElseThrow());
        assertEquals("no-store", aceptada.headers().firstValue("Cache-Control").orElseThrow());
        var datos = json.readTree(aceptada.body());
        assertEquals("000101", datos.path("codigoSuministro").stringValue());
        assertEquals("RECIBOS", datos.path("proceso").stringValue());
        assertEquals("PROGRAMADO", datos.path("estado").stringValue());
        assertEquals(AHORA.toString(), datos.path("proximoIntento").stringValue());

        instantePrueba.set(AHORA.plusSeconds(10));
        var repetida = enviar("POST", ruta, null, admin, 202);
        assertEquals(datos, json.readTree(repetida.body()));
        var calendario = consultarJson(SUPERVISION_RECIBOS, admin).path("programacion");
        assertEquals("ERROR_FUENTE", calendario.path("ultimoResultado").stringValue());
        assertEquals(2, calendario.path("fallosConsecutivos").intValue());
        assertEquals(AHORA.toString(), calendario.path("proximoIntento").stringValue());
        var otro = consultarJson("/api/v1/supervision/suministros/000102/recibos", admin);
        assertEquals("2026-11-11T13:10:00Z", otro.at("/programacion/proximoIntento").stringValue());
        assertEquals(0, llamadasRecibos.get());
    }

    @Test
    void reintentoDeLecturasRespetaElBloqueoYLaReservaDelTrabajador() throws Exception {
        enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201);
        var admin = iniciarAdminTarifas();
        jdbc.update("""
            INSERT INTO progreso_recuperacion_lecturas
                (fuente, codigo_suministro, cursor_confirmado, revision, estado, actualizado_en_utc)
            VALUES ('empresa-agua', '000101', '0', 1, 'BLOQUEADO', '2026-11-11 13:00:00')
            """);
        var ruta = SUPERVISION + "/reintentos";
        var bloqueada = enviar("POST", ruta, null, admin, 409);
        assertEquals("Recorrido de lecturas bloqueado", json.readTree(bloqueada.body()).path("title").stringValue());
        assertEquals(0, jdbc.queryForObject("SELECT COUNT(*) FROM programacion_sincronizacion_lecturas",
            Integer.class));
        jdbc.update("UPDATE progreso_recuperacion_lecturas SET estado = 'PENDIENTE'");
        var aceptada = enviar("POST", ruta, null, admin, 202);
        assertEquals("LECTURAS", json.readTree(aceptada.body()).path("proceso").stringValue());
        assertEquals("PENDIENTE", jdbc.queryForObject("SELECT estado FROM progreso_recuperacion_lecturas", String.class));

        var reserva = programacionLecturas.reservar("empresa-agua", AHORA, AHORA, Duration.ofSeconds(60)).orElseThrow();
        var enCurso = enviar("POST", ruta, null, admin, 409);
        assertEquals("Sincronizacion en curso", json.readTree(enCurso.body()).path("title").stringValue());
        assertTrue(programacionLecturas.reservar("empresa-agua", AHORA, AHORA, Duration.ofSeconds(60)).isEmpty());
        instantePrueba.set(reserva.venceEn());
        enviar("POST", ruta, null, admin, 202);
        assertTrue(programacionLecturas.reservar("empresa-agua", reserva.venceEn(), reserva.venceEn(),
            Duration.ofSeconds(60)).isPresent());
    }

    @Test
    void incidenciasConservaEmpatesAlPaginarYAislaCadaSuministro() throws Exception {
        enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201);
        var admin = iniciarAdminTarifas();
        jdbc.update("INSERT INTO suministros VALUES ('000102', 'Otro suministro', '2026-11-11 13:00:00')");
        jdbc.update("""
            INSERT INTO incidencias_lecturas (fuente, id_lectura, codigo_suministro, motivo, datos_recibidos,
                huella, primera_recepcion_utc, ultima_recepcion_utc, repeticiones)
            VALUES ('empresa-agua', '41', '000101', 'ID_EN_CONFLICTO', 'otro-payload-ficticio', ?,
                    '2026-11-11 12:59:59', '2026-11-11 13:00:00', 1),
                   ('empresa-agua', '42', '000101', 'ID_EN_CONFLICTO', 'payload-ficticio', ?,
                    '2026-11-11 13:00:00', '2026-11-11 13:10:00', 2)
            """, "0".repeat(64), "1".repeat(64));
        jdbc.update("""
            INSERT INTO incidencias_recuperacion_lecturas
                (fuente, codigo_suministro, tipo, primera_recepcion_utc, ultima_recepcion_utc)
            VALUES ('empresa-agua', '000101', 'SUMINISTRO_NO_ENCONTRADO', '2026-11-11 13:00:00', '2026-11-11 13:01:00'),
                   ('empresa-agua', '000101', 'ERROR_FUENTE', '2026-11-11 13:00:00', '2026-11-11 13:02:00'),
                   ('empresa-agua', '000102', 'ERROR_FUENTE', '2026-11-11 13:00:00', '2026-11-11 13:02:00')
            """);
        jdbc.update("""
            UPDATE incidencias_recuperacion_lecturas SET abierta = FALSE, ultima_resolucion_utc = '2026-11-11 13:03:00'
            WHERE codigo_suministro = '000101' AND tipo = 'ERROR_FUENTE'
            """);

        var respuesta = enviar("GET", INCIDENCIAS + "?limite=1", null, admin, 200);
        assertEquals("no-store", respuesta.headers().firstValue("Cache-Control").orElseThrow());
        assertFalse(respuesta.body().contains("payload-ficticio"));
        var primera = json.readTree(respuesta.body());
        assertEquals("000101", primera.path("codigoSuministro").stringValue());
        assertEquals("SUMINISTRO_NO_ENCONTRADO", primera.at("/incidencias/0/motivo").stringValue());
        assertEquals("ABIERTA", primera.at("/incidencias/0/estado").stringValue());
        assertEquals(AHORA.toString(), primera.at("/incidencias/0/primeraRecepcion").stringValue());
        assertTrue(primera.path("hayMas").booleanValue());

        var segunda = consultarJson(INCIDENCIAS + "?limite=1&antesDe="
            + primera.path("siguienteAntesDe").stringValue(), admin);
        assertEquals("ERROR_FUENTE", segunda.at("/incidencias/0/motivo").stringValue());
        assertEquals("RESUELTA", segunda.at("/incidencias/0/estado").stringValue());
        assertEquals("2026-11-11T13:03:00Z", segunda.at("/incidencias/0/ultimaResolucion").stringValue());

        var tercera = consultarJson(INCIDENCIAS + "?limite=1&antesDe="
            + segunda.path("siguienteAntesDe").stringValue(), admin);
        assertEquals(1, tercera.path("incidencias").size());
        assertEquals("ID_EN_CONFLICTO", tercera.at("/incidencias/0/motivo").stringValue());
        assertEquals("POR_REVISAR", tercera.at("/incidencias/0/estado").stringValue());
        assertEquals("42", tercera.at("/incidencias/0/idLectura").stringValue());
        assertEquals(2, tercera.at("/incidencias/0/repeticiones").intValue());
        assertFalse(tercera.toString().contains("payload-ficticio"));
        assertTrue(tercera.path("hayMas").booleanValue());
        var ultima = consultarJson(INCIDENCIAS + "?limite=1&antesDe="
            + tercera.path("siguienteAntesDe").stringValue(), admin);
        assertEquals("41", ultima.at("/incidencias/0/idLectura").stringValue());
        assertFalse(ultima.path("hayMas").booleanValue());
        assertTrue(ultima.path("siguienteAntesDe").isNull());
    }

    @Test
    void incidenciasRequierePermisoYValidaParametros() throws Exception {
        enviar("GET", INCIDENCIAS, null, null, 401);
        var consulta = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        enviar("GET", INCIDENCIAS, null, consulta, 401);
        var admin = iniciarAdminTarifas();
        assertTrue(consultarJson(INCIDENCIAS, admin).path("incidencias").isEmpty());
        enviar("GET", INCIDENCIAS + "?antesDe=incorrecto", null, admin, 400);
        enviar("GET", INCIDENCIAS + "?limite=101", null, admin, 400);
        enviar("GET", "/api/v1/supervision/suministros/000202/incidencias", null, admin, 404);
        jdbc.execute("DROP TABLE incidencias_sincronizacion_recibos");
        enviar("GET", INCIDENCIAS, null, admin, 503);
        jdbc.update("UPDATE administradores SET cambio_clave_requerido = TRUE WHERE usuario = 'admin'");
        enviar("GET", INCIDENCIAS, null, admin, 403);
    }

    @Test
    void supervisionDeRecibosExigePermisoYReconoceUnSuministroSinRecibos() throws Exception {
        enviar("GET", SUPERVISION_RECIBOS, null, null, 401);
        var consulta = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        enviar("GET", SUPERVISION_RECIBOS, null, consulta, 401);
        var admin = iniciarAdminTarifas();
        enviar("GET", "/api/v1/supervision/suministros/000999/recibos", null, admin, 404);
        enviar("GET", "/api/v1/supervision/suministros/abc/recibos", null, admin, 400);
        var respuesta = enviar("GET", SUPERVISION_RECIBOS, null, admin, 200);
        assertEquals("no-store", respuesta.headers().firstValue("Cache-Control").orElseThrow());
        var datos = json.readTree(respuesta.body());
        assertEquals("empresa-agua", datos.path("fuente").stringValue());
        assertEquals("000101", datos.path("codigoSuministro").stringValue());
        assertEquals(AHORA.toString(), datos.path("consultadoEn").stringValue());
        assertFalse(datos.path("sincronizacionAutomaticaHabilitada").booleanValue());
        assertEquals(0, datos.at("/almacenamiento/recibosGuardados").intValue());
        assertTrue(datos.at("/almacenamiento/ultimoPeriodo").isNull());
        assertTrue(datos.at("/almacenamiento/ultimaRecepcion").isNull());
        assertTrue(datos.path("programacion").isNull());
        jdbc.update("UPDATE administradores SET cambio_clave_requerido = TRUE WHERE usuario = 'admin'");
        enviar("GET", SUPERVISION_RECIBOS, null, admin, 403);
    }

    @Test
    void supervisionDeRecibosDistingueReservaVigenteYVencida() throws Exception {
        enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201);
        var admin = iniciarAdminTarifas();
        programacionRecibos.prepararSuministros(AHORA);
        var reserva = programacionRecibos.reservar(AHORA, AHORA, Duration.ofSeconds(60)).orElseThrow();
        var respuesta = enviar("GET", SUPERVISION_RECIBOS, null, admin, 200);
        var programacion = json.readTree(respuesta.body()).path("programacion");
        assertEquals(reserva.venceEn().toString(), programacion.path("reservaHasta").stringValue());
        assertTrue(programacion.path("reservaVigente").booleanValue());
        assertFalse(programacion.path("reservaVencida").booleanValue());
        assertFalse(respuesta.body().contains(reserva.token()));

        instantePrueba.set(reserva.venceEn());
        var vencida = consultarJson(SUPERVISION_RECIBOS, admin).path("programacion");
        assertFalse(vencida.path("reservaVigente").booleanValue());
        assertTrue(vencida.path("reservaVencida").booleanValue());

        jdbc.execute("DROP TABLE programacion_sincronizacion_recibos");
        var fallo = enviar("GET", SUPERVISION_RECIBOS, null, admin, 503);
        assertEquals("Supervision no disponible", json.readTree(fallo.body()).path("title").stringValue());
    }

    @Test
    void recibosEmitidosSeSincronizanYSePuedenConsultarDuranteUnaCaida() throws Exception {
        var sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var admin = iniciarAdminTarifas();
        assertTrue(consultarJson(RECIBOS, sesion).path("recibos").isEmpty());
        var sincronizar = new SincronizarRecibos(programacionRecibos, incorporarRecibos,
            new SincronizarRecibos.Politica(1, 60, Duration.ofSeconds(60),
                Duration.ofSeconds(300), Duration.ofSeconds(30), Duration.ofSeconds(1800)),
            new RelojPrueba(ZoneOffset.UTC));

        var emitidos = new Respuesta(200, "application/json", """
            {"codigoSuministro":"000101","moneda":"PEN","recibos":[
              {"numeroRecibo":"EA-202610-000101","periodo":"2026-10-01","consumoLitros":5637,
               "cargoFijo":5.00,"importeConsumo":8.46,"importeTotal":13.46,
               "fechaDisponibilidad":"2026-11-01","fechaVencimiento":"2026-11-08","codigoTarifa":"DOMESTICA","versionTarifa":1},
              {"numeroRecibo":"EA-202609-000101","periodo":"2026-09-01","consumoLitros":2000,
               "cargoFijo":5.00,"importeConsumo":3.00,"importeTotal":8.00,
               "fechaDisponibilidad":"2026-10-01","fechaVencimiento":"2026-10-08","codigoTarifa":"DOMESTICA","versionTarifa":1}
            ]}
            """);
        recibosProveedor.set(emitidos);
        var primera = sincronizar.ejecutarCiclo().getFirst();
        assertEquals(RepositorioSincronizacionRecibos.Estado.ACTUALIZADO, primera.estado());
        assertTrue(primera.programacionConfirmada());
        assertEquals(new RepositorioRecibos.Incorporacion(2, 0), primera.incorporacion());
        var supervision = consultarJson(SUPERVISION_RECIBOS, admin);
        var almacenamiento = supervision.path("almacenamiento");
        assertEquals(2, almacenamiento.path("recibosGuardados").intValue());
        assertEquals("2026-10", almacenamiento.path("ultimoPeriodo").stringValue());
        assertEquals(AHORA.toString(), almacenamiento.path("ultimaRecepcion").stringValue());
        assertEquals("ACTUALIZADO", supervision.at("/programacion/ultimoResultado").stringValue());
        assertEquals(AHORA.toString(), supervision.at("/programacion/ultimoExito").stringValue());

        var pagina = consultarJson(RECIBOS + "?limite=1", sesion);
        var octubre = pagina.at("/recibos/0");
        assertEquals("EA-202610-000101", octubre.path("numeroRecibo").stringValue());
        assertEquals("5637.000", octubre.path("consumoLitros").stringValue());
        assertEquals("5.00", octubre.path("cargoFijo").stringValue());
        assertEquals("8.46", octubre.path("importeConsumo").stringValue());
        assertEquals("13.46", octubre.path("importeTotal").stringValue());
        assertEquals("2026-11-01", octubre.path("fechaDisponibilidad").stringValue());
        assertEquals("2026-11-08", octubre.path("fechaVencimiento").stringValue());
        assertEquals(AHORA.toString(), octubre.path("recibidoEn").stringValue());
        assertEquals("2026-10", pagina.path("siguienteAntesDe").stringValue());
        var septiembre = consultarJson(RECIBOS + "?limite=1&antesDe=2026-10", sesion);
        assertEquals("EA-202609-000101", septiembre.at("/recibos/0/numeroRecibo").stringValue());
        assertEquals("8.00", septiembre.at("/recibos/0/importeTotal").stringValue());
        assertFalse(septiembre.path("hayMas").booleanValue());

        recibosProveedor.set(CAIDA);
        agua.set(CAIDA);
        identidad.set(CAIDA);
        instantePrueba.set(primera.proximoIntento());
        var fallo = sincronizar.ejecutarCiclo().getFirst();
        assertEquals(RepositorioSincronizacionRecibos.Estado.ERROR_FUENTE, fallo.estado());
        assertEquals(primera.proximoIntento().plusSeconds(30), fallo.proximoIntento());
        var supervisionConFallo = consultarJson(SUPERVISION_RECIBOS, admin);
        assertEquals(almacenamiento, supervisionConFallo.path("almacenamiento"));
        assertEquals("ERROR_FUENTE", supervisionConFallo.at("/programacion/ultimoResultado").stringValue());
        assertEquals(1, supervisionConFallo.at("/programacion/fallosConsecutivos").intValue());
        assertEquals(AHORA.toString(), supervisionConFallo.at("/programacion/ultimoExito").stringValue());
        assertEquals(primera.proximoIntento().toString(), supervisionConFallo.at("/programacion/ultimoIntento").stringValue());
        assertEquals(fallo.proximoIntento().toString(), supervisionConFallo.at("/programacion/proximoIntento").stringValue());
        var incidencia = consultarJson(INCIDENCIAS, admin).at("/incidencias/0");
        assertEquals("SINCRONIZACION_RECIBOS", incidencia.path("origen").stringValue());
        assertEquals("ERROR_FUENTE", incidencia.path("motivo").stringValue());
        assertEquals("ABIERTA", incidencia.path("estado").stringValue());
        assertEquals(primera.proximoIntento().toString(), incidencia.path("primeraRecepcion").stringValue());
        assertEquals(1, incidencia.path("repeticiones").intValue());
        assertTrue(incidencia.path("ultimaResolucion").isNull());
        assertTrue(sincronizar.ejecutarCiclo().isEmpty());
        assertEquals(pagina, consultarJson(RECIBOS + "?limite=1", sesion));

        recibosProveedor.set(emitidos);
        var reintento = enviar("POST", SUPERVISION_RECIBOS + "/reintentos", null, admin, 202);
        assertEquals(primera.proximoIntento().toString(), json.readTree(reintento.body()).path("proximoIntento").stringValue());
        var recuperado = sincronizar.ejecutarCiclo().getFirst();
        assertEquals(RepositorioSincronizacionRecibos.Estado.ACTUALIZADO, recuperado.estado());
        assertEquals(new RepositorioRecibos.Incorporacion(0, 2), recuperado.incorporacion());
        var supervisionRecuperada = consultarJson(SUPERVISION_RECIBOS, admin);
        assertEquals(almacenamiento, supervisionRecuperada.path("almacenamiento"));
        assertEquals(0, supervisionRecuperada.at("/programacion/fallosConsecutivos").intValue());
        assertEquals(primera.proximoIntento().toString(), supervisionRecuperada.at("/programacion/ultimoExito").stringValue());
        var cerradas = consultarJson(INCIDENCIAS, admin).path("incidencias");
        assertEquals(1, cerradas.size());
        assertEquals("RESUELTA", cerradas.get(0).path("estado").stringValue());
        assertEquals(primera.proximoIntento().toString(), cerradas.get(0).path("ultimaResolucion").stringValue());
        assertEquals(pagina, consultarJson(RECIBOS + "?limite=1", sesion));
        assertEquals(septiembre, consultarJson(RECIBOS + "?limite=1&antesDe=2026-10", sesion));
        assertEquals(2, recibos.buscarRecientes(new CodigoSuministro("000101"), 60).size());
        assertEquals(3, llamadasRecibos.get());
        assertEquals(1, llamadasAgua.get());
        assertEquals(1, llamadasIdentidad.get());
        enviar("DELETE", CONSULTA + "/sesion", null, sesion, 204);
        enviar("GET", RECIBOS, null, sesion, 401);
    }

    @Test
    void bandejaPaginaAmbosTiposDeAvisoSinMezclarSuministros() throws Exception {
        var sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var propio = new CodigoSuministro("000101");
        var ajeno = new CodigoSuministro("000102");
        jdbc.update("INSERT INTO suministros (codigo, titular, verificado_en_utc) VALUES (?, ?, ?)",
            ajeno.valor(), "Otra persona ficticia", LocalDateTime.ofInstant(AHORA, ZoneOffset.UTC));
        var octubre = recibo("REC-101-10", YearMonth.of(2026, 10));
        var septiembre = recibo("REC-101-09", YearMonth.of(2026, 9));
        recibos.guardar(new RecibosEmitidos(propio, List.of(octubre, septiembre)), AHORA);
        recibos.guardar(new RecibosEmitidos(ajeno, List.of(recibo("REC-102-10", YearMonth.of(2026, 10)))), AHORA);
        assertEquals(3, generarAvisosRecibo.ejecutar());
        incorporarLectura("1", "2026-10-01T05:00:00Z", 100);
        incorporarLectura("2", "2026-11-01T05:00:00Z", 2100);
        incorporarLectura("3", "2026-11-11T05:00:00Z", 4200);
        assertEquals(EvaluarAlertaConsumo.Estado.GENERADA, evaluarAlertaConsumo.ejecutar(propio).estado());

        var primera = consultarJson(NOTIFICACIONES + "?limite=1&codigoSuministro=000102", sesion);
        assertEquals("000101", primera.path("codigoSuministro").stringValue());
        assertTrue(primera.path("hayMas").booleanValue());
        var aviso = primera.at("/notificaciones/0");
        assertEquals("RECIBO_DISPONIBLE-2026-10", aviso.path("id").stringValue());
        assertEquals("REC-101-10", aviso.at("/recibo/numeroRecibo").stringValue());
        assertEquals("2026-11-08", aviso.at("/recibo/fechaVencimiento").stringValue());
        assertFalse(aviso.path("leida").booleanValue());

        var segunda = consultarJson(NOTIFICACIONES + "?limite=1&antesDe="
            + primera.path("siguienteAntesDe").stringValue(), sesion);
        assertEquals("RECIBO_DISPONIBLE-2026-09", segunda.at("/notificaciones/0/id").stringValue());
        var ultima = consultarJson(NOTIFICACIONES + "?limite=1&antesDe="
            + segunda.path("siguienteAntesDe").stringValue(), sesion);
        var alerta = ultima.at("/notificaciones/0");
        assertEquals("ALERTA_CONSUMO-2026-11", alerta.path("id").stringValue());
        assertEquals("2100", alerta.at("/consumo/actualLitros").stringValue());
        assertEquals("2000", alerta.at("/consumo/anteriorLitros").stringValue());
        assertFalse(ultima.path("hayMas").booleanValue());
        assertTrue(ultima.path("siguienteAntesDe").isNull());
        enviar("PUT", NOTIFICACIONES + "/ALERTA_CONSUMO-2026-11/leida", null, sesion, 204);
        assertTrue(consultarJson(NOTIFICACIONES, sesion).at("/notificaciones/2/leida").booleanValue());
    }

    @Test
    void bandejaMarcaLeidaUnaVezYConservaLaFechaEntreSesiones() throws Exception {
        var sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var propio = new CodigoSuministro("000101");
        var ajeno = new CodigoSuministro("000102");
        jdbc.update("INSERT INTO suministros (codigo, titular, verificado_en_utc) VALUES (?, ?, ?)",
            ajeno.valor(), "Otra persona ficticia", LocalDateTime.ofInstant(AHORA, ZoneOffset.UTC));
        recibos.guardar(new RecibosEmitidos(propio, List.of(recibo("REC-101-10", YearMonth.of(2026, 10)))), AHORA);
        recibos.guardar(new RecibosEmitidos(ajeno, List.of(recibo("REC-102-10", YearMonth.of(2026, 10)),
            recibo("REC-102-09", YearMonth.of(2026, 9)))), AHORA);
        assertEquals(3, generarAvisosRecibo.ejecutar());
        enviar("PUT", NOTIFICACIONES + "/RECIBO_DISPONIBLE-2026-09/leida", null, sesion, 404);
        var ruta = NOTIFICACIONES + "/RECIBO_DISPONIBLE-2026-10/leida";
        assertEquals("", enviar("PUT", ruta, null, sesion, 204).body());
        enviar("DELETE", CONSULTA + "/sesion", null, sesion, 204);

        instantePrueba.set(AHORA.plusSeconds(60));
        var siguienteSesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        enviar("PUT", ruta + "?codigoSuministro=000102", null, siguienteSesion, 204);
        var aviso = consultarJson(NOTIFICACIONES, siguienteSesion).at("/notificaciones/0");
        assertTrue(aviso.path("leida").booleanValue());
        assertEquals(AHORA.toString(), aviso.path("leidaEn").stringValue());
        assertTrue(consultarJson(NOTIFICACIONES + "?soloPendientes=true", siguienteSesion).path("notificaciones").isEmpty());
        assertEquals(List.of(propio.valor()), jdbc.queryForList(
            "SELECT codigo_suministro FROM notificaciones_leidas", String.class));
    }

    @Test
    void bandejaExigeSesionDeConsultaYValidaParametros() throws Exception {
        var ruta = NOTIFICACIONES + "/RECIBO_DISPONIBLE-2026-10/leida";
        enviar("GET", NOTIFICACIONES, null, null, 401);
        enviar("PUT", ruta, null, null, 401);
        var admin = iniciarAdminTarifas();
        enviar("GET", NOTIFICACIONES, null, admin, 401);
        enviar("PUT", ruta, null, admin, 401);
        var sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var vacia = consultarJson(NOTIFICACIONES, sesion);
        assertTrue(vacia.path("notificaciones").isArray());
        assertTrue(vacia.path("notificaciones").isEmpty());
        assertFalse(vacia.path("hayMas").booleanValue());
        enviar("GET", NOTIFICACIONES + "?limite=61", null, sesion, 400);
        enviar("GET", NOTIFICACIONES + "?antesDe=2026-10", null, sesion, 400);
        enviar("GET", NOTIFICACIONES + "?soloPendientes=xyz", null, sesion, 400);
        enviar("PUT", NOTIFICACIONES + "/RECIBO_DISPONIBLE-2026-13/leida", null, sesion, 400);
        enviar("DELETE", CONSULTA + "/sesion", null, sesion, 204);
        enviar("GET", NOTIFICACIONES, null, sesion, 401);
    }

    @Test
    void bandejaInformaIndisponibilidadDeLasMarcasDeLectura() throws Exception {
        var sesion = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        jdbc.execute("DROP TABLE notificaciones_leidas");
        var respuesta = enviar("GET", NOTIFICACIONES, null, sesion, 503);
        assertEquals("Notificaciones no disponibles", json.readTree(respuesta.body()).path("title").stringValue());
        enviar("PUT", NOTIFICACIONES + "/RECIBO_DISPONIBLE-2026-10/leida", null, sesion, 503);
    }

    @Test
    void preferenciasPorDispositivoYSuministroRequierenPermisoParaActivar() throws Exception {
        var propia = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var concedido = "{\"permiso\":\"CONCEDIDO\",\"habilitadas\":true}";
        enviar("GET", DISPOSITIVO, null, propia, 404);
        enviar("PUT", DISPOSITIVO, "{\"permiso\":\"PENDIENTE\",\"habilitadas\":true}", propia, 400);
        enviar("PUT", DISPOSITIVO, "{\"permiso\":\"DENEGADO\",\"habilitadas\":true}", propia, 400);
        enviar("PUT", DISPOSITIVO, "{\"permiso\":\"CONCEDIDO\",\"habilitadas\":\"true\"}", propia, 400);
        enviar("PUT", NOTIFICACIONES + "/dispositivos/1-1-1-1-1", concedido, propia, 400);

        var primera = json.readTree(enviar("PUT", DISPOSITIVO, concedido, propia, 200).body());
        assertTrue(primera.path("habilitadas").booleanValue());
        assertEquals("CONCEDIDO", primera.path("permiso").stringValue());
        assertEquals(AHORA.toString(), primera.path("actualizadaEn").stringValue());

        instantePrueba.set(AHORA.plusSeconds(60));
        assertEquals(primera, json.readTree(enviar("PUT", DISPOSITIVO, concedido, propia, 200).body()));
        agua.set(new Respuesta(200, "application/json", AGUA_OK.cuerpo().replace("000101", "000102")));
        var ajena = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD.replace("000101", "000102"), null, 201));
        enviar("GET", DISPOSITIVO + "?codigoSuministro=000101", null, ajena, 404);
        var denegado = "{\"permiso\":\"DENEGADO\",\"habilitadas\":false}";
        enviar("PUT", DISPOSITIVO + "?codigoSuministro=000101", denegado, ajena, 200);
        assertEquals(primera, consultarJson(DISPOSITIVO, propia));

        var desactivada = json.readTree(enviar("PUT", DISPOSITIVO, denegado, propia, 200).body());
        assertFalse(desactivada.path("habilitadas").booleanValue());
        assertEquals("DENEGADO", desactivada.path("permiso").stringValue());
        assertEquals(AHORA.plusSeconds(60).toString(), desactivada.path("actualizadaEn").stringValue());
        assertEquals(desactivada, consultarJson(DISPOSITIVO, propia));
    }

    @Test
    void pausaPersistidaSeAplicaAlEvaluadorYPermiteReanudarSinReinicio() throws Exception {
        var suministro = new CodigoSuministro("000101");
        var propia = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        var admin = iniciarAdminTarifas();
        assertTrue(consultarJson(CONTROL_ALERTAS, admin).path("efectiva").booleanValue());
        incorporarLectura("1", "2026-10-01T05:00:00Z", 100);
        incorporarLectura("2", "2026-11-01T05:00:00Z", 2100);
        incorporarLectura("3", "2026-11-11T05:00:00Z", 4200);

        var apagar = "{\"habilitada\":false}";
        var pausa = json.readTree(enviar("PUT", CONTROL_ALERTAS, apagar, admin, 200).body());
        assertFalse(pausa.path("habilitada").booleanValue());
        assertFalse(pausa.path("efectiva").booleanValue());
        assertEquals("admin", pausa.path("actualizadaPor").stringValue());
        assertEquals(AHORA.toString(), pausa.path("actualizadaEn").stringValue());
        assertEquals(pausa, consultarJson(CONTROL_ALERTAS, admin));
        assertEquals(EvaluarAlertaConsumo.Estado.PAUSADA, evaluarAlertaConsumo.ejecutar(suministro).estado());
        assertEquals(0, jdbc.queryForObject("SELECT COUNT(*) FROM alertas_consumo", Integer.class));

        recibos.guardar(new RecibosEmitidos(suministro, List.of(recibo("REC-101-10", YearMonth.of(2026, 10)))), AHORA);
        assertEquals(1, generarAvisosRecibo.ejecutar());
        assertEquals("RECIBO_DISPONIBLE", consultarJson(NOTIFICACIONES, propia).at("/notificaciones/0/tipo").stringValue());

        instantePrueba.set(AHORA.plusSeconds(60));
        assertEquals(pausa, json.readTree(enviar("PUT", CONTROL_ALERTAS, apagar, admin, 200).body()));
        var encendida = json.readTree(enviar("PUT", CONTROL_ALERTAS, "{\"habilitada\":true}", admin, 200).body());
        assertTrue(encendida.path("efectiva").booleanValue());
        assertEquals(AHORA.plusSeconds(60).toString(), encendida.path("actualizadaEn").stringValue());
        assertEquals(EvaluarAlertaConsumo.Estado.GENERADA, evaluarAlertaConsumo.ejecutar(suministro).estado());
        var servidorPausado = new ConfigurarNotificaciones(configuracionNotificaciones,
            Clock.fixed(AHORA, ZoneOffset.UTC), false);
        assertTrue(servidorPausado.consultarAlertas().habilitada());
        assertFalse(servidorPausado.consultarAlertas().efectiva());
        assertFalse(servidorPausado.evaluarAlertas());
    }

    @Test
    void configuracionSeparaLosPermisosDeConsultaYAdministracion() throws Exception {
        var solicitud = "{\"habilitada\":false}";
        enviar("GET", DISPOSITIVO, null, null, 401);
        enviar("PUT", CONTROL_ALERTAS, solicitud, null, 401);
        var propia = token(enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201));
        enviar("GET", CONTROL_ALERTAS, null, propia, 401);
        enviar("PUT", CONTROL_ALERTAS, solicitud, propia, 401);
        var admin = iniciarAdminTarifas();
        enviar("GET", DISPOSITIVO, null, admin, 401);
        enviar("PUT", CONTROL_ALERTAS, "{\"habilitada\":false,\"actualizadaPor\":\"otro\"}", admin, 400);
        jdbc.update("UPDATE administradores SET cambio_clave_requerido = TRUE WHERE usuario = 'admin'");
        enviar("GET", CONTROL_ALERTAS, null, admin, 403);
        enviar("PUT", CONTROL_ALERTAS, solicitud, admin, 403);
        assertEquals(0, jdbc.queryForObject("SELECT COUNT(*) FROM configuracion_alertas_consumo", Integer.class));
    }

    private static ReciboEmitido recibo(String numero, YearMonth periodo) {
        var disponible = periodo.plusMonths(1).atDay(1);
        return new ReciboEmitido(numero, periodo, new BigDecimal("5637.125"), new BigDecimal("5.00"),
            new BigDecimal("8.46"), new BigDecimal("13.46"), disponible, disponible.plusDays(7), "DOMESTICA", 1);
    }

    private String iniciarAdminTarifas() throws Exception {
        inicializar.ejecutar("admin", "Admin de prueba", CLAVE_ADMIN.toCharArray());
        return autenticarAdmin();
    }

    private String autenticarAdmin() throws Exception {
        return token(enviar("POST", ADMIN + "/sesiones",
            "{\"usuario\":\"admin\",\"clave\":\"" + CLAVE_ADMIN + "\"}", null, 201));
    }

    private static String solicitudTarifa(long revision, int version, String desde, String hasta) {
        return """
            {"revisionEsperada":"%d","codigoTarifa":"DOMESTICA","versionTarifa":%d,"nombreTarifa":"Tarifa de prueba",
             "vigenteDesde":"%s","asignadaDesde":"%s","asignadaHasta":%s,"cargoFijo":5.00,"igvPorcentaje":0,
             "tramos":[{"desdeM3":0,"hastaM3":null,"precioAguaPorM3":2.00,"precioAlcantarilladoPorM3":0.50}]}
            """.formatted(revision, version, desde, desde, hasta == null ? "null" : "\"" + hasta + "\"");
    }

    private static VersionTarifaria.Tramo tramoCosto(String desde, String hasta, String agua, String alcantarillado) {
        return new VersionTarifaria.Tramo(new BigDecimal(desde), hasta == null ? null : new BigDecimal(hasta),
            new BigDecimal(agua), alcantarillado == null ? null : new BigDecimal(alcantarillado));
    }

    private JsonNode consultarJson(String ruta, String sesion) throws Exception {
        return json.readTree(enviar("GET", ruta, null, sesion, 200).body());
    }

    @Test
    void alertaSoloAlSuperarElMesAnteriorYConservaLaPrimeraDeteccion() throws Exception {
        enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201);
        var suministro = new CodigoSuministro("000101");
        incorporarLectura("1", "2026-10-01T05:00:00Z", 100);
        incorporarLectura("2", "2026-11-01T05:00:00Z", 2100);
        incorporarLectura("3", "2026-11-10T05:00:00Z", 4100);
        assertEquals(EvaluarAlertaConsumo.Estado.NO_SUPERA, evaluarAlertaConsumo.ejecutar(suministro).estado());
        assertEquals(0, jdbc.queryForObject("SELECT COUNT(*) FROM alertas_consumo", Integer.class));

        incorporarLectura("4", "2026-11-11T05:00:00Z", 4200);
        var alerta = evaluarAlertaConsumo.ejecutar(suministro);
        assertEquals(YearMonth.of(2026, 11), alerta.periodo());
        assertEquals(EvaluarAlertaConsumo.Estado.GENERADA, alerta.estado());

        instantePrueba.set(AHORA.plusSeconds(60));
        incorporarLectura("5", "2026-11-11T06:00:00Z", 4300);
        assertEquals(EvaluarAlertaConsumo.Estado.YA_REGISTRADA, evaluarAlertaConsumo.ejecutar(suministro).estado());
        assertEquals(2100L, jdbc.queryForObject("SELECT consumo_actual_litros FROM alertas_consumo", Long.class));
        assertEquals(2000L, jdbc.queryForObject("SELECT consumo_anterior_litros FROM alertas_consumo", Long.class));
        assertEquals(LocalDateTime.ofInstant(AHORA, ZoneOffset.UTC),
            jdbc.queryForObject("SELECT detectada_en_utc FROM alertas_consumo", LocalDateTime.class));

        instantePrueba.set(Instant.parse("2026-12-11T13:00:00Z"));
        incorporarLectura("6", "2026-12-01T05:00:00Z", 4600);
        incorporarLectura("7", "2026-12-11T05:00:00Z", 7101);
        var siguiente = evaluarAlertaConsumo.ejecutar(suministro);
        assertEquals(YearMonth.of(2026, 12), siguiente.periodo());
        assertEquals(EvaluarAlertaConsumo.Estado.GENERADA, siguiente.estado());
        assertEquals(2, jdbc.queryForObject("SELECT COUNT(*) FROM alertas_consumo", Integer.class));
    }

    @Test
    void alertaRequiereCoberturaCompletaDelMesAnterior() throws Exception {
        enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201);
        var suministro = new CodigoSuministro("000101");
        incorporarLectura("1", "2026-10-02T05:00:00Z", 100);
        incorporarLectura("2", "2026-11-01T05:00:00Z", 2100);
        incorporarLectura("3", "2026-11-11T05:00:00Z", 4300);

        assertEquals(EvaluarAlertaConsumo.Estado.SIN_DATOS_COMPARABLES,
            evaluarAlertaConsumo.ejecutar(suministro).estado());
        assertEquals(0, jdbc.queryForObject("SELECT COUNT(*) FROM alertas_consumo", Integer.class));
    }

    @Test
    void alertaPuedeCompararConUnMesCompletoDeConsumoCero() throws Exception {
        enviar("POST", CONSULTA + "/sesiones", SOLICITUD, null, 201);
        var suministro = new CodigoSuministro("000101");
        incorporarLectura("1", "2026-10-01T05:00:00Z", 100);
        incorporarLectura("2", "2026-11-01T05:00:00Z", 100);
        incorporarLectura("3", "2026-11-11T05:00:00Z", 101);

        assertEquals(EvaluarAlertaConsumo.Estado.GENERADA, evaluarAlertaConsumo.ejecutar(suministro).estado());
        assertEquals(0L, jdbc.queryForObject("SELECT consumo_anterior_litros FROM alertas_consumo", Long.class));
    }

    @Test
    void intervalosHttpAlimentanConsumoHistorialCostosProyeccionYAlertas() throws Exception {
        var sesion=token(enviar("POST",CONSULTA+"/sesiones",SOLICITUD,null,201));
        incorporarIntervalo("1","2026-10-01T05:00:00Z","2026-11-01T05:00:00Z",2000);
        paginaLecturasPendiente.set(new Respuesta(200,"application/json","""
            {"fuente":"empresa-agua","codigoSuministro":"000101","tipoMedicion":"INTERVALO","unidad":"L",
             "lecturas":[
               {"idLectura":"2","idMedidor":"1","inicioIntervalo":"2026-11-01T05:00:00Z","fechaMedicion":"2026-11-06T05:00:00Z","valorLitros":1000},
               {"idLectura":"3","idMedidor":"1","inicioIntervalo":"2026-11-06T05:00:00Z","fechaMedicion":"2026-11-11T05:00:00Z","valorLitros":1200}],
             "hayMas":false,"siguienteDespuesDe":"3"}
            """));
        var fuente=new FuenteLecturasHttp(new ClienteEmpresaAgua(origen().toString(),2000,2000,json));
        var importar=new ImportarPaginaLecturas(fuente,repositorioLecturas,new RelojPrueba(ZoneOffset.UTC));
        var suministro=new CodigoSuministro("000101");
        assertEquals(new ResultadoIncorporacion(2,0,0),importar.ejecutar(suministro,"1",500).orElseThrow().incorporacion());
        assertEquals(new ResultadoIncorporacion(0,2,0),importar.ejecutar(suministro,"1",500).orElseThrow().incorporacion());
        guardarTarifaIntervalos();
        agua.set(CAIDA);identidad.set(CAIDA);paginaLecturasPendiente.set(CAIDA);
        var actual=consultarJson(CONSUMO+"?codigoSuministro=000202",sesion);
        assertEquals("000101",actual.path("codigoSuministro").stringValue());
        assertEquals("INTERVALO",actual.at("/consumo/tipoMedicion").stringValue());
        assertEquals("COMPLETO",actual.at("/consumo/estado").stringValue());
        assertEquals("2200",actual.at("/consumo/litros").stringValue());
        assertEquals("2",actual.at("/consumo/idLecturaInicial").stringValue());
        assertEquals("3",actual.at("/consumo/idLecturaFinal").stringValue());
        assertEquals("2026-11-11T05:00:00Z",actual.at("/actualizacion/ultimaLectura").stringValue());
        var historial=consultarJson(HISTORIAL+"?meses=1",sesion);
        assertEquals("COMPLETO",historial.at("/periodos/0/consumo/estado").stringValue());
        assertEquals("2000",historial.at("/periodos/0/consumo/litros").stringValue());
        assertEquals("200",consultarJson(ESTADISTICAS+"?meses=1",sesion).at("/comparacion/diferencia/litros").stringValue());
        var costos=consultarJson(COSTOS+"?meses=1",sesion);
        assertEquals("10.50",costos.at("/actual/desglose/totalEstimado").stringValue());
        assertEquals("10.00",costos.at("/anteriores/0/desglose/totalEstimado").stringValue());
        assertEquals("INTERVALO",costos.at("/actual/consumo/tipoMedicion").stringValue());
        var proyeccion=consultarJson(PROYECCION,sesion);
        assertEquals("PROYECTADO",proyeccion.path("estado").stringValue());
        assertEquals("6600",proyeccion.at("/proyeccion/litros").stringValue());
        assertEquals("21.50",proyeccion.at("/costoProyectado/desglose/totalEstimado").stringValue());
        assertEquals(EvaluarAlertaConsumo.Estado.GENERADA,evaluarAlertaConsumo.ejecutar(suministro).estado());
        assertEquals(EvaluarAlertaConsumo.Estado.YA_REGISTRADA,evaluarAlertaConsumo.ejecutar(suministro).estado());
        assertEquals(3,repositorioLecturas.contar(suministro));
        assertEquals(1,llamadasAgua.get());assertEquals(1,llamadasIdentidad.get());
        enviar("DELETE",CONSULTA+"/sesion",null,sesion,204);
        enviar("GET",CONSUMO,null,sesion,401);
    }

    @Test
    void intervalosConHuecosConservanElSubtotalYDetienenProyeccionYAlerta() throws Exception {
        var sesion=token(enviar("POST",CONSULTA+"/sesiones",SOLICITUD,null,201));
        incorporarIntervalo("1","2026-10-01T05:00:00Z","2026-11-01T05:00:00Z",2000);
        incorporarIntervalo("2","2026-11-01T05:00:00Z","2026-11-05T05:00:00Z",1200);
        incorporarIntervalo("3","2026-11-06T05:00:00Z","2026-11-11T05:00:00Z",1200);
        guardarTarifaIntervalos();
        var actual=consultarJson(CONSUMO,sesion);
        assertEquals("2400",actual.at("/consumo/litros").stringValue());
        assertEquals("PARCIAL",actual.at("/consumo/estado").stringValue());
        assertEquals("HUECOS_ENTRE_INTERVALOS",actual.at("/consumo/motivo").stringValue());
        var proyeccion=consultarJson(PROYECCION,sesion);
        assertEquals("COBERTURA_INCOMPLETA",proyeccion.path("estado").stringValue());
        assertTrue(proyeccion.path("proyeccion").isNull());
        assertTrue(proyeccion.path("costoProyectado").isNull());
        assertEquals("11.00",consultarJson(COSTOS,sesion).at("/actual/desglose/totalEstimado").stringValue());
        assertEquals(EvaluarAlertaConsumo.Estado.SIN_DATOS_COMPARABLES,
            evaluarAlertaConsumo.ejecutar(new CodigoSuministro("000101")).estado());
    }

    @Test
    void intervalosQueCruzanElMesNoSeRepartenEntreHistorialYActual() throws Exception {
        var sesion=token(enviar("POST",CONSULTA+"/sesiones",SOLICITUD,null,201));
        incorporarIntervalo("1","2026-10-01T05:00:00Z","2026-10-31T05:00:00Z",1500);
        incorporarIntervalo("2","2026-10-31T05:00:00Z","2026-11-02T05:00:00Z",400);
        incorporarIntervalo("3","2026-11-02T05:00:00Z","2026-11-11T05:00:00Z",200);
        var actual=consultarJson(CONSUMO,sesion).path("consumo");
        assertEquals("200",actual.path("litros").stringValue());
        assertEquals("INTERVALO_CRUZA_LIMITE",actual.path("motivo").stringValue());
        var octubre=consultarJson(HISTORIAL+"?meses=1",sesion).at("/periodos/0/consumo");
        assertEquals("1500",octubre.path("litros").stringValue());
        assertEquals("PARCIAL",octubre.path("estado").stringValue());
        assertEquals("INTERVALO_CRUZA_LIMITE",octubre.path("motivo").stringValue());
        var estadisticas=consultarJson(ESTADISTICAS+"?meses=1",sesion);
        assertEquals(octubre,estadisticas.at("/comparacion/anterior/consumo"));
        assertEquals(0,estadisticas.at("/resumen/mesesCompletos").intValue());
    }

    @Test
    void intervalosYAcumuladasEnElMismoPeriodoNoGeneranCostosNiProyeccion() throws Exception {
        var sesion=token(enviar("POST",CONSULTA+"/sesiones",SOLICITUD,null,201));
        incorporarLectura("1","2026-11-01T05:00:00Z",1000);
        incorporarIntervalo("2","2026-11-01T05:00:00Z","2026-11-11T05:00:00Z",2200);
        var consumo=consultarJson(CONSUMO,sesion).path("consumo");
        assertEquals("INCOMPATIBLE",consumo.path("estado").stringValue());
        assertEquals("TIPOS_DE_MEDICION_MEZCLADOS",consumo.path("motivo").stringValue());
        assertTrue(consumo.path("litros").isNull());
        assertTrue(consumo.path("tipoMedicion").isNull());
        assertEquals("SIN_CONSUMO_CALCULABLE",consultarJson(COSTOS,sesion).at("/actual/estado").stringValue());
        assertEquals("SIN_CONSUMO_CALCULABLE",consultarJson(PROYECCION,sesion).path("estado").stringValue());
    }

    @Test
    void intervalosRespetanLosCortesDelCalendarioMensualConfigurado() throws Exception {
        instantePrueba.set(Instant.parse("2026-10-20T13:00:00Z"));
        var admin=iniciarAdminTarifas();
        enviar("PUT",PERIODOS,reglaPeriodo(0,"2026-11",5),admin,200);
        instantePrueba.set(AHORA);
        var sesion=token(enviar("POST",CONSULTA+"/sesiones",SOLICITUD,null,201));
        incorporarIntervalo("1","2026-10-01T05:00:00Z","2026-11-05T05:00:00Z",1000);
        incorporarIntervalo("2","2026-11-05T05:00:00Z","2026-11-11T05:00:00Z",600);
        var actual=consultarJson(CONSUMO,sesion);
        assertEquals("2026-11-05T05:00:00Z",actual.path("inicioMes").stringValue());
        assertEquals("600",actual.at("/consumo/litros").stringValue());
        assertEquals("COMPLETO",actual.at("/consumo/estado").stringValue());
        assertEquals("1000",consultarJson(HISTORIAL+"?meses=1",sesion).at("/periodos/0/consumo/litros").stringValue());
        assertEquals("3000",consultarJson(PROYECCION,sesion).at("/proyeccion/litros").stringValue());
    }

    @Test
    void intervalosConservanLaUltimaFechaAlComenzarUnMesSinDatosNuevos() throws Exception {
        var sesion=token(enviar("POST",CONSULTA+"/sesiones",SOLICITUD,null,201));
        incorporarIntervalo("1","2026-10-01T05:00:00Z","2026-11-01T05:00:00Z",2000);
        var actual=consultarJson(CONSUMO,sesion);
        assertEquals("SIN_DATOS",actual.at("/consumo/estado").stringValue());
        assertTrue(actual.at("/consumo/litros").isNull());
        assertEquals("2026-11-01T05:00:00Z",actual.at("/actualizacion/ultimaLectura").stringValue());
        assertEquals("PENDIENTE",actual.at("/actualizacion/estado").stringValue());
        assertEquals("2000",consultarJson(HISTORIAL+"?meses=1",sesion).at("/periodos/0/consumo/litros").stringValue());
    }

    @Test
    void comparacionDeCostosEntreMesesCompletosConservaFechasTarifasYSigno() throws Exception {
        var sesion=prepararComparacion(10000,13200);
        guardarTarifaComparacion(new BigDecimal("2.50"),BigDecimal.ZERO,BigDecimal.ZERO);
        agua.set(CAIDA);identidad.set(CAIDA);
        var resultado=consultarJson(COMPARACION+"?periodoBase=2026-09&periodoComparado=2026-10",sesion);
        assertEquals("COMPLETA",resultado.path("estado").stringValue());
        assertEquals("PEN",resultado.path("moneda").stringValue());
        assertEquals("3200",resultado.path("diferenciaLitros").stringValue());
        assertEquals("3.200",resultado.path("diferenciaMetrosCubicos").stringValue());
        assertEquals("8.00",resultado.path("diferenciaCostoEstimado").stringValue());
        assertEquals("30.00",resultado.at("/base/estimacion/desglose/totalEstimado").stringValue());
        assertEquals("38.00",resultado.at("/comparado/estimacion/desglose/totalEstimado").stringValue());
        assertEquals("2026-09-01T05:00:00Z",resultado.at("/base/estimacion/inicioMes").stringValue());
        assertEquals("2026-11-01T05:00:00Z",resultado.at("/comparado/estimacion/finMesExclusivo").stringValue());
        assertEquals("2592000",resultado.at("/base/duracionTramoSegundos").stringValue());
        assertEquals("2678400",resultado.at("/comparado/duracionTramoSegundos").stringValue());
        assertFalse(resultado.path("mismaDuracionTramo").booleanValue());
        assertTrue(resultado.path("mismaVersionTarifaria").booleanValue());
        assertTrue(resultado.at("/base/periodoCompleto").booleanValue());
        assertTrue(resultado.at("/comparado/periodoCompleto").booleanValue());
        assertFalse(resultado.at("/comparado/enCurso").booleanValue());
        assertEquals("101",resultado.at("/base/estimacion/consumo/idLecturaFinal").stringValue());
        assertEquals("101",resultado.at("/comparado/estimacion/consumo/idLecturaInicial").stringValue());
        var inversa=consultarJson(COMPARACION+"?periodoBase=2026-10&periodoComparado=2026-09",sesion);
        assertEquals("-8.00",inversa.path("diferenciaCostoEstimado").stringValue());
        assertEquals("-3200",inversa.path("diferenciaLitros").stringValue());
        var igual=consultarJson(COMPARACION+"?periodoBase=2026-09&periodoComparado=2026-09",sesion);
        assertEquals("0.00",igual.path("diferenciaCostoEstimado").stringValue());
        assertEquals(1,llamadasAgua.get());assertEquals(1,llamadasIdentidad.get());
    }

    @Test
    void comparacionPredeterminadaMarcaElMesEnCursoSinNormalizarLosImportes() throws Exception {
        var sesion=token(enviar("POST",CONSULTA+"/sesiones",SOLICITUD,null,201));
        incorporarLectura("100","2026-10-01T05:00:00Z",0);
        incorporarLectura("101","2026-11-01T05:00:00Z",10000);
        incorporarLectura("102","2026-11-11T05:00:00Z",13200);
        guardarTarifaComparacion(new BigDecimal("2.50"),BigDecimal.ZERO,BigDecimal.ZERO);
        var resultado=consultarJson(COMPARACION,sesion);
        assertEquals("2026-10",resultado.at("/base/estimacion/periodo").stringValue());
        assertEquals("2026-11",resultado.at("/comparado/estimacion/periodo").stringValue());
        assertEquals("PARCIAL",resultado.path("estado").stringValue());
        assertTrue(resultado.at("/comparado/enCurso").booleanValue());
        assertFalse(resultado.at("/comparado/periodoCompleto").booleanValue());
        assertEquals("-17.00",resultado.path("diferenciaCostoEstimado").stringValue());
        assertEquals("-6800",resultado.path("diferenciaLitros").stringValue());
        var costos=consultarJson(COSTOS+"?meses=1",sesion);
        assertEquals(costos.path("actual"),resultado.at("/comparado/estimacion"));
        assertEquals(costos.at("/anteriores/0"),resultado.at("/base/estimacion"));
    }

    @Test
    void comparacionConHuecosEnUnMesCerradoConservaUnaDiferenciaParcial() throws Exception {
        var sesion=token(enviar("POST",CONSULTA+"/sesiones",SOLICITUD,null,201));
        incorporarIntervalo("100","2026-09-01T05:00:00Z","2026-10-01T05:00:00Z",2000);
        incorporarIntervalo("101","2026-10-01T05:00:00Z","2026-10-05T05:00:00Z",1000);
        incorporarIntervalo("102","2026-10-06T05:00:00Z","2026-11-01T05:00:00Z",1400);
        guardarTarifaComparacion(new BigDecimal("2.50"),BigDecimal.ZERO,BigDecimal.ZERO);
        var resultado=consultarJson(COMPARACION+"?periodoBase=2026-09&periodoComparado=2026-10",sesion);
        assertEquals("PARCIAL",resultado.path("estado").stringValue());
        assertEquals("400",resultado.path("diferenciaLitros").stringValue());
        assertEquals("1.00",resultado.path("diferenciaCostoEstimado").stringValue());
        assertFalse(resultado.at("/comparado/enCurso").booleanValue());
        assertFalse(resultado.at("/comparado/periodoCompleto").booleanValue());
        assertEquals("HUECOS_ENTRE_INTERVALOS",resultado.at("/comparado/estimacion/consumo/motivo").stringValue());
    }

    @Test
    void comparacionSinTarifaConservaElVolumenYNoInventaUnImporte() throws Exception {
        var sesion=prepararComparacion(10000,13200);
        var resultado=consultarJson(COMPARACION+"?periodoBase=2026-09&periodoComparado=2026-10",sesion);
        assertEquals("NO_CALCULABLE",resultado.path("estado").stringValue());
        assertEquals("3200",resultado.path("diferenciaLitros").stringValue());
        assertTrue(resultado.path("diferenciaCostoEstimado").isNull());
        assertTrue(resultado.path("mismaVersionTarifaria").isNull());
        assertEquals("SIN_TARIFA_COMPATIBLE",resultado.at("/base/estimacion/estado").stringValue());
    }

    @Test
    void comparacionNoRestaSubtotalesCuandoFaltanConceptosTarifarios() throws Exception {
        var sesion=prepararComparacion(10000,13200);
        guardarTarifaComparacion(new BigDecimal("1.50"),null,null);
        var resultado=consultarJson(COMPARACION+"?periodoBase=2026-09&periodoComparado=2026-10",sesion);
        assertEquals("NO_CALCULABLE",resultado.path("estado").stringValue());
        assertEquals("CONCEPTOS_INCOMPLETOS",resultado.at("/base/estimacion/estado").stringValue());
        assertEquals("20.00",resultado.at("/base/estimacion/desglose/subtotalConocido").stringValue());
        assertTrue(resultado.path("diferenciaCostoEstimado").isNull());
        assertTrue(resultado.path("mismaVersionTarifaria").booleanValue());
    }

    @Test
    void comparacionConTarifasDistintasExponeLaCausaAunqueElConsumoSeaIgual() throws Exception {
        var sesion=prepararComparacion(10000,10000);
        var septiembre=LocalDate.of(2026,9,1);var octubre=LocalDate.of(2026,10,1);
        var primera=versionComparacion(1,septiembre,new BigDecimal("2.50"),BigDecimal.ZERO,BigDecimal.ZERO);
        var segunda=versionComparacion(2,octubre,new BigDecimal("3.30"),BigDecimal.ZERO,BigDecimal.ZERO);
        tarifas.guardar(new HistorialTarifario("empresa-agua",new CodigoSuministro("000101"),List.of(
            new HistorialTarifario.Asignacion(primera,octubre,septiembre,octubre),
            new HistorialTarifario.Asignacion(segunda,null,octubre,null))),AHORA);
        var resultado=consultarJson(COMPARACION+"?periodoBase=2026-09&periodoComparado=2026-10",sesion);
        assertEquals("COMPLETA",resultado.path("estado").stringValue());
        assertEquals("0",resultado.path("diferenciaLitros").stringValue());
        assertEquals("8.00",resultado.path("diferenciaCostoEstimado").stringValue());
        assertFalse(resultado.path("mismaVersionTarifaria").booleanValue());
        assertEquals(1,resultado.at("/base/estimacion/tarifa/versionTarifa").intValue());
        assertEquals(2,resultado.at("/comparado/estimacion/tarifa/versionTarifa").intValue());
        assertEquals("1",resultado.path("revisionTarifaria").stringValue());
    }

    @Test
    void comparacionRespetaElCalendarioMensualConfigurado() throws Exception {
        instantePrueba.set(Instant.parse("2026-10-20T13:00:00Z"));
        var admin=iniciarAdminTarifas();
        enviar("PUT",PERIODOS,reglaPeriodo(0,"2026-11",5),admin,200);
        instantePrueba.set(AHORA);
        var sesion=token(enviar("POST",CONSULTA+"/sesiones",SOLICITUD,null,201));
        incorporarIntervalo("100","2026-10-01T05:00:00Z","2026-11-05T05:00:00Z",1000);
        incorporarIntervalo("101","2026-11-05T05:00:00Z","2026-11-11T05:00:00Z",600);
        guardarTarifaComparacion(new BigDecimal("2.50"),BigDecimal.ZERO,BigDecimal.ZERO);
        var resultado=consultarJson(COMPARACION,sesion);
        assertEquals("2026-11-05T05:00:00Z",resultado.at("/comparado/estimacion/inicioMes").stringValue());
        assertEquals("3024000",resultado.at("/base/duracionPeriodoSegundos").stringValue());
        assertEquals("PARCIAL",resultado.path("estado").stringValue());
        assertEquals("-1.00",resultado.path("diferenciaCostoEstimado").stringValue());
    }

    @Test
    void comparacionNoAdmiteUnPeriodoCivilQueElCalendarioAunNoInicia() throws Exception {
        instantePrueba.set(Instant.parse("2026-10-20T13:00:00Z"));
        var admin=iniciarAdminTarifas();
        enviar("PUT",PERIODOS,reglaPeriodo(0,"2026-11",5),admin,200);
        instantePrueba.set(Instant.parse("2026-11-02T13:00:00Z"));
        var sesion=token(enviar("POST",CONSULTA+"/sesiones",SOLICITUD,null,201));
        enviar("GET",COMPARACION+"?periodoBase=2026-10&periodoComparado=2026-11",null,sesion,400);
    }

    @Test
    void comparacionDeCrucesMensualesNoDistribuyeLosLitrosDesconocidos() throws Exception {
        var sesion=token(enviar("POST",CONSULTA+"/sesiones",SOLICITUD,null,201));
        incorporarIntervalo("100","2026-09-01T05:00:00Z","2026-09-30T05:00:00Z",1000);
        incorporarIntervalo("101","2026-09-30T05:00:00Z","2026-10-02T05:00:00Z",400);
        incorporarIntervalo("102","2026-10-02T05:00:00Z","2026-11-01T05:00:00Z",2000);
        guardarTarifaComparacion(new BigDecimal("2.50"),BigDecimal.ZERO,BigDecimal.ZERO);
        var resultado=consultarJson(COMPARACION+"?periodoBase=2026-09&periodoComparado=2026-10",sesion);
        assertEquals("PARCIAL",resultado.path("estado").stringValue());
        assertEquals("1000",resultado.path("diferenciaLitros").stringValue());
        assertEquals("2.50",resultado.path("diferenciaCostoEstimado").stringValue());
        assertEquals("INTERVALO_CRUZA_LIMITE",resultado.at("/base/estimacion/consumo/motivo").stringValue());
        assertEquals("INTERVALO_CRUZA_LIMITE",resultado.at("/comparado/estimacion/consumo/motivo").stringValue());
    }

    @Test
    void comparacionSinLecturasOConCalendarioIndisponibleInformaSuEstado() throws Exception {
        var sesion=token(enviar("POST",CONSULTA+"/sesiones",SOLICITUD,null,201));
        var resultado=consultarJson(COMPARACION+"?periodoBase=2025-11&periodoComparado=2026-11",sesion);
        assertEquals("NO_CALCULABLE",resultado.path("estado").stringValue());
        assertTrue(resultado.path("diferenciaLitros").isNull());
        assertTrue(resultado.path("diferenciaCostoEstimado").isNull());
        assertTrue(resultado.path("mismaDuracionTramo").isNull());
        jdbc.execute("DROP TABLE publicaciones_periodos_mensuales");
        comprobarProblema(enviar("GET",COMPARACION,null,sesion,503),503);
    }

    @ParameterizedTest
    @ValueSource(strings={"?periodoBase=2026-10","?periodoComparado=2026-10",
        "?periodoBase=&periodoComparado=2026-10","?periodoBase=2026-1&periodoComparado=2026-10",
        "?periodoBase=2026-13&periodoComparado=2026-10","?periodoBase=0999-12&periodoComparado=2026-10",
        "?periodoBase=2026-09&periodoComparado=2026-12","?periodoBase=2026-12&periodoComparado=2026-09",
        "?periodoBase=2025-09&periodoComparado=2026-11","?periodoBase=2026-11&periodoComparado=2025-09",
        "?periodoBase=2026-09&periodoBase=2026-10&periodoComparado=2026-10"})
    void comparacionRechazaPeriodosMalFormadosIncompletosFuturosOExcesivos(String parametros) throws Exception {
        var sesion=token(enviar("POST",CONSULTA+"/sesiones",SOLICITUD,null,201));
        comprobarProblema(enviar("GET",COMPARACION+parametros,null,sesion,400),400);
    }

    private String prepararComparacion(long septiembre,long octubre) throws Exception {
        var sesion=token(enviar("POST",CONSULTA+"/sesiones",SOLICITUD,null,201));
        incorporarLectura("100","2026-09-01T05:00:00Z",0);
        incorporarLectura("101","2026-10-01T05:00:00Z",septiembre);
        incorporarLectura("102","2026-11-01T05:00:00Z",septiembre+octubre);
        return sesion;
    }

    private void guardarTarifaComparacion(BigDecimal agua,BigDecimal alcantarillado,BigDecimal igv) {
        var inicio=LocalDate.of(2026,9,1);
        var version=versionComparacion(1,inicio,agua,alcantarillado,igv);
        tarifas.guardar(new HistorialTarifario("empresa-agua",new CodigoSuministro("000101"),List.of(
            new HistorialTarifario.Asignacion(version,null,inicio,null))),instantePrueba.get());
    }

    private static VersionTarifaria versionComparacion(int version,LocalDate desde,BigDecimal agua,BigDecimal alcantarillado,BigDecimal igv) {
        return new VersionTarifaria("COMPARACION-PRUEBA",version,"Demostración",desde,new BigDecimal("5.00"),igv,
            List.of(new VersionTarifaria.Tramo(BigDecimal.ZERO,null,agua,alcantarillado)));
    }

    private void guardarTarifaIntervalos() {
        var inicio=LocalDate.parse("2026-10-01");
        var tarifa=new VersionTarifaria("INTERVALOS-PRUEBA",1,"Demostración",inicio,
            new BigDecimal("5.00"),BigDecimal.ZERO,List.of(tramoCosto("0",null,"2.50","0")));
        tarifas.guardar(new HistorialTarifario("empresa-agua",new CodigoSuministro("000101"),List.of(
            new HistorialTarifario.Asignacion(tarifa,null,inicio,null))),instantePrueba.get());
    }

    private void incorporarIntervalo(String id,String inicio,String fin,long litros) {
        var codigo=new CodigoSuministro("000101");
        var lectura=new LecturaIntervalo("empresa-agua",id,codigo,"1",Instant.parse(inicio),Instant.parse(fin),litros);
        assertEquals(new ResultadoIncorporacion(1,0,0),repositorioLecturas.incorporar(
            new LoteLecturas("empresa-agua",codigo,List.of(lectura),id,false),instantePrueba.get()));
    }

    private void incorporarLectura(String id, String fecha, long litros) {
        String fuente = "empresa-agua";
        var codigo = new CodigoSuministro("000101");
        var lectura = new LecturaAcumulada(fuente, id, codigo, "1", Instant.parse(fecha), litros);
        var lote = new LoteLecturas(fuente, codigo, List.of(lectura), id, false);
        assertEquals(new ResultadoIncorporacion(1, 0, 0),
            repositorioLecturas.incorporar(lote, instantePrueba.get()));
    }

    private void lectura(String fuente, String id, String codigo, String fecha, long litros) {
        LocalDateTime medida = LocalDateTime.parse(fecha);
        jdbc.update("""
            INSERT INTO lecturas (fuente, id_lectura, codigo_suministro, id_medidor,
                fecha_medicion_utc, valor_litros, recibida_en_utc)
            VALUES (?, ?, ?, '1', ?, ?, ?)
            """, fuente, id, codigo, medida, litros, medida);
    }

    private void assertSinAccesos() {
        assertEquals(0, jdbc.queryForObject("SELECT COUNT(*) FROM sesiones_consulta", Integer.class));
        assertEquals(0, jdbc.queryForObject("SELECT COUNT(*) FROM suministros", Integer.class));
    }

    private String token(HttpResponse<String> respuesta) {
        return json.readTree(respuesta.body()).path("token").stringValue();
    }

    private HttpResponse<String> enviar(String metodo, String ruta, String cuerpo, String token, int estado)
            throws Exception {
        var peticion = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + puerto + ruta))
            .timeout(Duration.ofSeconds(10));
        if (token != null) {
            peticion.header("Authorization", "Bearer " + token);
        }
        if (cuerpo != null) {
            peticion.header("Content-Type", "application/json");
        }
        var respuesta = http.send(peticion.method(metodo, cuerpo == null ? HttpRequest.BodyPublishers.noBody()
            : HttpRequest.BodyPublishers.ofString(cuerpo)).build(), HttpResponse.BodyHandlers.ofString());
        assertEquals(estado, respuesta.statusCode(), respuesta.body());
        assertTrue(respuesta.headers().firstValue("Cache-Control").orElse("").contains("no-store"));
        return respuesta;
    }

    private static URI origen() {
        return URI.create("http://127.0.0.1:" + fuentes.getAddress().getPort());
    }

    private static HttpServer iniciarFuentes() {
        try {
            HttpServer servidor = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
            servidor.createContext("/api/v1/suministros/", intercambio -> {
                llamadasAgua.incrementAndGet();
                peticionAgua.set(intercambio.getRequestMethod() + " " + intercambio.getRequestURI());
                responder(intercambio, agua.get());
            });
            servidor.createContext("/api/v1/suministros/000101/tarifas", intercambio -> {
                llamadasTarifas.incrementAndGet();
                responder(intercambio, tarifasProveedor.get());
            });
            servidor.createContext("/api/v1/lecturas/corte", intercambio -> responder(intercambio,
                new Respuesta(200, "application/json", """
                    {"fuente":"empresa-agua","hastaIdLectura":"2","confirmadoHasta":"2026-12-02T06:00:00Z"}
                    """)));
            servidor.createContext("/api/v1/suministros/000101/medidores", intercambio -> responder(intercambio,
                new Respuesta(200, "application/json", """
                    {"fuente":"empresa-agua","codigoSuministro":"000101","zonaFechas":"America/Lima",
                     "medidores":[{"idMedidor":"1","fechaInstalacion":"2026-11-01","fechaRetiro":null}]}
                    """)));
            servidor.createContext("/api/v1/suministros/000101/lecturas", intercambio -> {
                String query = intercambio.getRequestURI().getRawQuery();
                String cursor = java.util.Arrays.stream(query.split("&"))
                    .filter(parametro -> parametro.startsWith("despuesDe="))
                    .map(parametro -> parametro.substring("despuesDe=".length())).findFirst().orElseThrow();
                consultasPaginasLecturas.add(cursor);
                responder(intercambio, "0".equals(cursor) ? PRIMERA_PAGINA_LECTURAS : paginaLecturasPendiente.get());
            });
            servidor.createContext("/api/v1/suministros/000101/recibos", intercambio -> {
                llamadasRecibos.incrementAndGet();
                responder(intercambio, recibosProveedor.get());
            });
            servidor.createContext("/api/v1/dni/", intercambio -> {
                llamadasIdentidad.incrementAndGet();
                peticionIdentidad.set(new PeticionIdentidad(intercambio.getRequestMethod(),
                    intercambio.getRequestURI().getRawPath(), intercambio.getRequestURI().getRawQuery(),
                    intercambio.getRequestHeaders().getFirst("Authorization")));
                responder(intercambio, identidad.get());
            });
            servidor.start();
            return servidor;
        } catch (IOException error) {
            throw new IllegalStateException("No se pudo iniciar el servidor HTTP de pruebas.", error);
        }
    }

    private static void responder(HttpExchange intercambio, Respuesta respuesta) throws IOException {
        try (intercambio) {
            byte[] bytes = respuesta.cuerpo().getBytes(StandardCharsets.UTF_8);
            intercambio.getResponseHeaders().set("Content-Type", respuesta.tipo());
            intercambio.sendResponseHeaders(respuesta.estado(), bytes.length);
            intercambio.getResponseBody().write(bytes);
        }
    }

    private static final class RelojPrueba extends Clock {
        private final ZoneId zona;

        RelojPrueba(ZoneId zona) {
            this.zona = zona;
        }

        @Override public ZoneId getZone() { return zona; }
        @Override public Clock withZone(ZoneId zona) { return new RelojPrueba(zona); }
        @Override public Instant instant() { return instantePrueba.get(); }
    }

    private record Respuesta(int estado, String tipo, String cuerpo) {}

    static class EmisorControlado implements EmisorWebPush {
        private final List<Notificacion.Clave> envios = new CopyOnWriteArrayList<>();
        private EmisorWebPush.Respuesta respuesta;

        @Override
        public String clavePublica() {
            return "clave-publica-de-prueba";
        }

        @Override
        public EmisorWebPush.Respuesta enviar(RepositorioWebPush.Reserva reserva, Instant ahora) {
            envios.add(reserva.aviso());
            return respuesta;
        }
    }

    private record PeticionIdentidad(String metodo, String ruta, String consulta, String autorizacion) {}
}
