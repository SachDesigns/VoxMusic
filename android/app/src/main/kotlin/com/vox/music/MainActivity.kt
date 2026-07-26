package com.vox.music

import android.content.Context
import android.content.Intent
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import android.provider.Settings
import com.ryanheise.audioservice.AudioServiceFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceFragmentActivity() {
    private val AUDIO_CHANNEL = "com.Vox.player/audio_devices"
    private val RINGTONE_CHANNEL = "com.vox.music/ringtone"
    private val EQ_CHANNEL = "com.vox.music/eq"

    private var equalizer: android.media.audiofx.Equalizer? = null
    private var virtualizer: android.media.audiofx.Virtualizer? = null
    private var reverb: android.media.audiofx.PresetReverb? = null

    private val DELETE_REQUEST_CODE = 1001
    private val WRITE_REQUEST_CODE = 1002
    private var pendingResult: MethodChannel.Result? = null

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == DELETE_REQUEST_CODE || requestCode == WRITE_REQUEST_CODE) {
            if (resultCode == android.app.Activity.RESULT_OK) {
                pendingResult?.success(true)
            } else {
                pendingResult?.success(false)
            }
            pendingResult = null
        }
    }

    private fun getMediaUri(path: String): android.net.Uri? {
        val uri = android.provider.MediaStore.Audio.Media.getContentUriForPath(path) ?: return null
        val cursor = contentResolver.query(
            uri,
            arrayOf(android.provider.MediaStore.MediaColumns._ID),
            android.provider.MediaStore.MediaColumns.DATA + "=?",
            arrayOf(path),
            null
        )
        if (cursor != null && cursor.moveToFirst()) {
            val idIdx = cursor.getColumnIndex(android.provider.MediaStore.MediaColumns._ID)
            if (idIdx != -1) {
                val id = cursor.getLong(idIdx)
                cursor.close()
                return android.content.ContentUris.withAppendedId(uri, id)
            }
            cursor.close()
        }
        return null
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        try {
            equalizer = android.media.audiofx.Equalizer(0, 0)
            equalizer?.enabled = true
            virtualizer = android.media.audiofx.Virtualizer(0, 0)
            virtualizer?.enabled = true
            reverb = android.media.audiofx.PresetReverb(0, 0)
            reverb?.enabled = true
        } catch (e: Exception) {}

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, EQ_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "setEqBand" -> {
                    val index = call.argument<Int>("index") ?: 0
                    val gain = call.argument<Double>("gain") ?: 0.0
                    val mB = (gain * 100).toInt().toShort()
                    try {
                        equalizer?.setBandLevel(index.toShort(), mB)
                    } catch(e: Exception) {}
                    result.success(true)
                }
                "setSurround" -> {
                    val strength = call.argument<Double>("strength") ?: 0.0
                    try {
                        virtualizer?.setStrength((strength * 1000).toInt().toShort())
                    } catch(e: Exception) {}
                    result.success(true)
                }
                "setReverb" -> {
                    val preset = call.argument<Int>("preset") ?: 0
                    try {
                        reverb?.preset = preset.toShort()
                    } catch(e: Exception) {}
                    result.success(true)
                }
                "setEqEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: true
                    try {
                        equalizer?.enabled = enabled
                        virtualizer?.enabled = enabled
                        reverb?.enabled = enabled
                    } catch(e: Exception) {}
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUDIO_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getActiveAudioDevice" -> {
                    try {
                        val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                        var deviceName = "PHONE SPEAKER"
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            val devices = audioManager.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
                            for (device in devices) {
                                if (device.type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP ||
                                    device.type == AudioDeviceInfo.TYPE_BLUETOOTH_SCO ||
                                    device.type == AudioDeviceInfo.TYPE_BLE_HEADSET) {
                                    val name = device.productName?.toString()
                                    if (!name.isNullOrEmpty()) {
                                        deviceName = name.uppercase()
                                        break
                                    } else {
                                        deviceName = "BLUETOOTH AUDIO"
                                        break
                                    }
                                } else if (device.type == AudioDeviceInfo.TYPE_WIRED_HEADPHONES ||
                                           device.type == AudioDeviceInfo.TYPE_WIRED_HEADSET ||
                                           device.type == AudioDeviceInfo.TYPE_USB_HEADSET) {
                                    deviceName = "WIRED EARBUDS"
                                }
                            }
                        }
                        result.success(deviceName)
                    } catch (e: Exception) {
                        result.success("PHONE SPEAKER")
                    }
                }
                "openConnectedDevicesSettings" -> {
                    try {
                        val intent = Intent(Settings.ACTION_BLUETOOTH_SETTINGS)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        try {
                            val fallback = Intent(Settings.ACTION_SETTINGS)
                            fallback.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(fallback)
                            result.success(true)
                        } catch (e2: Exception) {
                            result.error("ERROR", "Could not open settings", null)
                        }
                    }
                }
                "getSystemVolume" -> {
                    try {
                        val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                        val current = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
                        val max = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                        result.success(mapOf("current" to current, "max" to max))
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                "setSystemVolume" -> {
                    try {
                        val volume = call.argument<Int>("volume") ?: 0
                        val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                        audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, volume, 0)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, RINGTONE_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "setRingtone" -> {
                    try {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.error("ERROR", "Path is null", null)
                            return@setMethodCallHandler
                        }
                        
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.System.canWrite(this@MainActivity)) {
                            val intent = Intent(Settings.ACTION_MANAGE_WRITE_SETTINGS)
                            intent.data = android.net.Uri.parse("package:" + packageName)
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                            result.success(false)
                            return@setMethodCallHandler
                        }

                        val file = java.io.File(path)
                        if (!file.exists()) {
                            result.error("ERROR", "File does not exist", null)
                            return@setMethodCallHandler
                        }

                        var mediaUri = getMediaUri(path)
                        if (mediaUri == null) {
                            try {
                                val values = android.content.ContentValues()
                                values.put(android.provider.MediaStore.MediaColumns.DATA, file.absolutePath)
                                values.put(android.provider.MediaStore.MediaColumns.TITLE, file.name)
                                values.put(android.provider.MediaStore.MediaColumns.MIME_TYPE, "audio/*")
                                values.put(android.provider.MediaStore.Audio.Media.IS_RINGTONE, true)
                                val baseUri = android.provider.MediaStore.Audio.Media.getContentUriForPath(file.absolutePath)
                                if (baseUri != null) {
                                    mediaUri = contentResolver.insert(baseUri, values)
                                }
                            } catch (e: Exception) {
                                // Ignore insert exception, we'll try to use file uri
                            }
                        }

                        if (mediaUri != null) {
                            android.media.RingtoneManager.setActualDefaultRingtoneUri(this@MainActivity, android.media.RingtoneManager.TYPE_RINGTONE, mediaUri)
                            result.success(true)
                        } else {
                            result.error("ERROR", "Failed to get MediaStore URI", null)
                        }
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                "deleteSong" -> {
                    val path = call.argument<String>("path")
                    if (path == null) {
                        result.error("ERROR", "Path is null", null)
                        return@setMethodCallHandler
                    }
                    val mediaUri = getMediaUri(path)
                    if (mediaUri == null) {
                        val file = java.io.File(path)
                        if (file.exists()) {
                            try {
                                val deleted = file.delete()
                                result.success(deleted)
                            } catch(e: Exception) {
                                result.success(false)
                            }
                        } else {
                            result.success(false)
                        }
                        return@setMethodCallHandler
                    }

                    try {
                        val deletedRows = contentResolver.delete(mediaUri, null, null)
                        result.success(deletedRows > 0)
                    } catch (e: SecurityException) {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                            try {
                                val uris = listOf(mediaUri)
                                val intentSender = android.provider.MediaStore.createDeleteRequest(contentResolver, uris).intentSender
                                pendingResult = result
                                startIntentSenderForResult(intentSender, DELETE_REQUEST_CODE, null, 0, 0, 0, null)
                            } catch(ex: Exception) {
                                result.success(false)
                            }
                        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                            val recoverableException = e as? android.app.RecoverableSecurityException
                            if (recoverableException != null) {
                                pendingResult = result
                                startIntentSenderForResult(recoverableException.userAction.actionIntent.intentSender, DELETE_REQUEST_CODE, null, 0, 0, 0, null)
                            } else {
                                result.success(false)
                            }
                        } else {
                            result.success(false)
                        }
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                "requestWritePermission" -> {
                    val path = call.argument<String>("path")
                    if (path == null) {
                        result.error("ERROR", "Path is null", null)
                        return@setMethodCallHandler
                    }
                    val mediaUri = getMediaUri(path)
                    if (mediaUri == null) {
                        result.success(true)
                        return@setMethodCallHandler
                    }

                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                        try {
                            val intentSender = android.provider.MediaStore.createWriteRequest(contentResolver, listOf(mediaUri)).intentSender
                            pendingResult = result
                            startIntentSenderForResult(intentSender, WRITE_REQUEST_CODE, null, 0, 0, 0, null)
                        } catch (e: Exception) {
                            result.error("ERROR", e.message, null)
                        }
                    } else {
                        result.success(true)
                    }
                }
                "scanMedia" -> {
                    val path = call.argument<String>("path")
                    if (path != null) {
                        android.media.MediaScannerConnection.scanFile(
                            this@MainActivity,
                            arrayOf(path),
                            null
                        ) { _, _ -> }
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }
}
