package tech.sai9.sevalog.ui

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.sp
import tech.sai9.sevalog.R

// The colours, the font and the icons (Lucide) are those of the website: frontend/volunteer/volunteer-layout.css

private val Light = lightColorScheme(
    primary = Color(0xFF2563EB), onPrimary = Color.White, primaryContainer = Color(0xFFE4EDFE), onPrimaryContainer = Color(0xFF1D4ED8),
    secondary = Color(0xFF475569), secondaryContainer = Color(0xFFE4EDFE), onSecondaryContainer = Color(0xFF1D4ED8),
    tertiary = Color(0xFF047857), tertiaryContainer = Color(0xFFDDF6EC), onTertiaryContainer = Color(0xFF047857),
    error = Color(0xFFDC2626), errorContainer = Color(0xFFFDE8E8), onErrorContainer = Color(0xFFB91C1C),
    background = Color(0xFFF8FAFC), onBackground = Color(0xFF0F172A), surface = Color(0xFFF8FAFC), onSurface = Color(0xFF0F172A),
    surfaceVariant = Color(0xFFEEF2F7), onSurfaceVariant = Color(0xFF5B6B82), outline = Color(0xFF94A3B8), outlineVariant = Color(0xFFE2E8F0),
    surfaceContainerLowest = Color.White, surfaceContainerLow = Color.White, surfaceContainer = Color.White,
    surfaceContainerHigh = Color(0xFFF1F5F9), surfaceContainerHighest = Color(0xFFE8EDF4),
)

private val Dark = darkColorScheme(
    primary = Color(0xFF60A5FA), onPrimary = Color(0xFF0B1B3B), primaryContainer = Color(0xFF1B2E55), onPrimaryContainer = Color(0xFF93C5FD),
    secondary = Color(0xFFCBD5E1), secondaryContainer = Color(0xFF1B2E55), onSecondaryContainer = Color(0xFF93C5FD),
    tertiary = Color(0xFF34D399), tertiaryContainer = Color(0xFF0F3630), onTertiaryContainer = Color(0xFF6EE7B7),
    error = Color(0xFFF87171), errorContainer = Color(0xFF43202A), onErrorContainer = Color(0xFFFCA5A5),
    background = Color(0xFF0B0F19), onBackground = Color(0xFFF8FAFC), surface = Color(0xFF0B0F19), onSurface = Color(0xFFF8FAFC),
    surfaceVariant = Color(0xFF1E293B), onSurfaceVariant = Color(0xFF9FB0C6), outline = Color(0xFF64748B), outlineVariant = Color(0xFF1F2937),
    surfaceContainerLowest = Color(0xFF0B0F19), surfaceContainerLow = Color(0xFF111827), surfaceContainer = Color(0xFF111827),
    surfaceContainerHigh = Color(0xFF1E293B), surfaceContainerHighest = Color(0xFF293548),
)

val LocalDark = staticCompositionLocalOf { false }

private val Jakarta = FontFamily(
    Font(R.font.jakarta_regular, FontWeight.Normal),
    Font(R.font.jakarta_medium, FontWeight.Medium),
    Font(R.font.jakarta_semibold, FontWeight.SemiBold),
    Font(R.font.jakarta_bold, FontWeight.Bold),
    Font(R.font.jakarta_extrabold, FontWeight.ExtraBold),
)

private fun style(size: Int, line: Int, weight: FontWeight, spacing: Double = 0.0) =
    TextStyle(fontFamily = Jakarta, fontSize = size.sp, lineHeight = line.sp, fontWeight = weight, letterSpacing = spacing.sp)

private val Type = Typography(
    displaySmall = style(32, 40, FontWeight.ExtraBold, -0.9), // the large title of a page
    headlineMedium = style(28, 36, FontWeight.ExtraBold, -0.7),
    headlineSmall = style(24, 31, FontWeight.Bold, -0.5),
    titleLarge = style(20, 27, FontWeight.Bold, -0.4),
    titleMedium = style(16, 22, FontWeight.Bold, -0.2),
    titleSmall = style(15, 20, FontWeight.SemiBold, -0.1),
    bodyLarge = style(15, 23, FontWeight.Normal),
    bodyMedium = style(14, 20, FontWeight.Medium),
    bodySmall = style(12, 17, FontWeight.Medium),
    labelLarge = style(15, 20, FontWeight.Bold),
    labelMedium = style(12, 16, FontWeight.Bold),
    labelSmall = style(11, 15, FontWeight.Bold, 0.6),
)

@Composable
fun SevaTheme(dark: Boolean = isSystemInDarkTheme(), content: @Composable () -> Unit) {
    CompositionLocalProvider(LocalDark provides dark) {
        MaterialTheme(colorScheme = if (dark) Dark else Light, typography = Type, content = content)
    }
}
