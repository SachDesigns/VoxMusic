package com.vox.music

import android.content.Context
import android.content.Intent
import android.database.Cursor
import android.net.Uri
import android.os.Binder
import android.provider.MediaStore
import android.widget.RemoteViews
import android.widget.RemoteViewsService

class ListWidgetService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        return ListRemoteViewsFactory(this.applicationContext, intent)
    }
}

class ListRemoteViewsFactory(private val context: Context, intent: Intent) : RemoteViewsService.RemoteViewsFactory {

    private var songList: List<SongItem> = emptyList()
    private var currentSongId: Long = -1L

    data class SongItem(val id: Long, val title: String, val artist: String, val data: String)

    override fun onCreate() {
        // Initialization if needed
    }

    override fun onDataSetChanged() {
        // Query MediaStore for songs
        val newSongList = mutableListOf<SongItem>()
        val projection = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.DATA
        )
        val widgetData = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        val sortTypeIndex = try {
            widgetData.getInt("sortType", 0)
        } catch (e: Exception) {
            try { widgetData.getLong("sortType", 0L).toInt() } catch (e2: Exception) { 0 }
        }
        
        val minDuration = try {
            widgetData.getInt("minAudioDuration", 30)
        } catch (e: Exception) {
            try { widgetData.getLong("minAudioDuration", 30L).toInt() } catch (e2: Exception) { 30 }
        } * 1000

        currentSongId = try {
            widgetData.getInt("songId", -1).toLong()
        } catch (e: Exception) {
            try { widgetData.getLong("songId", -1L) } catch (e2: Exception) { -1L }
        }

        val excludedStr = widgetData.getString("excludedFolders", "") ?: ""
        val excludedFolders = excludedStr.split(",").filter { it.isNotEmpty() }

        var selection = "${MediaStore.Audio.Media.IS_MUSIC} != 0 AND ${MediaStore.Audio.Media.DURATION} >= $minDuration"
        for (folder in excludedFolders) {
            selection += " AND ${MediaStore.Audio.Media.DATA} NOT LIKE '${folder.replace("'", "''")}%'"
        }

        val sortOrder = when (sortTypeIndex) {
            0 -> "${MediaStore.Audio.Media.TITLE} COLLATE NOCASE ASC"
            1 -> "${MediaStore.Audio.Media.TITLE} COLLATE NOCASE DESC"
            2 -> "${MediaStore.Audio.Media.DATE_ADDED} DESC"
            3 -> "${MediaStore.Audio.Media.DATE_ADDED} ASC"
            4 -> "${MediaStore.Audio.Media.DURATION} DESC"
            5 -> "${MediaStore.Audio.Media.DURATION} ASC"
            6 -> "${MediaStore.Audio.Media.ARTIST} COLLATE NOCASE ASC"
            7 -> "${MediaStore.Audio.Media.ARTIST} COLLATE NOCASE DESC"
            else -> "${MediaStore.Audio.Media.TITLE} COLLATE NOCASE ASC"
        }

        var cursor: Cursor? = null
        val identity = Binder.clearCallingIdentity()
        try {
            cursor = context.contentResolver.query(
                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
                projection,
                selection,
                null,
                sortOrder
            )
            
            if (cursor != null && cursor.moveToFirst()) {
                val idCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
                val titleCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
                val artistCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
                val dataCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)

                do {
                    val id = cursor.getLong(idCol)
                    val title = cursor.getString(titleCol) ?: "Unknown"
                    val artist = cursor.getString(artistCol) ?: "Unknown"
                    val data = cursor.getString(dataCol) ?: ""
                    
                    newSongList.add(SongItem(id, title, artist, data))
                } while (cursor.moveToNext())
            }
        } catch (e: Exception) {
            e.printStackTrace()
        } finally {
            cursor?.close()
            Binder.restoreCallingIdentity(identity)
        }
        
        songList = newSongList
    }

    override fun onDestroy() {
        // Cleanup if needed
    }

    override fun getCount(): Int {
        return songList.size
    }

    override fun getViewAt(position: Int): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_list_item)

        if (position < songList.size) {
            val song = songList[position]
            views.setTextViewText(R.id.widget_item_title, song.title)
            views.setTextViewText(R.id.widget_item_artist, song.artist)

            if (song.id == currentSongId) {
                views.setTextColor(R.id.widget_item_title, android.graphics.Color.parseColor("#FFDE00"))
                views.setTextColor(R.id.widget_item_artist, android.graphics.Color.parseColor("#FFDE00"))
            } else {
                views.setTextColor(R.id.widget_item_title, android.graphics.Color.parseColor("#FFFFFF"))
                views.setTextColor(R.id.widget_item_artist, android.graphics.Color.parseColor("#B3B3B3"))
            }

            // Intent for WidgetActionReceiver
            val fillInIntent = Intent().apply {
                putExtra("songId", song.id.toString())
            }
            views.setOnClickFillInIntent(R.id.widget_list_item_root, fillInIntent)
        }
        return views
    }

    override fun getLoadingView(): RemoteViews? {
        return null
    }

    override fun getViewTypeCount(): Int {
        return 1
    }

    override fun getItemId(position: Int): Long {
        return position.toLong()
    }

    override fun hasStableIds(): Boolean {
        return true
    }
}
