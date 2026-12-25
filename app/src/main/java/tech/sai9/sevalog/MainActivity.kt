package tech.sai9.sevalog

import android.os.Bundle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricManager.Authenticators.BIOMETRIC_WEAK
import androidx.biometric.BiometricManager.Authenticators.DEVICE_CREDENTIAL
import androidx.biometric.BiometricPrompt
import androidx.compose.runtime.getValue
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import androidx.fragment.app.FragmentActivity
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.lifecycle.viewmodel.initializer
import androidx.lifecycle.viewmodel.viewModelFactory
import tech.sai9.sevalog.ui.LockScreen
import tech.sai9.sevalog.ui.SevaTheme
import tech.sai9.sevalog.ui.SignInScreen
import tech.sai9.sevalog.ui.VolunteerApp
import tech.sai9.sevalog.ui.VolunteerViewModel

class MainActivity : FragmentActivity() {
    private val app get() = application as SevaLogApp

    override fun onCreate(savedInstanceState: Bundle?) {
        installSplashScreen()
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        val lock = AppLock(app.sessions)
        lifecycle.addObserver(lock)
        setContent {
            SevaTheme {
                val session by app.api.session.collectAsStateWithLifecycle()
                val current = session
                when {
                    current == null -> SignInScreen(app.api)
                    lock.locked -> LockScreen(onUnlock = { authenticate(lock::unlock) })
                    else -> VolunteerApp(
                        user = current.user,
                        model = viewModel(
                            key = current.token,
                            factory = viewModelFactory { initializer { VolunteerViewModel(app.api, app.updates) } },
                        ),
                        lockSetting = if (canAuthenticate()) lock else null,
                    )
                }
            }
        }
    }

    private fun canAuthenticate() = BiometricManager.from(this).canAuthenticate(UNLOCK_WITH) == BiometricManager.BIOMETRIC_SUCCESS

    private fun authenticate(onSuccess: () -> Unit) {
        // The phone's lock was removed since: there is nothing left to ask for
        if (!canAuthenticate()) return onSuccess()
        val prompt = BiometricPrompt(
            this,
            object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) = onSuccess()
            },
        )
        prompt.authenticate(
            BiometricPrompt.PromptInfo.Builder().setTitle("Unlock SevaLog").setAllowedAuthenticators(UNLOCK_WITH).build(),
        )
    }

    private companion object {
        const val UNLOCK_WITH = BIOMETRIC_WEAK or DEVICE_CREDENTIAL
    }
}
