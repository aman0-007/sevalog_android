package tech.sai9.sevalog.ui

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.Settings
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.mlkit.vision.MlKitAnalyzer
import androidx.camera.view.CameraController
import androidx.camera.view.LifecycleCameraController
import androidx.camera.view.PreviewView
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.FlashOff
import androidx.compose.material.icons.filled.FlashOn
import androidx.compose.material.icons.outlined.Close
import androidx.compose.material.icons.outlined.ErrorOutline
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.livedata.observeAsState
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.core.content.ContextCompat
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LifecycleEventEffect
import androidx.lifecycle.compose.LocalLifecycleOwner
import com.google.mlkit.vision.barcode.BarcodeScannerOptions
import com.google.mlkit.vision.barcode.BarcodeScanning
import com.google.mlkit.vision.barcode.common.Barcode
import tech.sai9.sevalog.data.QrCode

@Composable
fun ScanScreen(model: VolunteerViewModel, onClose: () -> Unit) {
    val context = LocalContext.current
    fun isAllowed() = ContextCompat.checkSelfPermission(context, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED
    var allowed by remember { mutableStateOf(isAllowed()) }
    val ask = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { allowed = it }
    LaunchedEffect(Unit) { if (!allowed) ask.launch(Manifest.permission.CAMERA) }
    // Coming back from the phone's settings
    LifecycleEventEffect(Lifecycle.Event.ON_RESUME) { allowed = isAllowed() }

    val haptics = LocalHapticFeedback.current
    val state = model.scan
    LaunchedEffect(state) {
        if (state is ScanState.Done) haptics.performHapticFeedback(HapticFeedbackType.Confirm)
        if (state is ScanState.Failed) haptics.performHapticFeedback(HapticFeedbackType.Reject)
    }

    when {
        state is ScanState.Done || state is ScanState.Failed -> ScanResult(state, onAgain = model::startScan, onClose = onClose)
        !allowed -> Message(onClose) {
            Text("The camera is needed to scan the check-in code.", textAlign = TextAlign.Center)
            Button({ ask.launch(Manifest.permission.CAMERA) }) { Text("Allow Camera") }
            OutlinedButton({
                context.openWith(Uri.fromParts("package", context.packageName, null), Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
            }) { Text("Open Phone Settings") }
        }
        else -> Scanner(sending = state == ScanState.Sending, onCode = model::onCode, onClose = onClose)
    }
}

@Composable
private fun Scanner(sending: Boolean, onCode: (String) -> Unit, onClose: () -> Unit) {
    val context = LocalContext.current
    val owner = LocalLifecycleOwner.current
    val controller = remember { LifecycleCameraController(context) }
    var broken by remember { mutableStateOf(false) }

    DisposableEffect(owner) {
        val scanner = BarcodeScanning.getClient(BarcodeScannerOptions.Builder().setBarcodeFormats(Barcode.FORMAT_QR_CODE).build())
        val executor = ContextCompat.getMainExecutor(context)
        controller.cameraSelector = CameraSelector.DEFAULT_BACK_CAMERA
        controller.setEnabledUseCases(CameraController.IMAGE_ANALYSIS)
        controller.setImageAnalysisAnalyzer(
            executor,
            MlKitAnalyzer(listOf(scanner), ImageAnalysis.COORDINATE_SYSTEM_VIEW_REFERENCED, executor) { result ->
                result.getValue(scanner)?.firstNotNullOfOrNull { it.rawValue }?.let(onCode)
            },
        )
        controller.initializationFuture.addListener({
            // Also reached after the screen was closed
            broken = runCatching { !controller.hasCamera(CameraSelector.DEFAULT_BACK_CAMERA) }.getOrDefault(true)
        }, executor)
        controller.bindToLifecycle(owner)
        onDispose {
            controller.unbind()
            controller.clearImageAnalysisAnalyzer()
            scanner.close()
        }
    }

    if (broken) return Message(onClose) { Text("The camera of this phone could not be started.", textAlign = TextAlign.Center) }

    val torch by controller.torchState.observeAsState()
    Box(Modifier.fillMaxSize().background(Color.Black)) {
        // Tap to focus and pinch to zoom come with the preview
        AndroidView({ PreviewView(it).apply { this.controller = controller } }, Modifier.fillMaxSize())
        ScannerOverlay(sending, torchOn = torch == 1, onTorch = { controller.enableTorch(torch != 1) }, onClose = onClose)
    }
}

@Composable
fun ScannerOverlay(sending: Boolean, torchOn: Boolean, onTorch: () -> Unit, onClose: () -> Unit) {
    Box(Modifier.fillMaxSize().safeDrawingPadding()) {
        Row(Modifier.fillMaxWidth().padding(8.dp), Arrangement.SpaceBetween) {
            RoundButton(onClose) { Icon(Icons.Outlined.Close, "Close scanner") }
            RoundButton(onTorch) { Icon(if (torchOn) Icons.Filled.FlashOn else Icons.Filled.FlashOff, if (torchOn) "Turn light off" else "Turn light on") }
        }
        Box(Modifier.align(Alignment.Center).size(260.dp).border(4.dp, Color.White, RoundedCornerShape(28.dp)), Alignment.Center) {
            if (sending) CircularProgressIndicator(color = Color.White)
        }
        Surface(Modifier.align(Alignment.BottomCenter).padding(32.dp), RoundedCornerShape(16.dp), Color.Black.copy(alpha = 0.7f), Color.White) {
            Text(
                if (sending) "One moment..." else "Point the camera at the QR code on the coordinator's screen",
                Modifier.padding(16.dp), textAlign = TextAlign.Center,
            )
        }
    }
}

@Composable
private fun RoundButton(onClick: () -> Unit, icon: @Composable () -> Unit) {
    Surface(shape = RoundedCornerShape(50), color = Color.Black.copy(alpha = 0.6f), contentColor = Color.White) { IconButton(onClick, content = icon) }
}

@Composable
fun ScanResult(state: ScanState, onAgain: () -> Unit, onClose: () -> Unit) = Message(onClose) {
    when (state) {
        is ScanState.Done -> {
            Icon(Icons.Filled.CheckCircle, null, Modifier.size(96.dp), tint = MaterialTheme.colorScheme.tertiary)
            Text(
                if (state.action == QrCode.Action.CheckIn) "You are checked in" else "You are checked out",
                style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.Bold,
            )
            state.eventTitle?.let { Text(it, textAlign = TextAlign.Center) }
            val hours = state.hours
            Text(
                when {
                    state.action == QrCode.Action.CheckIn -> "Please scan again when you leave, so that your hours are counted."
                    hours != null && hours > 0 -> "${hoursLabel(hours)} credited. Thank you for your seva!"
                    else -> "Thank you for your seva!"
                },
                textAlign = TextAlign.Center,
            )
            Button(onClose) { Text("Done") }
        }
        is ScanState.Failed -> {
            Icon(Icons.Outlined.ErrorOutline, null, Modifier.size(96.dp), tint = MaterialTheme.colorScheme.error)
            Text(state.message, style = MaterialTheme.typography.titleMedium, textAlign = TextAlign.Center)
            Button(onAgain) { Text("Scan Again") }
        }
        else -> Unit
    }
}

@Composable
private fun Message(onClose: () -> Unit, content: @Composable () -> Unit) {
    Surface(Modifier.fillMaxSize(), color = MaterialTheme.colorScheme.background) {
        Box(Modifier.safeDrawingPadding()) {
            IconButton(onClose, Modifier.padding(8.dp)) { Icon(Icons.Outlined.Close, "Close") }
            Column(
                Modifier.fillMaxSize().padding(32.dp),
                Arrangement.spacedBy(16.dp, Alignment.CenterVertically),
                Alignment.CenterHorizontally,
            ) { content() }
        }
    }
}
