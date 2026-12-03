package pe.nivora.nivora_frontend

import android.content.Context
import java.io.File
import org.json.JSONObject

/** Sin copia de seguridad: no copia autorizaciones a otra instalación. */
object EstadoRecepcionAndroid {
    private fun validar(suministro: String) {
        require(suministro.matches(Regex("[0-9]{1,20}")))
    }
    private fun archivo(contexto: Context, suministro: String): File {
        validar(suministro)
        return File(contexto.noBackupFilesDir, "recepcion-fcm-$suministro")
    }
    @Synchronized fun guardar(contexto: Context, suministro: String, habilitada: Boolean) {
        val destino = archivo(contexto, suministro)
        if (!habilitada) {
            if (destino.exists()) check(destino.delete())
            return
        }
        if (destino.exists()) return // Renovar el token conserva el corte y la deduplicación.
        escribir(destino, JSONObject().put("vistos", JSONObject()))
    }
    @Synchronized fun habilitada(contexto: Context, suministro: String): Boolean = archivo(contexto, suministro).exists()
    @Synchronized fun recibir(contexto: Context, suministro: String, clave: String, mostrar: () -> Unit) {
        val destino = archivo(contexto, suministro)
        if (!destino.exists()) return
        val datos = JSONObject(destino.readText())
        val vistos = datos.getJSONObject("vistos")
        if (vistos.has(clave)) return
        // Mostrar y persistir dentro del mismo monitor evita carreras entre mensajes.
        mostrar()
        vistos.put(clave, System.currentTimeMillis())
        while (vistos.length() > 128) {
            val masAntiguo = vistos.keys().asSequence().minByOrNull { vistos.getLong(it) } ?: break
            vistos.remove(masAntiguo)
        }
        escribir(destino, datos)
    }
    private fun escribir(destino: File, datos: JSONObject) {
        val temporal = File(destino.parentFile, destino.name + ".tmp")
        temporal.writeText(datos.toString())
        check(temporal.renameTo(destino))
    }
}
