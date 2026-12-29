package tech.sai9.sevalog.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.autofill.ContentType
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.contentType
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.launch
import tech.sai9.sevalog.BuildConfig
import tech.sai9.sevalog.R
import tech.sai9.sevalog.data.SevaApi

@Composable
fun SignInScreen(api: SevaApi) {
    var email by rememberSaveable { mutableStateOf("") }
    var password by remember { mutableStateOf("") }
    var showPassword by remember { mutableStateOf(false) }
    var message by rememberSaveable { mutableStateOf<String?>(null) }
    var failed by rememberSaveable { mutableStateOf(false) }
    var busy by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()
    val context = LocalContext.current

    fun run(action: suspend () -> String?) {
        if (busy) return
        busy = true
        scope.launch {
            try {
                message = action()
                failed = false
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                message = messageOf(e)
                failed = true
            } finally {
                busy = false
            }
        }
    }

    fun problem(text: String) {
        message = text
        failed = true
    }

    fun signIn() = when {
        email.isBlank() || password.isEmpty() -> problem("Please enter your email address and password.")
        else -> run {
            api.signIn(email, password)
            null
        }
    }

    Surface(Modifier.fillMaxSize(), color = MaterialTheme.colorScheme.background) {
        Column(
            Modifier.safeDrawingPadding().verticalScroll(rememberScrollState()).padding(24.dp),
            Arrangement.Center,
            Alignment.CenterHorizontally,
        ) {
            Column(Modifier.widthIn(max = 440.dp), Arrangement.spacedBy(18.dp)) {
                Brand()
                Column(Modifier.padding(top = 16.dp), Arrangement.spacedBy(4.dp)) {
                    Text("Sign In", Modifier.semantics { heading() }, style = MaterialTheme.typography.displaySmall)
                    Text("Welcome back! Use your volunteer account.", style = MaterialTheme.typography.bodyLarge, color = MaterialTheme.colorScheme.onSurfaceVariant)
                }
                SevaField(
                    "Email address", email, { email = it }, Modifier.semantics { contentType = ContentType.Username + ContentType.EmailAddress },
                    placeholder = "name@example.com", icon = R.drawable.ic_mail,
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Email, imeAction = ImeAction.Next),
                )
                SevaField(
                    "Password", password, { password = it }, Modifier.semantics { contentType = ContentType.Password },
                    placeholder = "Your password", icon = R.drawable.ic_lock,
                    visualTransformation = if (showPassword) VisualTransformation.None else PasswordVisualTransformation(),
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password, imeAction = ImeAction.Done),
                    keyboardActions = KeyboardActions(onDone = { signIn() }),
                    trailing = {
                        RoundButton(
                            if (showPassword) R.drawable.ic_eye_off else R.drawable.ic_eye,
                            if (showPassword) "Hide password" else "Show password",
                            { showPassword = !showPassword },
                        )
                    },
                )
                message?.let {
                    val tone = if (failed) Tone.Bad else Tone.Good
                    Row(
                        Modifier.semantics(mergeDescendants = true) { liveRegion = LiveRegionMode.Polite },
                        Arrangement.spacedBy(12.dp),
                        Alignment.CenterVertically,
                    ) {
                        IconTile(if (failed) R.drawable.ic_circle_alert else R.drawable.ic_circle_check, tone, 34.dp)
                        Text(it, style = MaterialTheme.typography.bodyMedium, color = if (failed) MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.tertiary)
                    }
                }
                SevaButton(if (busy) "Please wait..." else "Sign In to Dashboard", busy = busy, icon = R.drawable.ic_arrow_right, iconAtEnd = true) { signIn() }
                Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
                    LinkButton("Forgot password?", {
                        if (email.isBlank()) problem("Enter your email address first, then tap \"Forgot password?\" again.")
                        else run { api.requestPasswordReset(email) }
                    }, enabled = !busy)
                    LinkButton("New here? Create an account", { context.openPage("${BuildConfig.WEB_URL}/frontend/join-us.html") })
                    LinkButton("How we handle your data", { context.openPage("${BuildConfig.WEB_URL}/frontend/privacy.html") })
                }
            }
        }
    }
}

/** The app's icon: the white heart on blue */
@Composable
private fun Brand() = Box(
    Modifier.softShadow(RoundedCornerShape(18.dp), 16.dp).size(64.dp)
        .background(Brush.linearGradient(listOf(Color(0xFF3B82F6), Color(0xFF1D4ED8))), RoundedCornerShape(18.dp)),
    Alignment.Center,
) { SevaIcon(R.drawable.ic_heart, size = 34.dp, tint = Color.White) }

@Composable
fun LockScreen(onUnlock: () -> Unit) {
    LaunchedEffect(Unit) { onUnlock() }
    Surface(Modifier.fillMaxSize(), color = MaterialTheme.colorScheme.background) {
        Column(Modifier.safeDrawingPadding().padding(24.dp), Arrangement.spacedBy(18.dp, Alignment.CenterVertically), Alignment.CenterHorizontally) {
            Brand()
            Text("SevaLog is locked", style = MaterialTheme.typography.titleLarge)
            SmallButton("Unlock", icon = R.drawable.ic_lock_open, onClick = onUnlock)
        }
    }
}
