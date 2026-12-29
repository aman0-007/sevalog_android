package tech.sai9.sevalog.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import androidx.core.net.toUri
import tech.sai9.sevalog.AppLock
import tech.sai9.sevalog.BuildConfig
import tech.sai9.sevalog.R
import tech.sai9.sevalog.data.User

@Composable
fun ProfileScreen(user: User, model: VolunteerViewModel, lock: AppLock?, onClose: () -> Unit) {
    val context = LocalContext.current
    val muted = MaterialTheme.colorScheme.onSurfaceVariant
    var askSignOut by remember { mutableStateOf(false) }
    Surface(Modifier.fillMaxSize(), color = MaterialTheme.colorScheme.background) {
        Column(Modifier.statusBarsPadding(), horizontalAlignment = Alignment.CenterHorizontally) {
            Box(Modifier.fillMaxWidth().heightIn(min = 56.dp).padding(horizontal = 6.dp), Alignment.Center) {
                RoundButton(R.drawable.ic_chevron_left, "Back", onClose, Modifier.align(Alignment.CenterStart))
                Text("My account", Modifier.semantics { heading() }, style = MaterialTheme.typography.titleMedium)
            }
            Column(
                Modifier.verticalScroll(rememberScrollState()).widthIn(max = MAX_WIDTH).navigationBarsPadding().padding(16.dp),
                Arrangement.spacedBy(16.dp),
                Alignment.CenterHorizontally,
            ) {
                Avatar(user.firstName.take(1).uppercase(), 88)
                Column(Modifier.padding(bottom = 8.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                    Text("${user.firstName} ${user.lastName}", style = MaterialTheme.typography.headlineSmall)
                    Text(user.email, style = MaterialTheme.typography.bodyMedium, color = muted)
                }
                model.update?.let { release ->
                    Notice("Version ${release.versionName} is available.", R.drawable.ic_download, "Download") { context.openWith(model.updateUrl.toUri()) }
                }
                if (lock != null) Group({
                    Box(Modifier.toggleable(lock.enabled, role = Role.Switch, onValueChange = lock::enable)) {
                        GroupRow(R.drawable.ic_lock, "Lock the app", "Ask for your fingerprint, face or PIN", trailing = { SwitchFace(lock.enabled) })
                    }
                })
                Group(
                    {
                        GroupRow(R.drawable.ic_user_round_pen, "Profile and password", "Change them on the website", onClick = {
                            context.openPage("${BuildConfig.WEB_URL}/frontend/volunteer/dashboard.html")
                        })
                    },
                    {
                        GroupRow(R.drawable.ic_shield_check, "How we handle your data", tone = Tone.Good, onClick = {
                            context.openPage("${BuildConfig.WEB_URL}/frontend/privacy.html")
                        })
                    },
                )
                SevaButton("Sign Out", kind = ButtonKind.Danger, icon = R.drawable.ic_log_out) { askSignOut = true }
                Text("SevaLog ${BuildConfig.VERSION_NAME}", style = MaterialTheme.typography.bodySmall, color = muted)
            }
        }
    }
    if (askSignOut) Confirm(
        "Sign out?", "You need your email address and password to come back.", "Sign Out",
        onConfirm = {
            askSignOut = false
            model.signOut()
        },
        onDismiss = { askSignOut = false },
    )
}
