package tech.sai9.sevalog.ui

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Shield
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import tech.sai9.sevalog.data.Impact

// The colours of .impact-hero-panel on the website. The card looks the same in dark mode there too.
private val PanelStart = Color(0xFF1E1B4B)
private val PanelEnd = Color(0xFF312E81)
private val IndigoGlow = Color(0x666366F1)
private val PinkGlow = Color(0x4DEC4899)
private val RingFill = Color(0xFF10B981)
private val PanelShape = RoundedCornerShape(20.dp)

/** Hours, activities, and the ring that fills up to the next rank, as on the website's dashboard. */
@Composable
fun ImpactCard(impact: Impact) = BoxWithConstraints(
    Modifier.fillMaxWidth()
        .shadow(12.dp, PanelShape, ambientColor = PanelEnd, spotColor = PanelEnd)
        .clip(PanelShape)
        .background(Brush.linearGradient(listOf(PanelStart, PanelEnd)))
        .drawBehind {
            glow(IndigoGlow, Offset(size.width - 60.dp.toPx(), 30.dp.toPx()), 170.dp.toPx())
            glow(PinkGlow, Offset(size.width * 0.3f, size.height + 20.dp.toPx()), 130.dp.toPx())
        }
        .padding(horizontal = 18.dp, vertical = 22.dp),
) {
    // On small phones and with large system text the ring moves below the numbers
    if (maxWidth / LocalDensity.current.fontScale < 280.dp) {
        Column(Modifier.fillMaxWidth(), Arrangement.spacedBy(20.dp)) {
            Numbers(impact)
            NextRankRing(impact, Modifier.align(Alignment.CenterHorizontally))
        }
    } else {
        Row(Modifier.fillMaxWidth(), Arrangement.spacedBy(12.dp), Alignment.CenterVertically) {
            Numbers(impact, Modifier.weight(1f))
            NextRankRing(impact)
        }
    }
}

@Composable
private fun Numbers(impact: Impact, modifier: Modifier = Modifier) = Column(modifier, Arrangement.spacedBy(12.dp)) {
    impact.rank?.let { RankPill(it) }
    Text("Your Global Impact", color = Color.White.copy(alpha = 0.8f), fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
    Row(horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
        Figure(hoursText(impact.hours), "Total Hours")
        Box(Modifier.width(2.dp).height(36.dp).background(Color.White.copy(alpha = 0.2f)))
        Figure(impact.activities.toString(), "Activities")
    }
}

private fun DrawScope.glow(color: Color, center: Offset, radius: Float) =
    drawCircle(Brush.radialGradient(listOf(color, Color.Transparent), center, radius), radius, center)

@Composable
private fun RankPill(rank: String) {
    val shape = RoundedCornerShape(50)
    Row(
        Modifier.background(Color.White.copy(alpha = 0.15f), shape).border(1.dp, Color.White.copy(alpha = 0.2f), shape)
            .padding(horizontal = 12.dp, vertical = 6.dp),
        Arrangement.spacedBy(6.dp),
        Alignment.CenterVertically,
    ) {
        Icon(Icons.Outlined.Shield, null, Modifier.size(14.dp), tint = Color.White)
        Text(rank.uppercase(), color = Color.White, fontSize = 11.sp, fontWeight = FontWeight.Bold, letterSpacing = 0.5.sp)
    }
}

/** Long numbers, small phones and large system text make the text smaller instead of cutting it off. */
@Composable
private fun RowScope.Figure(value: String, label: String) = Column(Modifier.weight(1f, fill = false)) {
    Text(
        value, color = Color.White, fontWeight = FontWeight.ExtraBold, maxLines = 1,
        autoSize = TextAutoSize.StepBased(minFontSize = 12.sp, maxFontSize = 30.sp, stepSize = 1.sp),
    )
    Text(
        label.uppercase(), color = Color.White.copy(alpha = 0.7f), fontWeight = FontWeight.SemiBold, letterSpacing = 0.5.sp, maxLines = 1,
        autoSize = TextAutoSize.StepBased(minFontSize = 6.sp, maxFontSize = 10.sp, stepSize = 0.5.sp),
    )
}

@Composable
private fun NextRankRing(impact: Impact, modifier: Modifier = Modifier) {
    val next = impact.nextRankHours
    val target = if (next == null || next <= 0) 1f else (impact.hours / next).toFloat().coerceIn(0f, 1f)
    // Fills up when the page opens
    var shown by rememberSaveable { mutableStateOf(false) }
    LaunchedEffect(Unit) { shown = true }
    val fill by animateFloatAsState(if (shown) target else 0f, tween(1_500), label = "ring")

    Box(modifier.size(104.dp), Alignment.Center) {
        Canvas(Modifier.fillMaxSize()) {
            val width = 7.dp.toPx()
            val topLeft = Offset(width / 2, width / 2)
            val area = Size(size.width - width, size.height - width)
            drawArc(Color.White.copy(alpha = 0.1f), 0f, 360f, false, topLeft, area, style = Stroke(width))
            if (fill > 0f) drawArc(RingFill, -90f, 360f * fill, false, topLeft, area, style = Stroke(width, cap = StrokeCap.Round))
        }
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Text(
                if (next == null) "MAX" else hoursText((next - impact.hours).coerceAtLeast(0.0)),
                color = Color.White, fontSize = 20.sp, lineHeight = 24.sp, fontWeight = FontWeight.Bold,
            )
            Text(
                if (next == null) "Top Rank" else "Hrs to\nNext Rank",
                color = Color.White.copy(alpha = 0.8f), fontSize = 10.sp, lineHeight = 13.sp, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.Center,
            )
        }
    }
}
