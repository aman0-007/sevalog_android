package tech.sai9.sevalog.ui

import android.Manifest
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.Settings
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.annotation.DrawableRes
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.mlkit.vision.MlKitAnalyzer
import androidx.camera.view.CameraController
import androidx.camera.view.LifecycleCameraController
import androidx.camera.view.PreviewView
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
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
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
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
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.RoundRect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.ClipOp
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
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
import tech.sai9.sevalog.R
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
            IconTile(R.drawable.ic_camera, size = 88.dp)
            Text("Allow the camera", style = MaterialTheme.typography.headlineSmall)
            Text("The camera is needed to scan the check-in code. No picture is stored.", textAlign = TextAlign.Center, color = MaterialTheme.colorScheme.onSurfaceVariant)
            SevaButton("Allow Camera", icon = R.drawable.ic_camera) { ask.launch(Manifest.permission.CAMERA) }
            SevaButton("Open Phone Settings", kind = ButtonKind.Secondary) {
                context.openWith(Uri.fromParts("package", context.packageName, null), Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
            }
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

private val FRAME = 264.dp

@Composable
fun ScannerOverlay(sending: Boolean, torchOn: Boolean, onTorch: () -> Unit, onClose: () -> Unit) {
    val pulse by rememberInfiniteTransition(label = "frame").animateFloat(1f, 1.035f, infiniteRepeatable(tween(1_100), RepeatMode.Reverse), label = "frame")
    Box(
        Modifier.fillMaxSize().drawBehind {
            // Everything around the frame is darker
            val side = FRAME.toPx()
            val area = RoundRect(Rect(Offset((size.width - side) / 2, (size.height - side) / 2), Size(side, side)), CornerRadius(34.dp.toPx()))
            clipPath(Path().apply { addRoundRect(area) }, ClipOp.Difference) { drawRect(Color.Black.copy(alpha = 0.55f)) }
        },
    ) {
        Canvas(
            Modifier.align(Alignment.Center).size(FRAME).graphicsLayer {
                scaleX = pulse
                scaleY = pulse
            },
        ) { corners() }
        if (sending) CircularProgressIndicator(Modifier.align(Alignment.Center), Color.White)
        Box(Modifier.fillMaxSize().safeDrawingPadding()) {
            val glass = Color.Black.copy(alpha = 0.55f)
            Row(Modifier.fillMaxWidth().padding(12.dp), Arrangement.SpaceBetween, Alignment.CenterVertically) {
                RoundButton(R.drawable.ic_x, "Close scanner", onClose, background = glass, tint = Color.White)
                Text("Scan QR code", color = Color.White, style = MaterialTheme.typography.titleMedium)
                RoundButton(
                    if (torchOn) R.drawable.ic_zap else R.drawable.ic_zap_off, if (torchOn) "Turn light off" else "Turn light on", onTorch,
                    background = if (torchOn) Color.White else glass, tint = if (torchOn) Color.Black else Color.White,
                )
            }
            Text(
                if (sending) "One moment..." else "Point the camera at the QR code on the coordinator's screen",
                Modifier.align(Alignment.BottomCenter).padding(32.dp).background(glass, RoundedCornerShape(18.dp)).padding(horizontal = 20.dp, vertical = 14.dp),
                color = Color.White, style = MaterialTheme.typography.bodyMedium, textAlign = TextAlign.Center,
            )
        }
    }
}

/** Four white corners */
private fun DrawScope.corners() {
    val length = 30.dp.toPx()
    val radius = 34.dp.toPx()
    val path = Path().apply {
        moveTo(0f, radius + length)
        lineTo(0f, radius)
        quadraticTo(0f, 0f, radius, 0f)
        lineTo(radius + length, 0f)
    }
    repeat(4) { rotate(90f * it) { drawPath(path, Color.White, style = Stroke(5.dp.toPx(), cap = StrokeCap.Round)) } }
}

@Composable
fun ScanResult(state: ScanState, onAgain: () -> Unit, onClose: () -> Unit) = Message(onClose) {
    when (state) {
        is ScanState.Done -> {
            ResultMark(R.drawable.ic_circle_check, Tone.Good)
            Text(
                if (state.action == QrCode.Action.CheckIn) "You are checked in" else "You are checked out",
                style = MaterialTheme.typography.headlineMedium, textAlign = TextAlign.Center,
            )
            state.eventTitle?.let { Text(it, style = MaterialTheme.typography.titleMedium, color = MaterialTheme.colorScheme.primary, textAlign = TextAlign.Center) }
            val hours = state.hours
            Text(
                when {
                    state.action == QrCode.Action.CheckIn -> "Please scan again when you leave, so that your hours are counted."
                    hours != null && hours > 0 -> "${hoursLabel(hours)} credited. Thank you for your seva!"
                    else -> "Thank you for your seva!"
                },
                style = MaterialTheme.typography.bodyLarge, color = MaterialTheme.colorScheme.onSurfaceVariant, textAlign = TextAlign.Center,
            )
            SevaButton("Done", Modifier.padding(top = 12.dp), onClick = onClose)
        }
        is ScanState.Failed -> {
            ResultMark(R.drawable.ic_circle_alert, Tone.Bad)
            Text("That did not work", style = MaterialTheme.typography.headlineMedium, textAlign = TextAlign.Center)
            Text(state.message, style = MaterialTheme.typography.bodyLarge, color = MaterialTheme.colorScheme.onSurfaceVariant, textAlign = TextAlign.Center)
            SevaButton("Scan Again", Modifier.padding(top = 12.dp), onClick = onAgain)
        }
        else -> Unit
    }
}

/** Springs into place */
@Composable
private fun ResultMark(@DrawableRes icon: Int, tone: Tone) {
    val scale = remember { Animatable(0.4f) }
    LaunchedEffect(Unit) { scale.animateTo(1f, spring(dampingRatio = 0.45f, stiffness = 300f)) }
    Box(
        Modifier.graphicsLayer {
            scaleX = scale.value
            scaleY = scale.value
        },
    ) { IconTile(icon, tone, 104.dp) }
}

@Composable
private fun Message(onClose: () -> Unit, content: @Composable () -> Unit) {
    Surface(Modifier.fillMaxSize(), color = MaterialTheme.colorScheme.background) {
        Box(Modifier.safeDrawingPadding()) {
            Column(
                Modifier.align(Alignment.Center).widthIn(max = 440.dp).verticalScroll(rememberScrollState()).padding(32.dp),
                Arrangement.spacedBy(14.dp),
                Alignment.CenterHorizontally,
            ) { content() }
            RoundButton(R.drawable.ic_x, "Close", onClose, Modifier.padding(8.dp), MaterialTheme.colorScheme.surfaceContainerHigh)
        }
    }
}
