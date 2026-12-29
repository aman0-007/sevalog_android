package tech.sai9.sevalog.ui

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.asPaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBars
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.material3.pulltorefresh.PullToRefreshDefaults
import androidx.compose.material3.pulltorefresh.rememberPullToRefreshState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.flow.Flow
import tech.sai9.sevalog.R

/** What every page with the bottom navigation has in common. */
class PageFrame(val initial: String, val onScan: () -> Unit, val onAccount: () -> Unit, val toTop: Flow<Unit>)

private val HEADER_HEIGHT = 56.dp
val MAX_WIDTH = 640.dp

/**
 * A page of the bottom navigation: a large title that moves into the header while scrolling, pull to refresh,
 * the first loading, errors, and the notice for saved content.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun <T> Page(
    frame: PageFrame,
    title: String,
    loader: Loader<T>,
    subtitle: String? = null,
    controls: (@Composable () -> Unit)? = null,
    content: LazyListScope.(T) -> Unit,
) {
    val list = rememberLazyListState()
    val pull = rememberPullToRefreshState()
    val value = loader.value
    val top = WindowInsets.statusBars.asPaddingValues().calculateTopPadding() + HEADER_HEIGHT
    val bottom = WindowInsets.navigationBars.asPaddingValues().calculateBottomPadding() + NAV_SPACE
    val threshold = with(LocalDensity.current) { 44.dp.toPx() }
    val collapsed by remember { derivedStateOf { list.firstVisibleItemIndex > 0 || list.firstVisibleItemScrollOffset > threshold } }
    LaunchedEffect(frame) { frame.toTop.collect { list.animateScrollToItem(0) } }

    PullToRefreshBox(
        isRefreshing = loader.loading && value != null, onRefresh = loader::refresh, modifier = Modifier.fillMaxSize(), state = pull,
        indicator = {
            PullToRefreshDefaults.Indicator(
                pull, loader.loading && value != null, Modifier.align(Alignment.TopCenter).padding(top = top),
                containerColor = MaterialTheme.colorScheme.surfaceContainer, color = MaterialTheme.colorScheme.primary,
            )
        },
    ) {
        LazyColumn(
            Modifier.fillMaxSize().widthIn(max = MAX_WIDTH).align(Alignment.TopCenter), list,
            contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = top + 4.dp, bottom = bottom),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            item(key = "title") {
                Column(Modifier.padding(bottom = 4.dp)) {
                    Text(title, Modifier.semantics { heading() }, style = MaterialTheme.typography.displaySmall)
                    if (subtitle != null) Text(subtitle, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                }
            }
            if (controls != null) item(key = "controls") { controls() }
            when {
                value != null -> {
                    val notice = if (loader.saved) "No connection. This is the last saved version." else loader.error
                    if (notice != null) item(key = "notice") { Notice(notice, R.drawable.ic_cloud_off) }
                    content(value)
                }
                loader.error != null -> item(key = "error") {
                    EmptyState(R.drawable.ic_cloud_off, "This did not load", loader.error.orEmpty(), "Try again", loader::refresh)
                }
                else -> items(4, key = { "loading-$it" }) { Placeholder() }
            }
        }
        Header(collapsed, title, frame)
    }
}

@Composable
private fun Header(collapsed: Boolean, title: String, frame: PageFrame) {
    val colors = MaterialTheme.colorScheme
    val shown by animateFloatAsState(if (collapsed) 1f else 0f, label = "header")
    Column(Modifier.fillMaxWidth().background(colors.background).statusBarsPadding(), horizontalAlignment = Alignment.CenterHorizontally) {
        Box(Modifier.widthIn(max = MAX_WIDTH).fillMaxWidth().height(HEADER_HEIGHT).padding(start = 16.dp, end = 10.dp)) {
            Row(Modifier.align(Alignment.CenterStart).alpha(1f - shown), Arrangement.spacedBy(8.dp), Alignment.CenterVertically) {
                SevaIcon(R.drawable.ic_heart, size = 22.dp, tint = colors.primary)
                Text("SevaLog", style = MaterialTheme.typography.titleLarge)
            }
            // The large title is what screen readers read
            Text(title, Modifier.align(Alignment.Center).alpha(shown).clearAndSetSemantics {}, style = MaterialTheme.typography.titleMedium)
            Row(Modifier.align(Alignment.CenterEnd), verticalAlignment = Alignment.CenterVertically) {
                RoundButton(R.drawable.ic_scan_qr_code, "Scan a QR code", frame.onScan, tint = colors.onBackground)
                Box(Modifier.tappable(pressedScale = 0.9f, onClick = frame.onAccount).size(48.dp).semantics { contentDescription = "My account" }, Alignment.Center) {
                    Avatar(frame.initial, 34)
                }
            }
        }
        HorizontalDivider(Modifier.alpha(shown), color = colors.outlineVariant)
    }
}

/** `size` in dp */
@Composable
fun Avatar(initial: String, size: Int) {
    Box(
        Modifier.size(size.dp).background(Brush.linearGradient(listOf(Color(0xFF3B82F6), Color(0xFF1D4ED8))), CircleShape)
            .border((size / 17).dp, MaterialTheme.colorScheme.surfaceContainer, CircleShape),
        Alignment.Center,
    ) { Text(initial, Modifier.clearAndSetSemantics {}, color = Color.White, fontSize = (size * 0.4f).sp, fontWeight = FontWeight.Bold) }
}

/** A short message at the top that leaves by itself. */
@Composable
fun Toast(message: String?, modifier: Modifier = Modifier) {
    // Keeps the text while the message leaves
    val last = remember { arrayOf("") }
    if (message != null) last[0] = message
    AnimatedVisibility(message != null, modifier, fadeIn() + slideInVertically { -it }, fadeOut() + slideOutVertically { -it }) {
        val colors = MaterialTheme.colorScheme
        Row(
            Modifier.padding(16.dp).widthIn(max = 460.dp).softShadow(CardShape, 16.dp).background(colors.inverseSurface, CardShape)
                .padding(horizontal = 18.dp, vertical = 14.dp).semantics { liveRegion = LiveRegionMode.Polite },
        ) { Text(last[0], color = colors.inverseOnSurface, style = MaterialTheme.typography.bodyMedium) }
    }
}
