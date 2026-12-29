package tech.sai9.sevalog.ui

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import tech.sai9.sevalog.BuildConfig
import tech.sai9.sevalog.R
import tech.sai9.sevalog.data.Certificate
import tech.sai9.sevalog.data.parseInstant

/** As on the website and in the database: the diploma comes with 60 verified hours. */
private const val DIPLOMA_HOURS = 60.0

/** The public page shows the certificate, saves it as a picture, and proves that it is real. */
fun Certificate.pageUrl() = "${BuildConfig.WEB_URL}/frontend/verify.html?id=$id"

@Composable
fun DocumentsScreen(model: VolunteerViewModel, frame: PageFrame) {
    Page(frame, "Documents", model.certificates, "Your certificates and your diploma") { certificates ->
        val (diplomas, others) = certificates.partition { it.type == "master" }
        if (diplomas.isEmpty()) model.dashboard.value?.let { item(key = "progress") { DiplomaProgress(it.impact.hours) } }
        items(diplomas, key = { it.id }) { CertificateCard(it) }
        item(key = "certificates-title") { SectionTitle("Event and task certificates") }
        items(others, key = { it.id }) { CertificateCard(it) }
        if (others.isEmpty()) item(key = "empty") {
            EmptyState(R.drawable.ic_award, "No certificates yet", "Check out of your first event to earn a certificate.")
        }
    }
}

@Composable
private fun DiplomaProgress(hours: Double) = SevaCard {
    val part by animateFloatAsState((hours / DIPLOMA_HOURS).toFloat().coerceIn(0f, 1f), tween(900), label = "diploma")
    Row(horizontalArrangement = Arrangement.spacedBy(14.dp), verticalAlignment = Alignment.CenterVertically) {
        IconTile(R.drawable.ic_lock, Tone.Neutral, 46.dp)
        Column(Modifier.weight(1f)) {
            Text("Master Service Diploma", style = MaterialTheme.typography.titleMedium)
            Text("Unlocks at ${hoursText(DIPLOMA_HOURS)} verified hours", style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        }
    }
    Row(Modifier.fillMaxWidth().padding(top = 6.dp), Arrangement.SpaceBetween) {
        Text("Progress", style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        Text("${hoursText(hours)} / ${hoursText(DIPLOMA_HOURS)} hrs", style = MaterialTheme.typography.labelMedium)
    }
    ProgressBar(part)
}

@Composable
fun ProgressBar(part: Float) = Box(Modifier.fillMaxWidth().height(8.dp).background(MaterialTheme.colorScheme.surfaceContainerHighest, CircleShape)) {
    if (part > 0f) Box(Modifier.fillMaxWidth(part.coerceAtLeast(0.03f)).height(8.dp).background(MaterialTheme.colorScheme.primary, CircleShape))
}

@Composable
private fun CertificateCard(certificate: Certificate) = SevaCard {
    val context = LocalContext.current
    val master = certificate.type == "master"
    Row(horizontalArrangement = Arrangement.spacedBy(14.dp), verticalAlignment = Alignment.CenterVertically) {
        IconTile(if (master) R.drawable.ic_trophy else R.drawable.ic_award, if (master) Tone.Warning else Tone.Good, 46.dp)
        Column(Modifier.weight(1f), Arrangement.spacedBy(2.dp)) {
            Text(if (master) "Master Volunteer Diploma" else certificate.title ?: "Certificate of Appreciation", style = MaterialTheme.typography.titleMedium)
            Text(
                listOfNotNull(hoursLabel(certificate.hours), parseInstant(certificate.issuedAt)?.dayText()).joinToString("  ·  "),
                style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
    }
    Row(Modifier.padding(top = 6.dp), Arrangement.spacedBy(10.dp)) {
        SmallButton("View", Modifier.weight(1f), icon = R.drawable.ic_eye) { context.openPage(certificate.pageUrl()) }
        SmallButton("Share", Modifier.weight(1f), ButtonKind.Secondary, R.drawable.ic_share_2) { context.shareText(certificate.pageUrl()) }
    }
}
