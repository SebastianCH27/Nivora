package pe.nivora.nivora_frontend

import org.junit.Assert.*
import org.junit.Test

class AvisoAndroidTest {
    private fun datos(tipo: String = "PRUEBA") = mapOf("v" to "1", "suministro" to "13100390", "tipo" to tipo,
        "periodo" to "2026-12", "registradaEn" to "2026-12-02T12:00:00.123456Z",
        "id" to if (tipo == "PRUEBA") "PRUEBA:9803fb6e-a96e-4de0-aa6b-0f4c90c9dd0e" else "$tipo:2026-12")
    @Test fun pruebaTieneIdentidadYTextoPropiosSinSuplantarUnRecibo() {
        val aviso = AvisoAndroid.desde(datos())!!
        assertEquals("Nivora: aviso de prueba", aviso.titulo)
        assertEquals("13100390", aviso.suministro)
        assertEquals(1796212800123L, aviso.registrada)
        assertTrue(aviso.texto.contains("No es un recibo"))
    }
    @Test fun conservaLosDosAvisosDeNegocio() {
        for (tipo in listOf("ALERTA_CONSUMO", "RECIBO_DISPONIBLE")) {
            val aviso = AvisoAndroid.desde(datos(tipo))!!
            assertFalse(aviso.titulo.contains("prueba"))
            assertEquals("Abre Nivora para consultar el detalle.", aviso.texto)
        }
    }
    @Test fun rechazaIdentidadIncoherenteOTipoDesconocido() {
        for (cambio in listOf(mapOf("tipo" to "OTRO"), mapOf("id" to "RECIBO_DISPONIBLE:2026-12"),
            mapOf("id" to "PRUEBA:cualquiertexto"), mapOf("v" to "2"), mapOf("suministro" to "abc"))) {
            assertNull(AvisoAndroid.desde(datos() + cambio))
        }
        assertNull(AvisoAndroid.desde(datos("RECIBO_DISPONIBLE") + mapOf("id" to "RECIBO_DISPONIBLE:2026-11")))
    }
    @Test fun rechazaFechasInvalidasYMensajesIncompletos() {
        for (fecha in listOf("2026-02-30T12:00:00Z", "2026-12-02T25:00:00Z", "2026-12-02T12:00:00-05:00"))
            assertNull(AvisoAndroid.desde(datos() + mapOf("registradaEn" to fecha)))
        assertNull(AvisoAndroid.desde(datos() + mapOf("periodo" to "2026-13")))
        for (clave in datos().keys) assertNull(AvisoAndroid.desde(datos() - clave))
    }
}
