package tech.sai9.sevalog.ui

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.Toast
import androidx.browser.customtabs.CustomTabsIntent
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.CloudOff
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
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

/** Pull to refresh, the first loading, errors, and the notice for saved content. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun <T> LoadedList(loader: Loader<T>, modifier: Modifier = Modifier, content: LazyListScope.(T) -> Unit) {
    val value = loader.value
    PullToRefreshBox(isRefreshing = loader.loading && value != null, onRefresh = loader::refresh, modifier = modifier.fillMaxSize()) {
        when {
            value != null -> LazyColumn(
                Modifier.fillMaxSize(),
                contentPadding = PaddingValues(16.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                val notice = if (loader.saved) "No connection. This is the last saved version." else loader.error
                if (notice != null) item(key = "notice") { Notice(notice, Icons.Outlined.CloudOff) }
                content(value)
            }
            loader.error != null -> Column(
                Modifier.fillMaxSize().padding(32.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp, Alignment.CenterVertically),
                horizontalAlignment = Alignment.CenterHorizontally,
            ) {
                Text(loader.error.orEmpty(), textAlign = TextAlign.Center)
                Button(onClick = loader::refresh) { Text("Try again") }
            }
            else -> Box(Modifier.fillMaxSize(), Alignment.Center) { CircularProgressIndicator() }
        }
    }
}

@Composable
fun Notice(text: String, icon: ImageVector, action: (@Composable () -> Unit)? = null) {
    Surface(color = MaterialTheme.colorScheme.primaryContainer, shape = RoundedCornerShape(12.dp)) {
        Row(
            Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 12.dp),
            Arrangement.spacedBy(12.dp),
            Alignment.CenterVertically,
        ) {
            Icon(icon, null, Modifier.size(20.dp))
            Text(text, Modifier.weight(1f), style = MaterialTheme.typography.bodyMedium)
            action?.invoke()
        }
    }
}

@Composable
fun SevaCard(modifier: Modifier = Modifier, onClick: (() -> Unit)? = null, content: @Composable ColumnScope.() -> Unit) {
    val colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceContainer)
    val shape = RoundedCornerShape(16.dp)
    val elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
    val inner: @Composable ColumnScope.() -> Unit = {
        Column(Modifier.fillMaxWidth().padding(16.dp), Arrangement.spacedBy(8.dp), content = content)
    }
    if (onClick == null) Card(modifier, shape, colors, elevation, content = inner)
    else Card(onClick, modifier, shape = shape, colors = colors, elevation = elevation, content = inner)
}

@Composable
fun Pill(text: String, tone: Tone = Tone.Neutral) {
    val scheme = MaterialTheme.colorScheme
    val (background, foreground) = when (tone) {
        Tone.Neutral -> scheme.surfaceContainerHighest to scheme.onSurfaceVariant
        Tone.Info -> scheme.primaryContainer to scheme.onPrimaryContainer
        Tone.Good -> scheme.tertiaryContainer to scheme.onTertiaryContainer
        Tone.Warning -> Color(0xFFFEF3C7) to Color(0xFF78350F)
        Tone.Bad -> scheme.errorContainer to scheme.onErrorContainer
    }
    Surface(color = background, contentColor = foreground, shape = RoundedCornerShape(50)) {
        Text(text, Modifier.padding(horizontal = 10.dp, vertical = 4.dp), style = MaterialTheme.typography.labelMedium)
    }
}

enum class Tone { Neutral, Info, Good, Warning, Bad }

@Composable
fun IconLine(icon: ImageVector, text: String) {
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
        Icon(icon, null, Modifier.size(18.dp), tint = MaterialTheme.colorScheme.onSurfaceVariant)
        Text(text, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
}

@Composable
fun SectionTitle(text: String) {
    Text(text, Modifier.padding(top = 8.dp), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
}

fun LazyListScope.emptyMessage(text: String) = item(key = "empty") {
    Text(
        text,
        Modifier.fillMaxWidth().padding(vertical = 40.dp),
        color = MaterialTheme.colorScheme.onSurfaceVariant,
        textAlign = TextAlign.Center,
    )
}
