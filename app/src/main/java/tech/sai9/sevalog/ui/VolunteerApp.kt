package tech.sai9.sevalog.ui

import androidx.compose.foundation.layout.padding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.outlined.Assignment
import androidx.compose.material.icons.outlined.AccountCircle
import androidx.compose.material.icons.outlined.CalendarMonth
import androidx.compose.material.icons.outlined.Home
import androidx.compose.material.icons.outlined.QrCodeScanner
import androidx.compose.material.icons.outlined.WorkspacePremium
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ExtendedFloatingActionButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LifecycleEventEffect
import androidx.navigation.NavGraph.Companion.findStartDestination
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import tech.sai9.sevalog.AppLock
import tech.sai9.sevalog.data.User

private enum class Tab(val label: String, val icon: ImageVector) {
    Home("Home", Icons.Outlined.Home),
    Events("Events", Icons.Outlined.CalendarMonth),
    Tasks("Tasks", Icons.AutoMirrored.Outlined.Assignment),
    Certificates("Certificates", Icons.Outlined.WorkspacePremium),
}

private const val SCAN = "scan"
private const val PROFILE = "profile"

/** `lockSetting` is null on a phone without a screen lock. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun VolunteerApp(user: User, model: VolunteerViewModel, lockSetting: AppLock?) {
    val nav = rememberNavController()
    val route = nav.currentBackStackEntryAsState().value?.destination?.route
    val snackbar = remember { SnackbarHostState() }
    var openEvent by rememberSaveable { mutableStateOf<String?>(null) }
    var openTask by rememberSaveable { mutableStateOf<String?>(null) }

    LaunchedEffect(model) { model.messages.collect { snackbar.showSnackbar(it) } }
    var first by remember { mutableStateOf(true) }
    LifecycleEventEffect(Lifecycle.Event.ON_RESUME) {
        if (first) first = false else model.refreshAll()
    }

    fun openTab(tab: Tab) = nav.navigate(tab.name) {
        popUpTo(nav.graph.findStartDestination().id) { saveState = true }
        launchSingleTop = true
        restoreState = true
    }

    fun openScanner() {
        model.startScan()
        nav.navigate(SCAN) { launchSingleTop = true }
    }

    val tab = Tab.entries.find { it.name == route }
    Scaffold(
        topBar = {
            if (tab != null) TopAppBar(
                title = { Text(if (tab == Tab.Home) "Hello, ${user.firstName}" else tab.label, fontWeight = FontWeight.Bold) },
                actions = {
                    IconButton({ nav.navigate(PROFILE) { launchSingleTop = true } }) { Icon(Icons.Outlined.AccountCircle, "My account") }
                },
            )
        },
        bottomBar = {
            if (tab != null) NavigationBar(containerColor = MaterialTheme.colorScheme.surfaceContainer) {
                Tab.entries.forEach {
                    NavigationBarItem(it == tab, { openTab(it) }, { Icon(it.icon, null) }, label = { Text(it.label) })
                }
            }
        },
        floatingActionButton = {
            if (tab == Tab.Home || tab == Tab.Events) {
                ExtendedFloatingActionButton({ Text("Scan QR") }, { Icon(Icons.Outlined.QrCodeScanner, null) }, ::openScanner)
            }
        },
        snackbarHost = { SnackbarHost(snackbar) },
    ) { padding ->
        NavHost(nav, Tab.Home.name) {
            composable(Tab.Home.name) { HomeScreen(user, model, { openEvent = it }, { openTab(Tab.Events) }, Modifier.padding(padding)) }
            composable(Tab.Events.name) { EventsScreen(model, { openEvent = it }, Modifier.padding(padding)) }
            composable(Tab.Tasks.name) { TasksScreen(user, model, { openTask = it }, Modifier.padding(padding)) }
            composable(Tab.Certificates.name) { CertificatesScreen(model, Modifier.padding(padding)) }
            composable(SCAN) { ScanScreen(model, onClose = { nav.popBackStack() }) }
            composable(PROFILE) { ProfileScreen(user, model, lockSetting, onClose = { nav.popBackStack() }) }
        }
    }

    model.events.value?.find { it.id == openEvent }?.let { event ->
        EventSheet(event, model, onScan = { openEvent = null; openScanner() }, onClose = { openEvent = null })
    }
    model.tasks.value?.find { it.id == openTask }?.let { task ->
        TaskSheet(task, isMine = task.assignedTo == user.userId, model, onClose = { openTask = null })
    }
}
