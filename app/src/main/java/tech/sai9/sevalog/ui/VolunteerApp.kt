package tech.sai9.sevalog.ui

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.animation.slideOutVertically
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.IntOffset
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LifecycleEventEffect
import androidx.navigation.NavGraph.Companion.findStartDestination
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableSharedFlow
import tech.sai9.sevalog.AppLock
import tech.sai9.sevalog.data.User

private const val SCAN = "scan"
private const val PROFILE = "profile"

private val Slide = tween<IntOffset>(320, easing = FastOutSlowInEasing)

/** `lockSetting` is null on a phone without a screen lock. */
@Composable
fun VolunteerApp(user: User, model: VolunteerViewModel, lockSetting: AppLock?) {
    val nav = rememberNavController()
    val route = nav.currentBackStackEntryAsState().value?.destination?.route
    val tab = Tab.entries.find { it.name == route }
    val toTop = remember { MutableSharedFlow<Unit>(extraBufferCapacity = 1) }
    var message by remember { mutableStateOf<String?>(null) }
    var openEvent by rememberSaveable { mutableStateOf<String?>(null) }
    var openTask by rememberSaveable { mutableStateOf<String?>(null) }

    LaunchedEffect(model) {
        model.messages.collect {
            message = it
            // Long messages stay longer
            delay(2_500L + 40L * it.length)
            message = null
        }
    }
    var first by remember { mutableStateOf(true) }
    LifecycleEventEffect(Lifecycle.Event.ON_RESUME) {
        if (first) first = false else model.refreshAll()
    }

    fun openTab(next: Tab) {
        if (next.name == nav.currentDestination?.route) {
            toTop.tryEmit(Unit)
            return
        }
        nav.navigate(next.name) {
            popUpTo(nav.graph.findStartDestination().id) { saveState = true }
            launchSingleTop = true
            restoreState = true
        }
    }

    fun openScanner() {
        model.startScan()
        nav.navigate(SCAN) { launchSingleTop = true }
    }

    val frame = remember(user) {
        PageFrame(user.firstName.take(1).uppercase(), ::openScanner, { nav.navigate(PROFILE) { launchSingleTop = true } }, toTop)
    }
    Surface(Modifier.fillMaxSize(), color = MaterialTheme.colorScheme.background) {
        Box {
            NavHost(
                nav, Tab.Dashboard.name,
                enterTransition = { fadeIn(tween(220)) + scaleIn(tween(220), initialScale = 0.985f) }, exitTransition = { fadeOut(tween(120)) },
            ) {
                composable(Tab.Dashboard.name) { DashboardScreen(user, model, frame, { openEvent = it }, ::openTab) }
                composable(Tab.Events.name) { EventsScreen(model, frame) { openEvent = it } }
                composable(Tab.Tasks.name) { TasksScreen(user, model, frame) { openTask = it } }
                composable(Tab.Community.name) { CommunityScreen(model, frame) }
                composable(Tab.Documents.name) { DocumentsScreen(model, frame) }
                composable(
                    SCAN, enterTransition = { slideInVertically(Slide) { it } }, exitTransition = { slideOutVertically(Slide) { it } },
                ) { ScanScreen(model, onClose = { nav.popBackStack() }) }
                composable(
                    PROFILE, enterTransition = { slideInHorizontally(Slide) { it } }, exitTransition = { slideOutHorizontally(Slide) { it } },
                ) { ProfileScreen(user, model, lockSetting, onClose = { nav.popBackStack() }) }
            }
            AnimatedVisibility(
                tab != null, Modifier.align(Alignment.BottomCenter), slideInVertically { it } + fadeIn(), slideOutVertically { it } + fadeOut(),
            ) {
                // Keeps its last state while it slides away
                val shown = remember { arrayOf(Tab.Dashboard) }
                if (tab != null) shown[0] = tab
                BottomNavigation(shown[0], ::openTab)
            }
            Toast(message, Modifier.align(Alignment.TopCenter).statusBarsPadding())
        }
    }

    model.events.value?.find { it.id == openEvent }?.let { event ->
        EventSheet(event, model, message, onScan = { openEvent = null; openScanner() }, onClose = { openEvent = null })
    }
    model.tasks.value?.find { it.id == openTask }?.let { task ->
        TaskSheet(task, isMine = task.assignedTo == user.userId, model, message, onClose = { openTask = null })
    }
}
