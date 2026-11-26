import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../controllers/app_scope.dart';
import '../widgets/ui_helpers.dart';

/// Profile, Firebase connection status, Firestore schema summary, and sign-out screen.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  Future<void> _signOut(BuildContext context) async {
    final confirmed = await showCloudConfirmDialog(
      context,
      title: 'Sign Out',
      message: 'Sign out of your CloudPulse session?',
      confirmLabel: 'Sign Out',
    );
    if (!confirmed || !context.mounted) return;

    await AppScope.authOf(context, listen: false).signOut();
  }

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.authOf(context, listen: false);
    final cloud = AppScope.cloudOf(context, listen: false);

    return ListenableBuilder(
      listenable: Listenable.merge([auth, cloud]),
      builder: (context, _) {
        final user = auth.user;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Account & Cloud',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: CloudTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Authenticated user profile, backend mode, and Firestore collections.',
                style: TextStyle(
                  fontSize: 13,
                  color: CloudTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [CloudTheme.primary, CloudTheme.primaryDark],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      child: Text(
                        (user?.displayName.isNotEmpty ?? false)
                            ? user!.displayName[0].toUpperCase()
                            : 'U',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.displayName ?? 'Cloud User',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user?.email ?? '',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'UID: ${user?.uid ?? '-'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: CloudTheme.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: CloudTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Cloud Backend Status',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: CloudTheme.textPrimary,
                            ),
                          ),
                        ),
                        CloudModeBadge(isLiveFirebase: auth.isLiveFirebase),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      auth.isLiveFirebase
                          ? 'Connected live to Firebase Authentication & Cloud Firestore.'
                          : 'Running in Local Sandbox mode. To connect your live Firebase project, run "flutterfire configure" in Task-3-CloudApp and rebuild.',
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: CloudTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: CloudTheme.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: CloudTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Firestore Collections & Security Schema',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: CloudTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SchemaRow(
                      path: 'users/{uid}',
                      description: 'User profile (owner read/write)',
                    ),
                    const Divider(height: 18, color: CloudTheme.border),
                    _SchemaRow(
                      path: 'users/{uid}/notes/{noteId}',
                      description: '${cloud.notes.length} synced notes',
                    ),
                    const Divider(height: 18, color: CloudTheme.border),
                    _SchemaRow(
                      path: 'users/{uid}/bookmarks/{id}',
                      description: '${cloud.bookmarks.length} saved REST items',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () => _signOut(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: CloudTheme.danger,
                    side: const BorderSide(color: CloudTheme.danger),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.logout),
                  label: const Text('Sign Out'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SchemaRow extends StatelessWidget {
  const _SchemaRow({
    required this.path,
    required this.description,
  });

  final String path;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          path,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: CloudTheme.primary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          description,
          style: const TextStyle(
            fontSize: 12.5,
            color: CloudTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}
