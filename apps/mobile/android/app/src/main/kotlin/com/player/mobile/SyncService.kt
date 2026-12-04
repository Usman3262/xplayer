package com.player.mobile

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.IBinder
import android.os.PowerManager

/**
 * Foreground "data sync" service while the panel catalog downloads. Without
 * it Android (14+ freezes cached apps within seconds) stopped the download
 * as soon as the app was minimized, and the lists stayed empty until the app
 * was reopened (user report 4 Dec). Started from Dart (app/device) when a
 * sync begins — the app is in the foreground then — and stopped when it ends.
 * Locks are capped at 30 min; Android caps dataSync time on its own too.
 */
class SyncService : Service() {
  private var wake: PowerManager.WakeLock? = null
  private var wifi: WifiManager.WifiLock? = null

  override fun onBind(intent: Intent?): IBinder? = null

  private fun appLabel(): String = applicationInfo.loadLabel(packageManager).toString()

  override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
    val title = intent?.getStringExtra(EXTRA_TITLE)?.takeIf { it.isNotBlank() } ?: appLabel()
    val text = intent?.getStringExtra(EXTRA_TEXT) ?: ""
    val notification = buildNotification(title, text)
    try {
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
        startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
      } else {
        startForeground(NOTIFICATION_ID, notification)
      }
    } catch (e: Exception) {
      // Not allowed right now (e.g. started from the background): no service.
      stopSelf()
      return START_NOT_STICKY
    }
    acquireLocks()
    return START_NOT_STICKY
  }

  /** Android 15: dataSync time used up — stop cleanly. */
  override fun onTimeout(startId: Int) {
    stopSelf()
  }

  override fun onTaskRemoved(rootIntent: Intent?) {
    stopSelf()
    super.onTaskRemoved(rootIntent)
  }

  override fun onDestroy() {
    releaseLocks()
    super.onDestroy()
  }

  private fun acquireLocks() {
    if (wake == null) {
      val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
      wake = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "app:catalogsync").apply {
        setReferenceCounted(false)
        acquire(30 * 60 * 1000L)
      }
    }
    if (wifi == null) {
      val wm = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
      @Suppress("DEPRECATION")
      wifi = wm.createWifiLock(WifiManager.WIFI_MODE_FULL_HIGH_PERF, "app:catalogsync").apply {
        setReferenceCounted(false)
        acquire()
      }
    }
  }

  private fun releaseLocks() {
    try { wake?.takeIf { it.isHeld }?.release() } catch (_: Exception) {}
    try { wifi?.takeIf { it.isHeld }?.release() } catch (_: Exception) {}
    wake = null
    wifi = null
  }

  private fun buildNotification(title: String, text: String): Notification {
    val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      nm.createNotificationChannel(
        NotificationChannel(CHANNEL_ID, "Catalog updates", NotificationManager.IMPORTANCE_LOW).apply {
          setShowBadge(false)
          setSound(null, null)
        },
      )
    }
    val open = PendingIntent.getActivity(
      this,
      1,
      Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
      PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )
    val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      Notification.Builder(this, CHANNEL_ID)
    } else {
      @Suppress("DEPRECATION")
      Notification.Builder(this)
    }
    return builder
      .setSmallIcon(R.drawable.ic_stat_notification)
      .setContentTitle(title)
      .setContentText(text)
      .setContentIntent(open)
      .setOngoing(true)
      .setProgress(0, 0, true)
      .setCategory(Notification.CATEGORY_PROGRESS)
      .build()
  }

  companion object {
    private const val CHANNEL_ID = "app_catalog_sync"
    private const val NOTIFICATION_ID = 4402
    const val EXTRA_TITLE = "title"
    const val EXTRA_TEXT = "text"

    fun start(context: Context, title: String?, text: String?) {
      val i = Intent(context, SyncService::class.java)
        .putExtra(EXTRA_TITLE, title ?: "")
        .putExtra(EXTRA_TEXT, text ?: "")
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) context.startForegroundService(i) else context.startService(i)
    }

    fun stop(context: Context) {
      context.stopService(Intent(context, SyncService::class.java))
    }
  }
}
