package pe.nivora.nivora_frontend

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage
import java.security.MessageDigest

class NivoraMessagingService : FirebaseMessagingService() {
    override fun onMessageReceived(mensaje: RemoteMessage) {
        try {
            val validado = AvisoAndroid.desde(mensaje.data) ?: return
            val gestor = getSystemService(NotificationManager::class.java)
            if (!gestor.areNotificationsEnabled()) return
            val huella = MessageDigest.getInstance("SHA-256").digest("${validado.suministro}/${validado.id}".toByteArray())
                .joinToString("") { "%02x".format(it) }
            EstadoRecepcionAndroid.recibir(this, validado.suministro, "${validado.id}/${validado.registrada}") {
                if (Build.VERSION.SDK_INT >= 26) {
                    gestor.createNotificationChannel(NotificationChannel("nivora_avisos", "Avisos de Nivora", NotificationManager.IMPORTANCE_DEFAULT))
                }
                val abrir = PendingIntent.getActivity(this, 0,
                    Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                val constructor = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, "nivora_avisos") else Notification.Builder(this)
                val aviso = constructor.setSmallIcon(R.drawable.ic_notificacion_nivora)
                    .setContentTitle(validado.titulo).setContentText(validado.texto)
                    .setVisibility(Notification.VISIBILITY_PRIVATE).setAutoCancel(true).setContentIntent(abrir).build()
                gestor.notify(huella, 0, aviso)
            }
        } catch (_: Exception) {
            // Un mensaje inválido no inicia sesión, no muestra datos ni interrumpe el receptor.
        }
    }
    override fun onNewToken(token: String) {
        // El SDK conserva el token. Flutter lo sincroniza con el backend al
        // volver a ingresar con una recepción local ya activada. No guardar sesiones.
    }
}
