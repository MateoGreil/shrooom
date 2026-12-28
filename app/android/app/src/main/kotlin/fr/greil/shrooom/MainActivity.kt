package fr.greil.shrooom

import android.content.Intent
import android.os.Bundle
import android.provider.MediaStore
import androidx.activity.result.contract.ActivityResultContracts
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun startActivityForResult(intent: Intent, requestCode: Int) {
        super.startActivityForResult(intent.withLocationMetadataAccess(), requestCode)
    }

    override fun startActivityForResult(intent: Intent, requestCode: Int, options: Bundle?) {
        super.startActivityForResult(intent.withLocationMetadataAccess(), requestCode, options)
    }

    private fun Intent.withLocationMetadataAccess(): Intent {
        when (action) {
            MediaStore.ACTION_PICK_IMAGES,
            "com.google.android.gms.provider.action.PICK_IMAGES" -> {
                putExtra(locationMetadataExtra, true)
            }
            ActivityResultContracts.PickVisualMedia.ACTION_SYSTEM_FALLBACK_PICK_IMAGES -> {
                putExtra(fallbackLocationMetadataExtra, true)
            }
        }
        return this
    }

    companion object {
        private const val locationMetadataExtra =
            "android.provider.extra.REQUEST_LOCATION_METADATA_ACCESS"
        private const val fallbackLocationMetadataExtra =
            "androidx.activity.result.contract.extra.PICK_IMAGES_REQUEST_LOCATION_METADATA_ACCESS"
    }
}
