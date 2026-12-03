package pe.nivora.nivora_frontend

import java.text.SimpleDateFormat
import java.util.Locale
import java.util.TimeZone

/** Solo los mensajes validados llegan al presentador nativo. No depende de Android. */
data class AvisoAndroid(val suministro: String, val id: String, val registrada: Long, val titulo: String, val texto: String) {
    companion object {
        fun desde(datos: Map<String, String>): AvisoAndroid? {
            val suministro = datos["suministro"] ?: return null
            val tipo = datos["tipo"] ?: return null
            val periodo = datos["periodo"] ?: return null
            val id = datos["id"] ?: return null
            if (datos["v"] != "1" || !suministro.matches(Regex("[0-9]{1,20}")) ||
                !periodo.matches(Regex("[1-9][0-9]{3}-(0[1-9]|1[0-2])"))) return null
            if (tipo == "PRUEBA") {
                if (!id.matches(Regex("PRUEBA:[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}"))) return null
            } else if (tipo !in setOf("ALERTA_CONSUMO", "RECIBO_DISPONIBLE") || id != "$tipo:$periodo") return null
            val fecha = datos["registradaEn"] ?: return null
            val formato = Regex("^([1-9][0-9]{3}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2})(?:[.]([0-9]{1,9}))?Z$").matchEntire(fecha) ?: return null
            val lector = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'", Locale.ROOT).apply {
                timeZone = TimeZone.getTimeZone("UTC"); isLenient = false
            }
            val registrada = try {
                (lector.parse(formato.groupValues[1] + "Z") ?: return null).time +
                    formato.groupValues[2].padEnd(3, '0').take(3).toLong()
            } catch (_: java.text.ParseException) { return null }
            val titulo = when (tipo) {
                "PRUEBA" -> "Nivora: aviso de prueba"
                "ALERTA_CONSUMO" -> "Nuevo aviso de consumo"
                else -> "Tu recibo está disponible"
            }
            val texto = if (tipo == "PRUEBA") "Este aviso comprueba la recepción en este celular. No es un recibo ni una alerta de consumo."
                else "Abre Nivora para consultar el detalle."
            return AvisoAndroid(suministro, id, registrada, titulo, texto)
        }
    }
}
