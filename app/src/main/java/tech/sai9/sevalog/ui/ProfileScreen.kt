package tech.sai9.sevalog.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.outlined.ArrowBack
import androidx.compose.material.icons.outlined.SystemUpdate
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.core.net.toUri
import tech.sai9.sevalog.AppLock
import tech.sai9.sevalog.BuildConfig
import tech.sai9.sevalog.data.User

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ProfileScreen(user: User, model: VolunteerViewModel, lock: AppLock?, onClose: () -> Unit) {
    val context = LocalContext.current
    Scaffold(topBar = {
        TopAppBar(
            title = { Text("My account", fontWeight = FontWeight.Bold) },
            navigationIcon = { IconButton(onClose) { Icon(Icons.AutoMirrored.Outlined.ArrowBack, "Back") } },
        )
    }) { padding ->
        Column(Modifier.padding(padding).verticalScroll(rememberScrollState()).padding(16.dp), Arrangement.spacedBy(12.dp)) {
            SevaCard {
                Text("${user.firstName} ${user.lastName}", style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold)
                Text(user.email, color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
            if (lock != null) SevaCard {
                Row(
                    Modifier.fillMaxWidth().toggleable(lock.enabled, role = Role.Switch, onValueChange = lock::enable),
                    Arrangement.spacedBy(16.dp),
                    Alignment.CenterVertically,
                ) {
                    Column(Modifier.weight(1f)) {
                        Text("Lock the app", fontWeight = FontWeight.Bold)
                        Text("Ask for your fingerprint, face or PIN", style = MaterialTheme.typography.bodyMedium)
                    }
                    Switch(lock.enabled, null)
                }
            }
            model.update?.let { release ->
                Notice("Version ${release.versionName} is available.", Icons.Outlined.SystemUpdate) {
                    TextButton({ context.openWith(model.updateUrl.toUri()) }) { Text("Download") }
                }
            }
            SevaCard {
                Text("Profile and password", fontWeight = FontWeight.Bold)
                Text("Change them on the website, under your account settings.", style = MaterialTheme.typography.bodyMedium)
                TextButton({ context.openPage("${BuildConfig.WEB_URL}/frontend/volunteer/dashboard.html") }) { Text("Open Website") }
                TextButton({ context.openPage("${BuildConfig.WEB_URL}/frontend/privacy.html") }) { Text("How we handle your data") }
            }
            OutlinedButton({ model.signOut() }, Modifier.fillMaxWidth()) { Text("Sign Out", color = MaterialTheme.colorScheme.error) }
            Text("Version ${BuildConfig.VERSION_NAME}", style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        }
    }
}
