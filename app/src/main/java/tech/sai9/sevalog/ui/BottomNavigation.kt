package tech.sai9.sevalog.ui

import androidx.annotation.DrawableRes
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import tech.sai9.sevalog.R

/** The same places, names and icons as on the website. */
enum class Tab(val label: String, @DrawableRes val icon: Int) {
    Dashboard("Dashboard", R.drawable.ic_layout_dashboard),
    Events("Events", R.drawable.ic_calendar),
    Tasks("Tasks", R.drawable.ic_square_check_big),
    Community("Community", R.drawable.ic_users),
    Documents("Documents", R.drawable.ic_file_text),
}

/** Room at the end of a page, so that its last row is not behind the bar. */
val NAV_SPACE = 96.dp

/** The floating bar of the website (.volunteer-mobile-nav). */
@Composable
fun BottomNavigation(current: Tab, onSelect: (Tab) -> Unit, modifier: Modifier = Modifier) {
    val colors = MaterialTheme.colorScheme
    val shape = RoundedCornerShape(20.dp)
    // Content fades out behind the bar
    Box(
        modifier.fillMaxWidth().background(Brush.verticalGradient(listOf(Color.Transparent, colors.background.copy(alpha = 0.92f), colors.background)))
            .navigationBarsPadding().padding(start = 12.dp, end = 12.dp, top = 20.dp, bottom = 10.dp),
        Alignment.Center,
    ) {
        Row(
            Modifier.widthIn(max = 500.dp).fillMaxWidth().height(62.dp).softShadow(shape, 20.dp)
                .background(colors.surfaceContainer, shape).border(1.dp, colors.outlineVariant, shape).padding(horizontal = 6.dp).selectableGroup(),
        ) { Tab.entries.forEach { Item(it, it == current, Modifier.weight(1f)) { onSelect(it) } } }
    }
}

@Composable
private fun Item(tab: Tab, selected: Boolean, modifier: Modifier, onClick: () -> Unit) {
    val haptics = LocalHapticFeedback.current
    // One size for all five. Like the bar itself, it does not grow with the system text; screen readers read the name.
    val labelSize = with(LocalDensity.current) { (if (LocalWindowInfo.current.containerDpSize.width < 350.dp) 9.5.dp else 10.5.dp).toSp() }
    val source = remember { MutableInteractionSource() }
    val pressed by source.collectIsPressedAsState()
    val color by animateColorAsState(if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurfaceVariant, label = "tab colour")
    val scale by animateFloatAsState(
        if (pressed) 0.86f else if (selected) 1.08f else 1f, spring(dampingRatio = 0.45f, stiffness = 600f), label = "tab size",
    )
    Column(
        modifier.fillMaxHeight().selectable(selected, source, null, role = Role.Tab) {
            if (!selected) haptics.performHapticFeedback(HapticFeedbackType.SegmentTick)
            onClick()
        },
        Arrangement.spacedBy(4.dp, Alignment.CenterVertically),
        Alignment.CenterHorizontally,
    ) {
        SevaIcon(
            tab.icon,
            modifier = Modifier.graphicsLayer {
                scaleX = scale
                scaleY = scale
            },
            size = 21.dp, tint = color,
        )
        Text(
            tab.label, color = color, fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium, maxLines = 1, softWrap = false,
            fontSize = labelSize, lineHeight = labelSize * 1.25f, letterSpacing = (-0.1).sp,
        )
    }
}
