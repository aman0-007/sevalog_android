import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../theme.dart';
import '../widgets/buddy.dart';
import '../widgets/common.dart';
import 'profile.dart';

/// Admin accounts can log in; their own screens come in a later step.
class AdminSoon extends StatelessWidget {
  const AdminSoon({super.key, required this.user});
  final User user;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return FormPage(
      footer: AppButton('Log out', kind: ButtonKind.quiet, onTap: () => confirmSignOut(context)),
      children: [
        const SizedBox(height: 60),
        const Center(
          child: Buddy(color: Brand.green, width: 92, arms: Arms.wave),
        ),
        const SizedBox(height: 24),
        Text('Hello ${user.firstName}', textAlign: TextAlign.center, style: text.headlineMedium),
        const SizedBox(height: 10),
        Text(
          'The screens for organisers are not in the app yet. Please use the website until then.',
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(color: context.tone.soft),
        ),
      ],
    );
  }
}
