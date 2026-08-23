package com.vox.music

import android.appwidget.AppWidgetManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.util.Log
import android.view.KeyEvent

class WidgetActionReceiver : BroadcastReceiver() {

    companion object {
        private const val TAG = "VoxWidget"
    }

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        Log.d(TAG, "WidgetActionReceiver onReceive: action=$action")

        // For media controls: dispatch via AudioManager (system-level, reliable)
        if (action.startsWith("com.vox.music.ACTION_MEDIA_")) {
            val keyCode = intent.getIntExtra("KEYCODE", KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE)
            Log.d(TAG, "Dispatching media key: $keyCode")
            val eventTime = android.os.SystemClock.uptimeMillis()
            val componentName = ComponentName(context, "com.ryanheise.audioservice.MediaButtonReceiver")
            
            val downIntent = Intent(Intent.ACTION_MEDIA_BUTTON).apply {
                component = componentName
                putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(eventTime, eventTime, KeyEvent.ACTION_DOWN, keyCode, 0))
            }
            context.sendBroadcast(downIntent)
            
            val upIntent = Intent(Intent.ACTION_MEDIA_BUTTON).apply {
                component = componentName
                putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(eventTime, eventTime, KeyEvent.ACTION_UP, keyCode, 0))
            }
            context.sendBroadcast(upIntent)
            Log.d(TAG, "Media key explicit broadcast sent successfully")

            // After media command, update the widget after a short delay 
            // to let audio_service process the command
            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                triggerWidgetRefresh(context)
            }, 500)
            return
        }

        if (action == "com.vox.music.ACTION_TOGGLE_FAVORITE") {
            val songId = intent.getStringExtra("songId") ?: return
            val prefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
            prefs.edit().putString("pending_widget_favorite_id", songId).apply()
            
            val eventTime = android.os.SystemClock.uptimeMillis()
            val componentName = ComponentName(context, "com.ryanheise.audioservice.MediaButtonReceiver")
            val downIntent = Intent(Intent.ACTION_MEDIA_BUTTON).apply {
                component = componentName
                putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(eventTime, eventTime, KeyEvent.ACTION_DOWN, KeyEvent.KEYCODE_MEDIA_NEXT, 0))
            }
            context.sendBroadcast(downIntent)
            
            val upIntent = Intent(Intent.ACTION_MEDIA_BUTTON).apply {
                component = componentName
                putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(eventTime, eventTime, KeyEvent.ACTION_UP, KeyEvent.KEYCODE_MEDIA_NEXT, 0))
            }
            context.sendBroadcast(upIntent)
            
            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                triggerWidgetRefresh(context)
            }, 500)
            return
        }

        // For list item tap: write songId and send PLAY command
        if (action == "com.vox.music.ACTION_PLAY_SONG") {
            val songId = intent.getStringExtra("songId") ?: return
            
            // Save the pending song ID in HomeWidget preferences (same file Flutter reads)
            val prefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
            prefs.edit().putString("pending_widget_song_id", songId).apply()

            // Dispatch PLAY via explicit broadcast
            val eventTime = android.os.SystemClock.uptimeMillis()
            val componentName = ComponentName(context, "com.ryanheise.audioservice.MediaButtonReceiver")
            
            val downIntent = Intent(Intent.ACTION_MEDIA_BUTTON).apply {
                component = componentName
                putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(eventTime, eventTime, KeyEvent.ACTION_DOWN, KeyEvent.KEYCODE_MEDIA_NEXT, 0))
            }
            context.sendBroadcast(downIntent)

            val upIntent = Intent(Intent.ACTION_MEDIA_BUTTON).apply {
                component = componentName
                putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(eventTime, eventTime, KeyEvent.ACTION_UP, KeyEvent.KEYCODE_MEDIA_NEXT, 0))
            }
            context.sendBroadcast(upIntent)
            Log.d(TAG, "List tap: Sent explicit PLAY broadcast")

            // Refresh widget after a delay
            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                triggerWidgetRefresh(context)
            }, 1000)
        }
    }

    private fun triggerWidgetRefresh(context: Context) {
        Log.d(TAG, "triggerWidgetRefresh called")
        val manager = AppWidgetManager.getInstance(context)
        val component = ComponentName(context, ListWidgetProvider::class.java)
        val ids = manager.getAppWidgetIds(component)
        Log.d(TAG, "Widget IDs found: ${ids.joinToString()}")
        
        // Read current data to see what we have
        val prefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        val title = prefs.getString("title", "N/A")
        val isPlaying = prefs.getBoolean("isPlaying", false)
        Log.d(TAG, "Current widget data: title=$title, isPlaying=$isPlaying")
        
        for (id in ids) {
            Log.d(TAG, "Updating widget ID: $id")
            ListWidgetProvider.updateAppWidget(context, manager, id)
        }
        
        val simpleComponent = ComponentName(context, SimpleWidgetProvider::class.java)
        val simpleIds = manager.getAppWidgetIds(simpleComponent)
        for (id in simpleIds) {
            SimpleWidgetProvider.updateAppWidget(context, manager, id)
        }
        Log.d(TAG, "triggerWidgetRefresh done")
    }
}
