package tech.sai9.sevalog.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.CalendarMonth
import androidx.compose.material.icons.outlined.Schedule
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import tech.sai9.sevalog.BuildConfig
import tech.sai9.sevalog.data.Certificate
import tech.sai9.sevalog.data.parseInstant

/** The public page shows the certificate, saves it as a picture, and proves that it is real. */
fun Certificate.pageUrl() = "${BuildConfig.WEB_URL}/frontend/verify.html?id=$id"

@Composable
fun CertificatesScreen(model: VolunteerViewModel, modifier: Modifier = Modifier) {
    val context = LocalContext.current
    LoadedList(model.certificates, modifier) { certificates ->
        if (certificates.isEmpty()) emptyMessage("Check out of your first event to earn a certificate.")
        items(certificates, key = { it.id }) { certificate ->
            SevaCard {
                val title = if (certificate.type == "master") "Master Volunteer Diploma" else certificate.title ?: "Certificate of Appreciation"
                Text(title, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
                IconLine(Icons.Outlined.Schedule, hoursLabel(certificate.hours))
                parseInstant(certificate.issuedAt)?.let { IconLine(Icons.Outlined.CalendarMonth, it.dayText()) }
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Button({ context.openPage(certificate.pageUrl()) }) { Text("View") }
                    OutlinedButton({ context.shareText(certificate.pageUrl()) }) { Text("Share") }
                }
            }
        }
    }
}
