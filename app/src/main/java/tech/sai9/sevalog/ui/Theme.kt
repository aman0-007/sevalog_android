package tech.sai9.sevalog.ui

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

private val Light = lightColorScheme(
    primary = Color(0xFF2563EB), onPrimary = Color.White, primaryContainer = Color(0xFFDBEAFE), onPrimaryContainer = Color(0xFF1E3A8A),
    secondary = Color(0xFF475569), secondaryContainer = Color(0xFFDBEAFE), onSecondaryContainer = Color(0xFF1E3A8A),
    tertiary = Color(0xFF047857), tertiaryContainer = Color(0xFFD1FAE5), onTertiaryContainer = Color(0xFF065F46),
    background = Color(0xFFF8FAFC), onBackground = Color(0xFF0F172A), surface = Color(0xFFF8FAFC), onSurface = Color(0xFF0F172A),
    surfaceVariant = Color(0xFFE2E8F0), onSurfaceVariant = Color(0xFF475569), outline = Color(0xFF64748B), outlineVariant = Color(0xFFE2E8F0),
    surfaceContainerLowest = Color.White, surfaceContainerLow = Color.White, surfaceContainer = Color.White,
    surfaceContainerHigh = Color(0xFFF1F5F9), surfaceContainerHighest = Color(0xFFE2E8F0),
)

private val Dark = darkColorScheme(
    primary = Color(0xFF93C5FD), onPrimary = Color(0xFF172554), primaryContainer = Color(0xFF1E40AF), onPrimaryContainer = Color(0xFFDBEAFE),
    secondary = Color(0xFFCBD5E1), secondaryContainer = Color(0xFF1E3A8A), onSecondaryContainer = Color(0xFFDBEAFE),
    tertiary = Color(0xFF6EE7B7), tertiaryContainer = Color(0xFF065F46), onTertiaryContainer = Color(0xFFD1FAE5),
    background = Color(0xFF0F172A), onBackground = Color(0xFFF1F5F9), surface = Color(0xFF0F172A), onSurface = Color(0xFFF1F5F9),
    surfaceVariant = Color(0xFF334155), onSurfaceVariant = Color(0xFFCBD5E1), outline = Color(0xFF94A3B8), outlineVariant = Color(0xFF334155),
    surfaceContainerLowest = Color(0xFF0B1220), surfaceContainerLow = Color(0xFF1E293B), surfaceContainer = Color(0xFF1E293B),
    surfaceContainerHigh = Color(0xFF273449), surfaceContainerHighest = Color(0xFF334155),
)

@Composable
fun SevaTheme(dark: Boolean = isSystemInDarkTheme(), content: @Composable () -> Unit) {
    MaterialTheme(colorScheme = if (dark) Dark else Light, content = content)
}
