import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../services/cloud_repository.dart';
import '../state/carevault_scope.dart';

/// Authentication screen supporting Sign In, Sign Up, Password Reset & Demo Access.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _emergencyCtrl = TextEditingController(text: '+91 98400 11223');

  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _busy = false;
  String _bloodGroup = 'O+';
  String? _errorText;

  static const _bloodGroups = [
    'O+',
    'O-',
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _emergencyCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final store = CareVaultScope.of(context).store;

    setState(() {
      _busy = true;
      _errorText = null;
    });

    try {
      if (_isSignUp) {
        await store.signUp(
          displayName: _nameCtrl.text,
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
          bloodGroup: _bloodGroup,
          emergencyContact: _emergencyCtrl.text,
        );
      } else {
        await store.signIn(
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
        );
      }
    } on AuthFlowException catch (e) {
      if (mounted) setState(() => _errorText = e.message);
    } catch (e) {
      if (mounted) setState(() => _errorText = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _demoLogin() async {
    final store = CareVaultScope.of(context).store;
    setState(() {
      _busy = true;
      _errorText = null;
    });
    try {
      await store.signInDemo();
    } on AuthFlowException catch (e) {
      if (mounted) setState(() => _errorText = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openResetDialog() async {
    final store = CareVaultScope.of(context).store;
    final email = await showDialog<String>(
      context: context,
      builder: (_) => _ForgotPasswordDialog(initialEmail: _emailCtrl.text),
    );
    if (email == null || !mounted) return;
    try {
      await store.resetPassword(email);
      if (mounted) {
        showCareVaultSnackBar(
          context,
          message: 'Password reset instructions prepared for $email.',
        );
      }
    } on AuthFlowException catch (e) {
      if (mounted) {
        showCareVaultSnackBar(context, message: e.message, isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = CareVaultScope.of(context).store;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color:
                                    CareVaultTheme.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.health_and_safety,
                                size: 30,
                                color: CareVaultTheme.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    store.config.appTitle,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: CareVaultTheme.textPrimary,
                                    ),
                                  ),
                                  const Text(
                                    'Personal Health, Prescriptions & Cloud Vault',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: CareVaultTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Chip(
                              avatar: Icon(
                                store.cloudRepository.isFirebaseLive
                                    ? Icons.cloud_done
                                    : Icons.storage,
                                size: 16,
                                color: CareVaultTheme.primary,
                              ),
                              label: Text(store.cloudRepository.backendLabel),
                            ),
                            Chip(
                              label: Text(store.config.flavorLabel),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(
                              value: false,
                              label: Text('Sign In'),
                              icon: Icon(Icons.login, size: 16),
                            ),
                            ButtonSegment(
                              value: true,
                              label: Text('Create Account'),
                              icon: Icon(Icons.person_add_outlined, size: 16),
                            ),
                          ],
                          selected: {_isSignUp},
                          onSelectionChanged: (sel) {
                            setState(() {
                              _isSignUp = sel.first;
                              _errorText = null;
                            });
                          },
                        ),
                        const SizedBox(height: 18),
                        if (_isSignUp) ...[
                          TextFormField(
                            controller: _nameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Full Name *',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            validator: (v) => (v == null || v.trim().length < 2)
                                ? 'Enter your full name.'
                                : null,
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextFormField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email Address *',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          validator: (v) => (v == null || !v.contains('@'))
                              ? 'Enter a valid email address.'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _passwordCtrl,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            labelText: 'Password *',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (v) => (v == null || v.length < 6)
                              ? 'Minimum 6 characters required.'
                              : null,
                        ),
                        if (_isSignUp) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: DropdownButtonFormField<String>(
                                  initialValue: _bloodGroup,
                                  decoration: const InputDecoration(
                                    labelText: 'Blood Group',
                                  ),
                                  items: _bloodGroups
                                      .map(
                                        (bg) => DropdownMenuItem(
                                          value: bg,
                                          child: Text(bg),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => _bloodGroup = val);
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 3,
                                child: TextFormField(
                                  controller: _emergencyCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'ICE Phone',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ] else
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _openResetDialog,
                              child: const Text('Forgot Password?'),
                            ),
                          ),
                        if (_errorText != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color:
                                  CareVaultTheme.danger.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: CareVaultTheme.danger
                                    .withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              _errorText!,
                              style: const TextStyle(
                                color: CareVaultTheme.danger,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _busy ? null : _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: CareVaultTheme.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: Text(
                            _busy
                                ? 'Authenticating...'
                                : (_isSignUp
                                    ? 'Create CareVault Account'
                                    : 'Sign In to CareVault'),
                          ),
                        ),
                        if (!store.cloudRepository.isFirebaseLive) ...[
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: _busy ? null : _demoLogin,
                            icon: const Icon(Icons.bolt),
                            label: const Text('Instant Demo Login (Sandbox)'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ForgotPasswordDialog extends StatefulWidget {
  const _ForgotPasswordDialog({required this.initialEmail});
  final String initialEmail;

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reset Password'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _ctrl,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Account Email *'),
          validator: (v) =>
              (v == null || !v.contains('@')) ? 'Enter valid email.' : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop(_ctrl.text.trim());
            }
          },
          child: const Text('Send Reset'),
        ),
      ],
    );
  }
}
