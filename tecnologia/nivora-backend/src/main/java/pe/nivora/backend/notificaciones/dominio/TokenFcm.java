package pe.nivora.backend.notificaciones.dominio;

/** Identificador opaco de transporte; no autoriza consultas ni administración. */
public record TokenFcm(String valor) {
    public TokenFcm {
        if (valor == null || !valor.matches("[A-Za-z0-9_:.\\-]{20,4096}")) {
            throw new IllegalArgumentException("El token de recepción no tiene el formato admitido.");
        }
    }
    @Override public String toString() { return "TokenFcm[oculto]"; }
}
