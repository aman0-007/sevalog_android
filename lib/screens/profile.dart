import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../links.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/page.dart';
import 'certificates.dart';
import 'change_password.dart';
import 'everyone.dart';
import 'my_details.dart';
import 'shell.dart';
import 'tasks.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final services = Services.of(context), text = Theme.of(context).textTheme, tone = context.tone;
    return ListenableBuilder(
      listenable: Listenable.merge([services.api.sessions, services.settings]),
      builder: (context, _) {
        final user = services.api.sessions.value?.user;
        return TabPage(
          children: [
            if (user != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${user.firstName} ${user.lastName}', style: text.headlineMedium),
                  Text(user.email, style: text.bodyLarge?.copyWith(color: tone.soft)),
                ],
              ),
            const SizedBox(height: 22),
            if (user != null && !user.isAdmin) ...[
              _Link(Icons.badge_outlined, 'My details', const MyDetailsScreen()),
              _Link(Icons.task_alt_rounded, 'My tasks', const MyTasksScreen()),
              _Link(Icons.description_outlined, 'Certificates', const CertificatesScreen()),
              _Link(Icons.groups_outlined, 'Who gives the most', const EveryoneScreen()),
            ] else
              _Link(Icons.task_alt_rounded, 'My tasks', const MyTasksScreen()),
            _Link(Icons.lock_outline_rounded, 'Change password', const ChangePasswordScreen()),
            const SizedBox(height: 20),
            Choices(
              label: 'Look of the app',
              options: const ['Like the phone', 'Light', 'Dark'],
              chosen: {
                const ['Like the phone', 'Light', 'Dark'][services.settings.theme.index],
              },
              onTap: (x) => services.settings.setTheme(ThemeMode.values[const ['Like the phone', 'Light', 'Dark'].indexOf(x)]),
            ),
            const SizedBox(height: 30),
            AppButton('Log out', kind: ButtonKind.quiet, icon: Icons.logout_rounded, onTap: () => confirmSignOut(context)),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 22,
              children: [
                TextLink('Privacy', onTap: () => openPage(privacyPage)),
                TextLink(
                  'Licences',
                  onTap: () => showLicensePage(context: context, applicationName: 'Humbloo'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _Link extends StatelessWidget {
  const _Link(this.icon, this.label, this.page);
  final IconData icon;
  final String label;
  final Widget page;

  @override
  Widget build(BuildContext context) => CardRow(
    title: label,
    leading: Icon(icon, color: context.tone.text),
    onTap: () => open<void>(context, page),
  );
}

Future<void> confirmSignOut(BuildContext context) async {
  final sessions = Services.of(context).api.sessions;
  if (await ask(context, 'Log out?', 'Everything you did stays safe.', yes: 'Log out', no: 'Stay')) await sessions.signOut();
}
