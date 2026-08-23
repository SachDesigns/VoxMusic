package com.vox.music

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.util.Log
import android.view.KeyEvent
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin

class ListWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        fun updateAppWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
            val widgetData = HomeWidgetPlugin.getData(context)
            val views = RemoteViews(context.packageName, R.layout.widget_list)

            // 1. Update Controls Header
            val title = widgetData.getString("title", "No Song Playing")
            val artist = widgetData.getString("artist", "Open app to play music")
            val isPlaying = widgetData.getBoolean("isPlaying", false)
            val progress = widgetData.getInt("progress", 0)
            val songId = try {
                widgetData.getLong("songId", -1L)
            } catch (e: ClassCastException) {
                widgetData.getInt("songId", -1).toLong()
            }

            views.setTextViewText(R.id.widget_song_title, title)
            views.setTextViewText(R.id.widget_song_artist, artist)
            views.setProgressBar(R.id.widget_progress, 100, progress, false)
            Log.d("VoxWidget", "updateAppWidget: title=$title, artist=$artist, isPlaying=$isPlaying, progress=$progress, songId=$songId")

            if (songId != -1L && songId != 0L) {
                val bitmap = getAlbumArtBitmap(context, songId)
                if (bitmap != null) {
                    views.setImageViewBitmap(R.id.widget_album_art, bitmap)
                } else {
                    views.setImageViewResource(R.id.widget_album_art, android.R.color.transparent)
                }
            } else {
                views.setImageViewResource(R.id.widget_album_art, android.R.color.transparent)
            }

            if (isPlaying) {
                views.setImageViewResource(R.id.widget_btn_play_pause, R.drawable.pause)
            } else {
                views.setImageViewResource(R.id.widget_btn_play_pause, R.drawable.play)
            }

            views.setOnClickPendingIntent(R.id.widget_btn_play_pause, 
                getActionPendingIntent(context, "com.vox.music.ACTION_MEDIA_PLAY_PAUSE", KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE))

            views.setOnClickPendingIntent(R.id.widget_btn_next, 
                getActionPendingIntent(context, "com.vox.music.ACTION_MEDIA_NEXT", KeyEvent.KEYCODE_MEDIA_NEXT))

            views.setOnClickPendingIntent(R.id.widget_btn_prev, 
                getActionPendingIntent(context, "com.vox.music.ACTION_MEDIA_PREV", KeyEvent.KEYCODE_MEDIA_PREVIOUS))

            val appIntent = Intent(context, MainActivity::class.java)
            val appPendingIntent = PendingIntent.getActivity(context, 0, appIntent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            views.setOnClickPendingIntent(R.id.widget_album_art, appPendingIntent)

            // 2. Setup List View
            val intent = Intent(context, ListWidgetService::class.java).apply {
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
            }
            views.setRemoteAdapter(R.id.widget_list_view, intent)
            views.setEmptyView(R.id.widget_list_view, R.id.widget_empty_view)

            val clickIntent = Intent(context, WidgetActionReceiver::class.java).apply {
                action = "com.vox.music.ACTION_PLAY_SONG"
            }
            val flags = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.S) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            val clickPendingIntent = PendingIntent.getBroadcast(
                context,
                1,
                clickIntent,
                flags
            )
            views.setPendingIntentTemplate(R.id.widget_list_view, clickPendingIntent)

            val currentSongIndex = try {
                widgetData.getInt("currentSongIndex", -1)
            } catch (e: Exception) {
                try { widgetData.getLong("currentSongIndex", -1L).toInt() } catch (e2: Exception) { -1 }
            }

            if (currentSongIndex >= 0 && android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.S) {
                try {
                    views.setScrollPosition(R.id.widget_list_view, currentSongIndex)
                } catch (e: Exception) {
                    Log.e("VoxWidget", "Failed to scroll list view: $e")
                }
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
            appWidgetManager.notifyAppWidgetViewDataChanged(appWidgetId, R.id.widget_list_view)
        }

        private var cachedSongId: Long = -1L
        private var cachedBitmap: android.graphics.Bitmap? = null

        private fun getAlbumArtBitmap(context: Context, songId: Long): android.graphics.Bitmap? {
            if (songId == cachedSongId && cachedBitmap != null) {
                return cachedBitmap
            }
            try {
                var bitmap: android.graphics.Bitmap? = null
                val uri = android.content.ContentUris.withAppendedId(android.provider.MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, songId)
                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.Q) {
                    bitmap = context.contentResolver.loadThumbnail(uri, android.util.Size(200, 200), null)
                } else {
                    val projection = arrayOf(android.provider.MediaStore.Audio.Media.ALBUM_ID)
                    context.contentResolver.query(uri, projection, null, null, null)?.use { cursor ->
                        if (cursor.moveToFirst()) {
                            val albumId = cursor.getLong(0)
                            val artworkUri = android.content.ContentUris.withAppendedId(android.net.Uri.parse("content://media/external/audio/albumart"), albumId)
                            bitmap = android.provider.MediaStore.Images.Media.getBitmap(context.contentResolver, artworkUri)
                        }
                    }
                }
                if (bitmap != null) {
                    val rounded = getRoundedCornerBitmap(context, bitmap, 12f)
                    cachedSongId = songId
                    cachedBitmap = rounded
                    return rounded
                }
            } catch (e: Exception) {
                // Ignore exceptions (like missing album art)
            }
            return null
        }

        private fun getRoundedCornerBitmap(context: Context, bitmap: android.graphics.Bitmap, radiusDp: Float): android.graphics.Bitmap {
            val radiusPx = radiusDp * context.resources.displayMetrics.density
            val output = android.graphics.Bitmap.createBitmap(bitmap.width, bitmap.height, android.graphics.Bitmap.Config.ARGB_8888)
            val canvas = android.graphics.Canvas(output)

            val paint = android.graphics.Paint()
            val rect = android.graphics.Rect(0, 0, bitmap.width, bitmap.height)
            val rectF = android.graphics.RectF(rect)

            paint.isAntiAlias = true
            canvas.drawARGB(0, 0, 0, 0)
            paint.color = -0xbdbdbe // Any solid color
            canvas.drawRoundRect(rectF, radiusPx, radiusPx, paint)

            paint.xfermode = android.graphics.PorterDuffXfermode(android.graphics.PorterDuff.Mode.SRC_IN)
            canvas.drawBitmap(bitmap, rect, rect, paint)

            return output
        }

        private fun getActionPendingIntent(context: Context, actionString: String, keycode: Int): PendingIntent {
            val intent = Intent(context, WidgetActionReceiver::class.java).apply {
                action = actionString
                putExtra("KEYCODE", keycode)
            }
            val flags = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            return PendingIntent.getBroadcast(context, keycode, intent, flags)
        }
    }
}
