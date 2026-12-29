package tech.sai9.sevalog.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import tech.sai9.sevalog.R

/** Details from below: they scroll, and the buttons stay in reach. Messages show here because the sheet covers the page. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Sheet(message: String?, onClose: () -> Unit, actions: @Composable ColumnScope.() -> Unit, content: @Composable ColumnScope.() -> Unit) {
    val colors = MaterialTheme.colorScheme
    ModalBottomSheet(
        onClose, sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true), sheetMaxWidth = MAX_WIDTH,
        shape = RoundedCornerShape(topStart = 28.dp, topEnd = 28.dp), containerColor = colors.background,
        dragHandle = { Box(Modifier.padding(top = 10.dp, bottom = 14.dp).size(38.dp, 5.dp).background(colors.outline.copy(alpha = 0.5f), CircleShape)) },
        contentWindowInsets = { WindowInsets(0) },
    ) {
        Box {
            Column(Modifier.navigationBarsPadding().imePadding()) {
                Column(
                    Modifier.weight(1f, fill = false).verticalScroll(rememberScrollState()).padding(start = 20.dp, end = 20.dp, bottom = 16.dp),
                    Arrangement.spacedBy(14.dp),
                    content = content,
                )
                Column(Modifier.padding(start = 20.dp, end = 20.dp, bottom = 16.dp), Arrangement.spacedBy(10.dp), content = actions)
            }
            Toast(message, Modifier.align(Alignment.TopCenter))
        }
    }
}

@Composable
fun TextBlock(title: String, text: String) = Column(Modifier.fillMaxWidth().padding(top = 4.dp), Arrangement.spacedBy(6.dp)) {
    Text(title, style = MaterialTheme.typography.titleMedium)
    Text(text, style = MaterialTheme.typography.bodyLarge, color = MaterialTheme.colorScheme.onSurfaceVariant)
}

@Composable
fun BadgeCard(name: String) = Row(
    Modifier.background(MaterialTheme.colorScheme.surfaceContainer, CircleShape).border(1.dp, MaterialTheme.colorScheme.outlineVariant, CircleShape)
        .padding(start = 6.dp, end = 16.dp, top = 6.dp, bottom = 6.dp),
    Arrangement.spacedBy(10.dp),
    Alignment.CenterVertically,
) {
    IconTile(R.drawable.ic_award, Tone.Warning, 32.dp)
    Text(name, style = MaterialTheme.typography.titleSmall)
}
