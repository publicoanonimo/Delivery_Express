package com.example.proyco

import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Intent
import android.net.Uri
import androidx.core.content.FileProvider
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel
import java.io.File

private const val WHATSAPP_SHARE_CHANNEL = "bo.gob.correos.deliveryexpress/whatsapp_share"

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            WHATSAPP_SHARE_CHANNEL,
        ).setMethodCallHandler { call, result ->
            if (call.method != "shareReceiptToWhatsApp") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            val bytes = call.argument<ByteArray>("bytes")
            val fileName = call.argument<String>("fileName")
            if (bytes == null || fileName.isNullOrBlank()) {
                result.error("INVALID_SHARE_DATA", "Faltan datos del comprobante.", null)
                return@setMethodCallHandler
            }

            try {
                val shareDirectory = File(
                    File(cacheDir, "whatsapp_shares"),
                    System.currentTimeMillis().toString(),
                )
                if (!shareDirectory.mkdirs()) {
                    result.error("SHARE_FILE_ERROR", "No se pudo preparar el comprobante.", null)
                    return@setMethodCallHandler
                }
                val safeName = fileName.replace(Regex("[^A-Za-z0-9._-]"), "_")
                val pdfFile = File(shareDirectory, safeName)
                pdfFile.writeBytes(bytes)

                val contentUri: Uri = FileProvider.getUriForFile(
                    this,
                    "$packageName.fileprovider",
                    pdfFile,
                )
                val intent = Intent(Intent.ACTION_SEND).apply {
                    type = "application/pdf"
                    putExtra(Intent.EXTRA_STREAM, contentUri)
                    clipData = ClipData.newUri(
                        contentResolver,
                        "Comprobante de envío",
                        contentUri,
                    )
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }

                val whatsappPackages = listOf("com.whatsapp", "com.whatsapp.w4b")
                val targetPackage = whatsappPackages.firstOrNull { packageName ->
                    intent.setPackage(packageName)
                    intent.resolveActivity(packageManager) != null
                }
                if (targetPackage == null) {
                    result.error("WHATSAPP_NOT_INSTALLED", "WhatsApp no está instalado.", null)
                    return@setMethodCallHandler
                }

                intent.setPackage(targetPackage)
                startActivity(intent)
                result.success(true)
            } catch (error: ActivityNotFoundException) {
                result.error("WHATSAPP_UNAVAILABLE", "No se pudo abrir WhatsApp.", error.message)
            } catch (error: Exception) {
                result.error("WHATSAPP_SHARE_FAILED", "No se pudo compartir el comprobante.", error.message)
            }
        }
    }
}
