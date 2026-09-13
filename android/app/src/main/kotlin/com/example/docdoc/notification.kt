package com.example.docdoc

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import androidx.core.app.NotificationCompat

object Notifications {
    const val NOTIFICATION_ID_BACKGROUND_SERVICE = 1
    const val CHANNEL_ID_CHIME = "docdoc_chime"

    private const val CHANNEL_ID_BACKGROUND_SERVICE = "test_channel"
    private const val CHIME_RESOURCE = "elevenlabs_positive_chime_for_accepted_user_input"

    fun createNotificationChannels(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

            val soundUri: Uri = Uri.parse(
                "android.resource://${context.packageName}/raw/$CHIME_RESOURCE"
            )
            val audioAttributes = AudioAttributes.Builder()
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                .build()

            val chimeChannel = NotificationChannel(
                CHANNEL_ID_CHIME,
                "DocDoc notifications",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Notifications with custom chime"
                setSound(soundUri, audioAttributes)
                enableVibration(true)
            }
            manager.createNotificationChannel(chimeChannel)

            val backgroundChannel = NotificationChannel(
                CHANNEL_ID_BACKGROUND_SERVICE,
                "Background Service",
                NotificationManager.IMPORTANCE_HIGH
            )
            manager.createNotificationChannel(backgroundChannel)
        }
    }

    fun buildForegroundNotification(context: Context): Notification {
        return NotificationCompat
            .Builder(context, CHANNEL_ID_BACKGROUND_SERVICE)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Background Service")
            .setContentText("Keeps app process on foreground.")
            .build()
    }
}
