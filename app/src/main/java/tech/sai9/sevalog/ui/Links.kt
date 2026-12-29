package tech.sai9.sevalog.ui

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.Toast
import androidx.browser.customtabs.CustomTabsIntent
import androidx.core.net.toUri

/** A page of the website, shown over the app. */
fun Context.openPage(url: String) = start {
    CustomTabsIntent.Builder().build().launchUrl(this, url.toUri())
}

/** Something for another app: a phone number, a map, a file to download. */
fun Context.openWith(uri: Uri, action: String = Intent.ACTION_VIEW) = start { startActivity(Intent(action, uri)) }

fun Context.shareText(text: String) = start {
    startActivity(Intent.createChooser(Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text), null))
}

private fun Context.start(action: () -> Unit) = try {
    action()
} catch (_: ActivityNotFoundException) {
    Toast.makeText(this, "No app on this phone can open this.", Toast.LENGTH_LONG).show()
}
