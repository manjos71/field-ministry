package com.manjos71.fieldservice.auto

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import androidx.car.app.model.CarIcon
import androidx.core.graphics.drawable.IconCompat
import io.flutter.FlutterInjector

/**
 * Carrega os bonequinhos dos cards (assets do Flutter) como ícones do carro.
 * Mantém cache em memória: são só 4 imagens.
 */
object AvatarLoader {
    private const val SIZE_PX = 256
    private val cache = HashMap<String, Bitmap>()

    fun icon(context: Context, assetPath: String?): CarIcon? {
        if (assetPath.isNullOrBlank()) return null
        val bitmap = synchronized(cache) {
            cache[assetPath] ?: load(context, assetPath)?.also { cache[assetPath] = it }
        } ?: return null
        return CarIcon.Builder(IconCompat.createWithBitmap(bitmap)).build()
    }

    private fun load(context: Context, assetPath: String): Bitmap? = try {
        val loader = FlutterInjector.instance().flutterLoader()
        if (!loader.initialized()) {
            loader.startInitialization(context.applicationContext)
            loader.ensureInitializationComplete(context.applicationContext, null)
        }
        val key = loader.getLookupKeyForAsset(assetPath)
        context.assets.open(key).use { stream ->
            BitmapFactory.decodeStream(stream)?.let {
                Bitmap.createScaledBitmap(it, SIZE_PX, SIZE_PX, true)
            }
        }
    } catch (_: Throwable) {
        null
    }
}
