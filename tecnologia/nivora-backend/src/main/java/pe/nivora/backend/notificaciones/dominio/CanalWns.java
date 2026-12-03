package pe.nivora.backend.notificaciones.dominio;

import java.net.URI;
import java.util.Locale;

/** Direccion privada de entrega WNS. Nunca se incluye en diagnosticos. */
public record CanalWns(String valor) {
    public CanalWns {
        if (valor == null || valor.isBlank() || valor.length() > 4096 ||
            valor.chars().anyMatch(c -> c <= 32 || c >= 127)) throw new IllegalArgumentException("Canal Windows no valido.");
        try {
            var uri = URI.create(valor);
            var host = uri.getHost();
            if (!"https".equalsIgnoreCase(uri.getScheme()) || host == null ||
                !host.toLowerCase(Locale.ROOT).matches("[a-z0-9.-]+\\.notify\\.windows\\.com") ||
                uri.getRawUserInfo() != null || uri.getRawFragment() != null ||
                (uri.getPort() != -1 && uri.getPort() != 443) ||
                uri.getRawQuery() == null || uri.getRawQuery().isEmpty()) throw new IllegalArgumentException();
            valor = "https://" + host.toLowerCase(Locale.ROOT) +
                (uri.getRawPath().isEmpty() ? "/" : uri.getRawPath()) + "?" + uri.getRawQuery();
        } catch (IllegalArgumentException error) { throw new IllegalArgumentException("Canal Windows no valido."); }
    }
    @Override public String toString() { return "CanalWns[oculto]"; }
}
