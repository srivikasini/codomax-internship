import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../controllers/app_scope.dart';
import '../widgets/ui_helpers.dart';

/// User registration and sign-in screen backed by Firebase Auth or Sandbox Auth.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isRegisterMode = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = AppScope.authOf(context, listen: false);
    if (auth.isBusy) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final bool ok;
    if (_isRegisterMode) {
      ok = await auth.register(
        displayName: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
    } else {
      ok = await auth.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
    }

    if (!mounted || !ok) return;
    showCloudSnackBar(
      context,
      message: _isRegisterMode
          ? 'Account created successfully.'
          : 'Signed in successfully.',
    );
  }

  Future<void> _showForgotPasswordDialog() async {
    final resetController = TextEditingController(
      text: _emailController.text.trim(),
    );
    final email = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Reset Password'),
          content: TextField(
            controller: resetController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Registered Email',
              hintText: 'you@example.com',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(resetController.text),
              child: const Text('Send Reset'),
            ),
          ],
        );
      },
    );
    resetController.dispose();

    if (email == null || !mounted) return;
    final error = await AppScope.authOf(context, listen: false)
        .sendPasswordReset(email);
    if (!mounted) return;
    showCloudSnackBar(
      context,
      message: error ?? 'Password reset instructions processed for $email.',
      isError: error != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.authOf(context, listen: false);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: ListenableBuilder(
                listenable: auth,
                builder: (context, _) {
                  return Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: CloudTheme.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: CloudTheme.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                height: 48,
                                width: 48,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      CloudTheme.primary,
                                      CloudTheme.primaryDark,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.cloud_done_outlined,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'CloudPulse',
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        color: CloudTheme.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      'Live REST API & Cloud Notes',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: CloudTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              CloudModeBadge(
                                isLiveFirebase: auth.isLiveFirebase,
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<bool>(
                              segments: const [
                                ButtonSegment(
                                  value: false,
                                  label: Text('Sign In'),
                                ),
                                ButtonSegment(
                                  value: true,
                                  label: Text('Create Account'),
                                ),
                              ],
                              selected: {_isRegisterMode},
                              showSelectedIcon: false,
                              onSelectionChanged: (selection) {
                                auth.clearError();
                                setState(() {
                                  _isRegisterMode = selection.first;
                                });
                              },
                            ),
                          ),
                          const SizedBox(height: 20),
                          if (auth.errorMessage != null) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: CloudTheme.danger.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color:
                                      CloudTheme.danger.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    size: 18,
                                    color: CloudTheme.danger,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      auth.errorMessage!,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: CloudTheme.danger,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                          if (_isRegisterMode) ...[
                            TextFormField(
                              controller: _nameController,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Full Name *',
                                hintText: 'e.g., Srivikasini Velavan',
                                prefixIcon: Icon(
                                  Icons.person_outline,
                                  color: CloudTheme.primary,
                                ),
                              ),
                              validator: auth.validateName,
                            ),
                            const SizedBox(height: 14),
                          ],
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Email Address *',
                              hintText: 'you@example.com',
                              prefixIcon: Icon(
                                Icons.email_outlined,
                                color: CloudTheme.primary,
                              ),
                            ),
                            validator: auth.validateEmail,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: 'Password *',
                              hintText: 'At least 6 characters',
                              prefixIcon: const Icon(
                                Icons.lock_outline,
                                color: CloudTheme.primary,
                              ),
                              suffixIcon: IconButton(
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            validator: auth.validatePassword,
                          ),
                          if (!_isRegisterMode) ...[
                            const SizedBox(height: 6),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: auth.isBusy
                                    ? null
                                    : _showForgotPasswordDialog,
                                child: const Text('Forgot password?'),
                              ),
                            ),
                          ] else
                            const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: FilledButton.icon(
                              onPressed: auth.isBusy ? null : _submit,
                              style: FilledButton.styleFrom(
                                backgroundColor: CloudTheme.primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: auth.isBusy
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Icon(
                                      _isRegisterMode
                                          ? Icons.person_add_outlined
                                          : Icons.login,
                                    ),
                              label: Text(
                                _isRegisterMode ? 'Create Account' : 'Sign In',
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            auth.isLiveFirebase
                                ? 'Connected to Firebase Authentication & Cloud Firestore.'
                                : 'Running in Local Cloud Sandbox mode until Firebase credentials are connected via flutterfire configure.',
                            style: const TextStyle(
                              fontSize: 12,
                              color: CloudTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
