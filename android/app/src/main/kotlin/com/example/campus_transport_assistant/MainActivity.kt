package com.example.campus_transport_assistant

import android.app.*
import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun onNewIntent(intent: Intent) {
        setIntent(intent)
        super.onNewIntent(intent)
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "campus/reminders")
            .setMethodCallHandler { call, result ->
                if (call.method == "opened") {
                    val route = intent.getStringExtra("openRoute")
                    intent.removeExtra("openRoute")
                    result.success(route)
                    return@setMethodCallHandler
                }
                val id = call.argument<String>("id")
                if (id.isNullOrBlank()) {
                    result.error("route", "Missing route", null)
                    return@setMethodCallHandler
                }
                val alarms = getSystemService(AlarmManager::class.java)
                val notifications = getSystemService(NotificationManager::class.java)
                val alarm = Intent(this, RideReceiver::class.java).setAction(id)
                    .putExtra("number", call.argument<String>("number"))
                val pending = PendingIntent.getBroadcast(this, 0, alarm,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
                try {
                    when (call.method) {
                        "cancel" -> {
                            alarms.cancel(pending)
                            notifications.cancel(id, 1)
                            result.success(null)
                        }
                        "schedule" -> {
                            val time = call.argument<Number>("time")!!.toLong()
                            if (Build.VERSION.SDK_INT >= 26) {
                                notifications.createNotificationChannel(NotificationChannel(
                                    "rides", "Bus reminders", NotificationManager.IMPORTANCE_DEFAULT))
                                check(notifications.getNotificationChannel("rides").importance != NotificationManager.IMPORTANCE_NONE)
                            }
                            check(notifications.areNotificationsEnabled())
                            alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, time, pending)
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: RuntimeException) {
                    result.error("alarm", "Check notification settings and retry.", null)
                }
            }
    }
}
