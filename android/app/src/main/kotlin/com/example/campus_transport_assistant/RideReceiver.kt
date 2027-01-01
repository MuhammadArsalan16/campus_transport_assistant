package com.example.campus_transport_assistant

import android.app.*
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

class RideReceiver : BroadcastReceiver() {
    @Suppress("DEPRECATION")
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.action ?: return
        val number = intent.getStringExtra("number") ?: return
        val manager = context.getSystemService(NotificationManager::class.java)
        if (!manager.areNotificationsEnabled()) return
        val launch = Intent(context, MainActivity::class.java).setAction(id)
            .putExtra("openRoute", id)
            .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        val open = PendingIntent.getActivity(context, 0, launch,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, "rides")
            else Notification.Builder(context)
        val note = builder.setSmallIcon(R.drawable.bus)
            .setContentTitle("Bus reminder • $number")
            .setContentText("Check your pickup point and departure time.")
            .setContentIntent(open).setAutoCancel(true)
            .setVisibility(Notification.VISIBILITY_PRIVATE).build()
        try {
            manager.notify(id, 1, note)
        } catch (_: SecurityException) {
            // Permission may have been revoked between scheduling and delivery.
        }
    }
}
