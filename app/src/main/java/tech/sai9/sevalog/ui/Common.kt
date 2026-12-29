package tech.sai9.sevalog.ui

import androidx.annotation.DrawableRes
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsFocusedAsState
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.composed
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import tech.sai9.sevalog.R

val CardShape = RoundedCornerShape(20.dp)
private val ControlShape = RoundedCornerShape(16.dp)

/** Gives way a little under the finger, instead of a ripple. */
fun Modifier.tappable(enabled: Boolean = true, role: Role = Role.Button, pressedScale: Float = 0.97f, onClick: () -> Unit) = composed {
    val source = remember { MutableInteractionSource() }
    val pressed by source.collectIsPressedAsState()
    // With a keyboard or a switch device
    val focused by source.collectIsFocusedAsState()
    val scale by animateFloatAsState(if (pressed || focused) pressedScale else 1f, spring(dampingRatio = 0.55f, stiffness = 700f), label = "press")
    graphicsLayer {
        scaleX = scale
        scaleY = scale
    }.clickable(source, indication = null, enabled = enabled, role = role, onClick = onClick)
}

/** The soft, wide shadow of the website. In dark mode the border is enough. */
fun Modifier.softShadow(shape: Shape, elevation: Dp = 10.dp) = composed {
    val tint = Color(0xFF0F172A).copy(alpha = 0.35f)
    if (LocalDark.current) this else shadow(elevation, shape, ambientColor = tint, spotColor = tint)
}

@Composable
fun SevaIcon(@DrawableRes icon: Int, modifier: Modifier = Modifier, description: String? = null, size: Dp = 20.dp, tint: Color = LocalContentColor.current) =
    Icon(painterResource(icon), description, modifier.size(size), tint)

// ---- Surfaces ----

@Composable
fun SevaCard(modifier: Modifier = Modifier, onClick: (() -> Unit)? = null, padding: Dp = 16.dp, content: @Composable ColumnScope.() -> Unit) {
    val colors = MaterialTheme.colorScheme
    Column(
        modifier.fillMaxWidth().then(if (onClick != null) Modifier.tappable(onClick = onClick) else Modifier)
            .softShadow(CardShape).clip(CardShape).background(colors.surfaceContainer).border(1.dp, colors.outlineVariant, CardShape).padding(padding),
        Arrangement.spacedBy(8.dp),
        content = content,
    )
}

/** Rows in one card with thin lines between them, as in a settings page. */
@Composable
fun Group(vararg rows: (@Composable () -> Unit)?) = SevaCard(padding = 0.dp) {
    Column {
        rows.filterNotNull().forEachIndexed { i, row ->
            if (i > 0) HorizontalDivider(Modifier.padding(start = 68.dp), color = MaterialTheme.colorScheme.outlineVariant)
            row()
        }
    }
}

@Composable
fun GroupRow(
    @DrawableRes icon: Int,
    title: String,
    subtitle: String? = null,
    tone: Tone = Tone.Info,
    onClick: (() -> Unit)? = null,
    trailing: @Composable () -> Unit = {
        if (onClick != null) SevaIcon(R.drawable.ic_chevron_right, size = 18.dp, tint = MaterialTheme.colorScheme.outline)
    },
) = Row(
    Modifier.fillMaxWidth().then(if (onClick != null) Modifier.tappable(pressedScale = 0.985f, onClick = onClick) else Modifier)
        .heightIn(min = 64.dp).padding(horizontal = 16.dp, vertical = 12.dp),
    Arrangement.spacedBy(14.dp),
    Alignment.CenterVertically,
) {
    IconTile(icon, tone)
    Column(Modifier.weight(1f), Arrangement.spacedBy(1.dp)) {
        Text(title, style = MaterialTheme.typography.titleSmall)
        if (subtitle != null) Text(subtitle, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
    trailing()
}

enum class Tone { Neutral, Info, Good, Warning, Bad }

@Composable
private fun Tone.colors(): Pair<Color, Color> {
    val scheme = MaterialTheme.colorScheme
    return when (this) {
        Tone.Neutral -> scheme.surfaceContainerHigh to scheme.onSurfaceVariant
        Tone.Info -> scheme.primaryContainer to scheme.onPrimaryContainer
        Tone.Good -> scheme.tertiaryContainer to scheme.onTertiaryContainer
        Tone.Warning -> if (LocalDark.current) Color(0xFF3B2A12) to Color(0xFFFCD34D) else Color(0xFFFEF3D6) to Color(0xFF92400E)
        Tone.Bad -> scheme.errorContainer to scheme.onErrorContainer
    }
}

@Composable
fun IconTile(@DrawableRes icon: Int, tone: Tone = Tone.Info, size: Dp = 38.dp) {
    val (background, foreground) = tone.colors()
    Box(Modifier.size(size).background(background, RoundedCornerShape(size * 0.3f)), Alignment.Center) { SevaIcon(icon, size = size * 0.5f, tint = foreground) }
}

@Composable
fun Pill(text: String, tone: Tone = Tone.Neutral) {
    val (background, foreground) = tone.colors()
    Text(
        text, Modifier.background(background, CircleShape).padding(horizontal = 10.dp, vertical = 5.dp),
        color = foreground, style = MaterialTheme.typography.labelMedium, maxLines = 1,
    )
}

@Composable
fun Notice(text: String, @DrawableRes icon: Int, action: String? = null, onAction: () -> Unit = {}) {
    val colors = MaterialTheme.colorScheme
    Row(
        Modifier.fillMaxWidth().background(colors.primaryContainer, CardShape).padding(start = 14.dp, end = 8.dp, top = 8.dp, bottom = 8.dp).heightIn(min = 44.dp),
        Arrangement.spacedBy(12.dp),
        Alignment.CenterVertically,
    ) {
        SevaIcon(icon, tint = colors.onPrimaryContainer)
        Text(text, Modifier.weight(1f), style = MaterialTheme.typography.bodyMedium, color = colors.onPrimaryContainer)
        if (action != null) LinkButton(action, onAction)
    }
}

// ---- Text ----

@Composable
fun IconLine(@DrawableRes icon: Int, text: String) {
    Row(horizontalArrangement = Arrangement.spacedBy(7.dp), verticalAlignment = Alignment.CenterVertically) {
        SevaIcon(icon, size = 15.dp, tint = MaterialTheme.colorScheme.onSurfaceVariant)
        Text(text, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant, maxLines = 2, overflow = TextOverflow.Ellipsis)
    }
}

@Composable
fun SectionTitle(text: String, action: String? = null, onAction: () -> Unit = {}) {
    Row(Modifier.fillMaxWidth().padding(top = 14.dp).heightIn(min = 32.dp), Arrangement.SpaceBetween, Alignment.CenterVertically) {
        Text(text, Modifier.weight(1f), style = MaterialTheme.typography.titleLarge)
        if (action != null) LinkButton(action, onAction)
    }
}

@Composable
fun EmptyState(@DrawableRes icon: Int, title: String, text: String, action: String? = null, onAction: () -> Unit = {}) {
    Column(
        Modifier.fillMaxWidth().padding(horizontal = 24.dp, vertical = 48.dp),
        Arrangement.spacedBy(8.dp),
        Alignment.CenterHorizontally,
    ) {
        IconTile(icon, size = 64.dp)
        Text(title, Modifier.padding(top = 10.dp), style = MaterialTheme.typography.titleMedium, textAlign = TextAlign.Center)
        Text(text, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant, textAlign = TextAlign.Center)
        if (action != null) SmallButton(action, Modifier.padding(top = 10.dp), onClick = onAction)
    }
}

// ---- Controls ----

enum class ButtonKind { Primary, Secondary, Danger }

/** The large button of a page. */
@Composable
fun SevaButton(
    text: String,
    modifier: Modifier = Modifier,
    kind: ButtonKind = ButtonKind.Primary,
    enabled: Boolean = true,
    busy: Boolean = false,
    @DrawableRes icon: Int? = null,
    iconAtEnd: Boolean = false,
    onClick: () -> Unit,
) = ButtonFace(text, modifier.fillMaxWidth(), 52.dp, ControlShape, kind, enabled && !busy, busy, icon, iconAtEnd, onClick)

@Composable
fun SmallButton(text: String, modifier: Modifier = Modifier, kind: ButtonKind = ButtonKind.Primary, @DrawableRes icon: Int? = null, onClick: () -> Unit) =
    ButtonFace(text, modifier, 44.dp, RoundedCornerShape(14.dp), kind, enabled = true, busy = false, icon, iconAtEnd = false, onClick)

@Composable
private fun ButtonFace(
    text: String, modifier: Modifier, height: Dp, shape: Shape, kind: ButtonKind, enabled: Boolean, busy: Boolean, icon: Int?, iconAtEnd: Boolean, onClick: () -> Unit,
) {
    val colors = MaterialTheme.colorScheme
    val (background, foreground) = when (kind) {
        ButtonKind.Primary -> colors.primary to colors.onPrimary
        ButtonKind.Secondary -> colors.surfaceContainerHigh to colors.onSurface
        ButtonKind.Danger -> colors.errorContainer to colors.onErrorContainer
    }
    Row(
        modifier.tappable(enabled, onClick = onClick).alpha(if (enabled) 1f else 0.55f).heightIn(min = height).background(background, shape)
            .padding(horizontal = 18.dp, vertical = 8.dp),
        Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally),
        Alignment.CenterVertically,
    ) {
        if (busy) CircularProgressIndicator(Modifier.size(18.dp), foreground, 2.dp)
        else if (icon != null && !iconAtEnd) SevaIcon(icon, size = 18.dp, tint = foreground)
        Text(text, color = foreground, style = MaterialTheme.typography.labelLarge, textAlign = TextAlign.Center)
        if (icon != null && iconAtEnd && !busy) SevaIcon(icon, size = 18.dp, tint = foreground)
    }
}

@Composable
fun LinkButton(text: String, onClick: () -> Unit, modifier: Modifier = Modifier, enabled: Boolean = true) {
    Box(modifier.tappable(enabled, pressedScale = 0.94f, onClick = onClick).heightIn(min = 44.dp).padding(horizontal = 8.dp), Alignment.Center) {
        Text(text, color = MaterialTheme.colorScheme.primary, style = MaterialTheme.typography.labelLarge.copy(fontSize = 14.sp))
    }
}

@Composable
fun RoundButton(@DrawableRes icon: Int, description: String, onClick: () -> Unit, modifier: Modifier = Modifier, background: Color = Color.Transparent, tint: Color = LocalContentColor.current) {
    Box(
        modifier.tappable(pressedScale = 0.88f, onClick = onClick).size(48.dp).padding(4.dp).background(background, CircleShape),
        Alignment.Center,
    ) { SevaIcon(icon, description = description, size = 21.dp, tint = tint) }
}

/** Two or three views of the same page. The white field slides to the chosen one. */
@Composable
fun Segments(labels: List<String>, selected: Int, modifier: Modifier = Modifier, onSelect: (Int) -> Unit) {
    val colors = MaterialTheme.colorScheme
    val haptics = LocalHapticFeedback.current
    BoxWithConstraints(
        modifier.fillMaxWidth().height(44.dp).background(colors.surfaceContainerHighest.copy(alpha = 0.7f), RoundedCornerShape(14.dp)).padding(3.dp),
    ) {
        val width = maxWidth / labels.size
        val position by animateDpAsState(width * selected, spring(dampingRatio = 0.8f, stiffness = 500f), label = "segment")
        val thumb = RoundedCornerShape(11.dp)
        Box(
            Modifier.offset { IntOffset(position.roundToPx(), 0) }.width(width).fillMaxHeight().softShadow(thumb, 3.dp)
                .background(if (LocalDark.current) colors.outline.copy(alpha = 0.55f) else colors.surfaceContainer, thumb),
        )
        Row(Modifier.selectableGroup()) {
            labels.forEachIndexed { i, label ->
                val color by animateColorAsState(if (i == selected) colors.onSurface else colors.onSurfaceVariant, label = "segment text")
                Box(
                    Modifier.weight(1f).fillMaxHeight().selectable(i == selected, remember { MutableInteractionSource() }, null, role = Role.Tab) {
                        if (i != selected) {
                            haptics.performHapticFeedback(HapticFeedbackType.SegmentTick)
                            onSelect(i)
                        }
                    }.padding(horizontal = 6.dp),
                    Alignment.Center,
                ) {
                    Text(
                        label, color = color, style = MaterialTheme.typography.labelLarge, maxLines = 1,
                        autoSize = TextAutoSize.StepBased(minFontSize = 9.sp, maxFontSize = 13.sp, stepSize = 0.5.sp),
                    )
                }
            }
        }
    }
}

/** Only the picture: the whole row is the switch. */
@Composable
fun SwitchFace(on: Boolean) {
    val track by animateColorAsState(if (on) Color(0xFF10B981) else MaterialTheme.colorScheme.outline.copy(alpha = 0.45f), label = "track")
    val position by animateDpAsState(if (on) 22.dp else 2.dp, spring(dampingRatio = 0.7f, stiffness = 600f), label = "thumb")
    Box(Modifier.size(50.dp, 30.dp).background(track, CircleShape)) {
        Box(Modifier.offset { IntOffset(position.roundToPx(), 2.dp.roundToPx()) }.shadow(3.dp, CircleShape).size(26.dp).background(Color.White, CircleShape))
    }
}

@Composable
fun SevaField(
    label: String,
    value: String,
    onChange: (String) -> Unit,
    modifier: Modifier = Modifier,
    placeholder: String = "",
    @DrawableRes icon: Int? = null,
    minLines: Int = 1,
    visualTransformation: VisualTransformation = VisualTransformation.None,
    keyboardOptions: KeyboardOptions = KeyboardOptions.Default,
    keyboardActions: KeyboardActions = KeyboardActions.Default,
    trailing: (@Composable () -> Unit)? = null,
) = Column(Modifier.fillMaxWidth(), Arrangement.spacedBy(8.dp)) {
    val colors = MaterialTheme.colorScheme
    // The field itself carries the name for screen readers
    Text(label, Modifier.clearAndSetSemantics {}, style = MaterialTheme.typography.labelLarge.copy(fontSize = 13.sp))
    OutlinedTextField(
        value, onChange, modifier.fillMaxWidth().semantics { contentDescription = label },
        textStyle = MaterialTheme.typography.bodyLarge,
        placeholder = { Text(placeholder, style = MaterialTheme.typography.bodyLarge) },
        leadingIcon = icon?.let { { SevaIcon(it) } },
        trailingIcon = trailing,
        singleLine = minLines == 1, minLines = minLines,
        visualTransformation = visualTransformation, keyboardOptions = keyboardOptions, keyboardActions = keyboardActions,
        shape = ControlShape,
        colors = OutlinedTextFieldDefaults.colors(
            focusedContainerColor = colors.surfaceContainer, unfocusedContainerColor = colors.surfaceContainer,
            focusedBorderColor = colors.primary, unfocusedBorderColor = colors.outlineVariant,
            focusedLeadingIconColor = colors.primary, unfocusedLeadingIconColor = colors.onSurfaceVariant,
            focusedPlaceholderColor = colors.outline, unfocusedPlaceholderColor = colors.outline,
        ),
    )
}

@Composable
fun Confirm(title: String, text: String, action: String, onConfirm: () -> Unit, onDismiss: () -> Unit) = Dialog(onDismiss) {
    Surface(shape = RoundedCornerShape(26.dp), color = MaterialTheme.colorScheme.surfaceContainer) {
        Column(Modifier.padding(20.dp), Arrangement.spacedBy(8.dp), Alignment.CenterHorizontally) {
            Text(title, Modifier.padding(top = 6.dp), style = MaterialTheme.typography.titleLarge, textAlign = TextAlign.Center)
            Text(text, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant, textAlign = TextAlign.Center)
            Row(Modifier.padding(top = 14.dp), Arrangement.spacedBy(10.dp)) {
                SevaButton("Go Back", Modifier.weight(1f), ButtonKind.Secondary, onClick = onDismiss)
                SevaButton(action, Modifier.weight(1f), ButtonKind.Danger, onClick = onConfirm)
            }
        }
    }
}

/** The shape of the content while it loads for the first time. */
@Composable
fun Placeholder() {
    val alpha by rememberInfiniteTransition(label = "loading").animateFloat(1f, 0.45f, infiniteRepeatable(tween(850), RepeatMode.Reverse), label = "loading")
    val color = MaterialTheme.colorScheme.surfaceContainerHighest
    @Composable
    fun Bar(width: Float, height: Dp) = Box(Modifier.fillMaxWidth(width).height(height).background(color, CircleShape))
    SevaCard {
        Row(Modifier.graphicsLayer { this.alpha = alpha }, Arrangement.spacedBy(14.dp)) {
            Box(Modifier.size(54.dp, 60.dp).background(color, RoundedCornerShape(14.dp)))
            Column(Modifier.weight(1f).padding(top = 4.dp), Arrangement.spacedBy(10.dp)) {
                Bar(0.8f, 16.dp)
                Bar(0.55f, 12.dp)
                Bar(0.4f, 12.dp)
            }
        }
    }
}
