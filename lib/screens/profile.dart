import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../links.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'shell.dart';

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
            const SizedBox(height: 30),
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

Future<void> confirmSignOut(BuildContext context) async {
  final sessions = Services.of(context).api.sessions;
  final sure = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: context.tone.page,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text('Log out?', style: Theme.of(context).textTheme.titleLarge),
      content: Text('Your hours and badges stay safe.', style: Theme.of(context).textTheme.bodyMedium),
      actionsAlignment: MainAxisAlignment.end,
      actions: [
        TextLink('Stay', onTap: () => Navigator.pop(context, false)),
        TextLink('Log out', onTap: () => Navigator.pop(context, true)),
      ],
    ),
  );
  if (sure ?? false) await sessions.signOut();
}
