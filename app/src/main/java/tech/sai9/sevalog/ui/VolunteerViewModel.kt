package tech.sai9.sevalog.ui

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.flow.receiveAsFlow
import kotlinx.coroutines.launch
import kotlinx.serialization.SerializationException
import tech.sai9.sevalog.data.Attendance
import tech.sai9.sevalog.data.Board
import tech.sai9.sevalog.data.Fetched
import tech.sai9.sevalog.data.QrCode
import tech.sai9.sevalog.data.SevaApi
import tech.sai9.sevalog.data.Updates

fun messageOf(error: Exception): String = when (error) {
    is SerializationException, is IllegalArgumentException -> "SevaLog sent an answer that this version of the app does not understand. Please update the app."
    else -> error.message ?: "Something went wrong. Please try again."
}

/** One list or page of data: keeps the old content while it loads again. */
class Loader<out T>(private val scope: CoroutineScope, private val fetch: suspend () -> Fetched<T>) {
    private val latest = mutableStateOf<T?>(null)
    val value: T? get() = latest.value
    var error by mutableStateOf<String?>(null)
        private set
    var loading by mutableStateOf(false)
        private set
    /** No connection: this is the last known content. */
    var saved by mutableStateOf(false)
        private set
    private var job: Job? = null

    /** For pages that few people open: loads when it is shown for the first time. */
    fun loadOnce() {
        if (value == null && !loading) refresh()
    }

    fun refresh() {
        job?.cancel()
        job = scope.launch {
            loading = true
            try {
                val answer = fetch()
                latest.value = answer.value
                saved = answer.saved
                error = null
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                error = messageOf(e)
            }
            loading = false
        }
    }
}

sealed interface ScanState {
    data object Looking : ScanState
    data object Sending : ScanState
    data class Done(val action: QrCode.Action, val eventTitle: String?, val hours: Double?) : ScanState
    data class Failed(val message: String) : ScanState
}

/** Everything a signed-in volunteer sees. The screens share it, so one change shows everywhere. */
class VolunteerViewModel(private val api: SevaApi, private val updates: Updates) : ViewModel() {
    val dashboard = Loader(viewModelScope, api::dashboard)
    val events = Loader(viewModelScope, api::events)
    val tasks = Loader(viewModelScope, api::tasks)
    val certificates = Loader(viewModelScope, api::certificates)
    val feed = Loader(viewModelScope, api::feed)
    val boards = Board.entries.associateWith { board -> Loader(viewModelScope) { api.leaderboard(board) } }

    var update by mutableStateOf<Updates.Release?>(null)
        private set
    val updateUrl = updates.downloadUrl

    var busy by mutableStateOf(false)
        private set
    var scan by mutableStateOf<ScanState>(ScanState.Looking)
        private set

    private val messageChannel = Channel<String>(Channel.BUFFERED)
    val messages = messageChannel.receiveAsFlow()

    init {
        refreshAll()
        viewModelScope.launch { update = updates.newer() }
    }

    fun refreshAll() {
        listOf(dashboard, events, tasks, certificates, feed).forEach { it.refresh() }
        boards.values.filter { it.value != null }.forEach { it.refresh() }
        viewModelScope.launch { quietly { api.refreshUser() } }
    }

    fun register(eventId: String) = act { api.register(eventId).also { events.refresh() } }
    fun withdraw(eventId: String) = act { api.withdraw(eventId).also { events.refresh() } }
    fun resendVerification() = act { api.resendVerification() }
    fun updateTask(taskId: String, status: String, remarks: String) = act { api.updateTask(taskId, status, remarks).also { tasks.refresh() } }
    fun signOut() = viewModelScope.launch { api.signOut() }

    fun startScan() {
        scan = ScanState.Looking
    }

    /** Called for every code the camera sees, many times a second. */
    fun onCode(text: String) {
        if (scan != ScanState.Looking) return
        val code = QrCode.parse(text)
        if (code == null) {
            scan = ScanState.Failed("This is not a SevaLog code. Please scan the QR code on the coordinator's screen.")
            return
        }
        scan = ScanState.Sending
        viewModelScope.launch {
            scan = try {
                done(code.action, api.scan(code))
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                ScanState.Failed(messageOf(e))
            }
        }
    }

    private fun done(action: QrCode.Action, attendance: Attendance): ScanState.Done {
        // Hours, badges and certificates may have changed as well
        refreshAll()
        val title = events.value?.find { it.id == attendance.eventId }?.title
        return ScanState.Done(action, title, attendance.hours.takeIf { action == QrCode.Action.CheckOut })
    }

    private fun act(action: suspend () -> String) {
        if (busy) return
        busy = true
        viewModelScope.launch {
            try {
                messageChannel.send(action())
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                messageChannel.send(messageOf(e))
            } finally {
                busy = false
            }
        }
    }

    private suspend fun quietly(action: suspend () -> Unit) {
        try {
            action()
        } catch (e: CancellationException) {
            throw e
        } catch (_: Exception) {
            // The lists show the same problem
        }
    }
}
