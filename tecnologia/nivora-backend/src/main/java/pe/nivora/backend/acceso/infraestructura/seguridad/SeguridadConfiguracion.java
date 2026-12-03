package pe.nivora.backend.acceso.infraestructura.seguridad;

import jakarta.servlet.DispatcherType;
import org.springframework.boot.autoconfigure.condition.ConditionalOnWebApplication;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.annotation.Order;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.AnonymousAuthenticationFilter;
import org.springframework.security.web.context.NullSecurityContextRepository;
import pe.nivora.backend.acceso.aplicacion.SesionesAdministrativas;
import pe.nivora.backend.acceso.aplicacion.SesionesConsulta;

@Configuration(proxyBeanMethods = false)
@ConditionalOnWebApplication(type = ConditionalOnWebApplication.Type.SERVLET)
public class SeguridadConfiguracion {
    @Bean
    @Order(1)
    SecurityFilterChain seguridadConsulta(HttpSecurity http, SesionesConsulta sesiones,
            RespuestaSeguridad errores) throws Exception {
        return sinEstado(http.securityMatcher("/api/v1/acceso/consulta/**"))
            .authorizeHttpRequests(a -> a
                .requestMatchers(HttpMethod.POST, "/api/v1/acceso/consulta/sesiones").permitAll()
                .requestMatchers(HttpMethod.POST, "/api/v1/acceso/consulta/notificaciones/dispositivos/*/recepcion-windows/prueba").hasRole("CONSULTA")
                .requestMatchers(HttpMethod.GET, "/api/v1/acceso/consulta/notificaciones/dispositivos/*/recepcion-windows").hasRole("CONSULTA")
                .requestMatchers(HttpMethod.PUT, "/api/v1/acceso/consulta/notificaciones/dispositivos/*/recepcion-windows").hasRole("CONSULTA")
                .requestMatchers(HttpMethod.DELETE, "/api/v1/acceso/consulta/notificaciones/dispositivos/*/recepcion-windows").hasRole("CONSULTA")
                .requestMatchers(HttpMethod.POST, "/api/v1/acceso/consulta/notificaciones/dispositivos/*/recepcion-android/prueba").hasRole("CONSULTA")
                .requestMatchers(HttpMethod.GET, "/api/v1/acceso/consulta/notificaciones/dispositivos/*/recepcion-android").hasRole("CONSULTA")
                .requestMatchers(HttpMethod.GET, "/api/v1/acceso/consulta/sesion",
                    "/api/v1/acceso/consulta/consumo-actual",
                    "/api/v1/acceso/consulta/historial",
                    "/api/v1/acceso/consulta/estadisticas",
                    "/api/v1/acceso/consulta/costos",
                    "/api/v1/acceso/consulta/comparacion",
                    "/api/v1/acceso/consulta/proyeccion",
                    "/api/v1/acceso/consulta/recibos",
                    "/api/v1/acceso/consulta/notificaciones",
                    "/api/v1/acceso/consulta/notificaciones/dispositivos/*",
                    "/api/v1/acceso/consulta/notificaciones/web-push/clave-publica").hasRole("CONSULTA")
                .requestMatchers(HttpMethod.PUT,
                    "/api/v1/acceso/consulta/notificaciones/*/leida",
                    "/api/v1/acceso/consulta/notificaciones/dispositivos/*",
                    "/api/v1/acceso/consulta/notificaciones/dispositivos/*/suscripcion",
                    "/api/v1/acceso/consulta/notificaciones/dispositivos/*/recepcion-android").hasRole("CONSULTA")
                .requestMatchers(HttpMethod.DELETE, "/api/v1/acceso/consulta/sesion",
                    "/api/v1/acceso/consulta/notificaciones/dispositivos/*/suscripcion",
                    "/api/v1/acceso/consulta/notificaciones/dispositivos/*/recepcion-android").hasRole("CONSULTA")
                .anyRequest().denyAll())
            .exceptionHandling(e -> e
                .authenticationEntryPoint((q, r, x) -> errores.escribir(q, r, 401,
                    "Sesion requerida", "Inicia una sesion de consulta."))
                .accessDeniedHandler((q, r, x) -> errores.escribir(q, r, 403,
                    "Permiso insuficiente", "La sesion no tiene permiso para realizar esta operacion.")))
            .addFilterBefore(new FiltroSesionConsulta(sesiones, errores), AnonymousAuthenticationFilter.class)
            .build();
    }

    @Bean
    @Order(2)
    SecurityFilterChain seguridad(HttpSecurity http, SesionesAdministrativas sesiones,
            RespuestaSeguridad errores) throws Exception {
        return sinEstado(http)
            .authorizeHttpRequests(a -> a
                .dispatcherTypeMatchers(DispatcherType.ERROR).permitAll()
                .requestMatchers(HttpMethod.GET, "/actuator/health", "/actuator/health/**").permitAll()
                .requestMatchers(HttpMethod.HEAD, "/actuator/health", "/actuator/health/**").permitAll()
                .requestMatchers(HttpMethod.GET, "/web-push.html", "/web-push.js", "/web-push-sw.js").permitAll()
                .requestMatchers(HttpMethod.POST, "/api/v1/acceso/administradores/sesiones").permitAll()
                .requestMatchers(HttpMethod.PUT, "/api/v1/acceso/administradores/sesion/clave").hasRole("ADMIN")
                .requestMatchers("/api/v1/acceso/administradores/sesion").hasRole("ADMIN")
                .requestMatchers("/api/v1/administracion/administradores", "/api/v1/administracion/administradores/**")
                    .hasAuthority("GESTIONAR_ADMINISTRADORES")
                .requestMatchers(HttpMethod.GET, "/api/v1/administracion/suministros",
                    "/api/v1/administracion/suministros/*/accesos").hasAuthority("CONSULTAR_ACCESOS")
                .requestMatchers(HttpMethod.GET, "/api/v1/administracion/suministros/*/tarifas",
                    "/api/v1/administracion/suministros/*/tarifas/revisiones/*").hasAuthority("GESTIONAR_TARIFAS")
                .requestMatchers(HttpMethod.PUT, "/api/v1/administracion/suministros/*/tarifas")
                    .hasAuthority("GESTIONAR_TARIFAS")
                .requestMatchers(HttpMethod.GET, "/api/v1/administracion/notificaciones/alertas-consumo")
                    .hasAuthority("GESTIONAR_ALERTAS")
                .requestMatchers(HttpMethod.PUT, "/api/v1/administracion/notificaciones/alertas-consumo")
                    .hasAuthority("GESTIONAR_ALERTAS")
                .requestMatchers(HttpMethod.GET, "/api/v1/administracion/periodos-mensuales")
                    .hasAuthority("GESTIONAR_PERIODOS")
                .requestMatchers(HttpMethod.PUT, "/api/v1/administracion/periodos-mensuales")
                    .hasAuthority("GESTIONAR_PERIODOS")
                .requestMatchers(HttpMethod.POST, "/api/v1/supervision/suministros/*/*/reintentos")
                    .hasAuthority("REINTENTAR_INTEGRACION")
                .requestMatchers("/api/v1/supervision/**").hasAuthority("SUPERVISAR_INTEGRACION")
                .anyRequest().denyAll())
            .exceptionHandling(e -> e
                .authenticationEntryPoint((q, r, x) -> errores.escribir(q, r, 401,
                    "Sesion requerida", "Inicia sesion administrativa para realizar esta consulta."))
                .accessDeniedHandler((q, r, x) -> errores.escribir(q, r, 403,
                    "Permiso insuficiente", "La sesion no tiene permiso para realizar esta operacion.")))
            .addFilterBefore(new FiltroSesionAdministrativa(sesiones, errores), AnonymousAuthenticationFilter.class)
            .build();
    }

    private static HttpSecurity sinEstado(HttpSecurity http) throws Exception {
        // La API autentica las solicitudes mediante la cabecera Bearer.
        return http
            .csrf(AbstractHttpConfigurer::disable)
            .formLogin(AbstractHttpConfigurer::disable)
            .httpBasic(AbstractHttpConfigurer::disable)
            .logout(AbstractHttpConfigurer::disable)
            .requestCache(AbstractHttpConfigurer::disable)
            .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .securityContext(s -> s.securityContextRepository(new NullSecurityContextRepository()));
    }
}
