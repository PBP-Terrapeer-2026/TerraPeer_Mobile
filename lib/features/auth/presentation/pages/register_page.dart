import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_error_banner.dart';

/// Sign-up form. Uses the same rules as the website: the server checks the
/// username and password (length, common passwords, similarity) and its
/// per-field messages are shown under the matching field.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  static final _usernamePattern = RegExp(r'^[\w.@+-]+$');

  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePassword = true;
  bool _submitting = false;
  String? _errorMessage;
  Map<String, String> _serverErrors = const {};

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _errorMessage = null;
      _serverErrors = const {};
    });
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    try {
      await context.read<AuthProvider>().register(
        username: _usernameController.text,
        password: _passwordController.text,
        passwordConfirmation: _confirmController.text,
      );
      // The router moves on to the requested page once logged in.
    } on ApiException catch (e) {
      if (!mounted) return;
      final fields = {
        for (final field in const ['username', 'password1', 'password2'])
          if (e.errorFor(field) != null) field: e.errorFor(field)!,
      };
      setState(() {
        _serverErrors = fields;
        _errorMessage = fields.isEmpty ? e.message : null;
      });
      _formKey.currentState!
          .validate(); // show the server messages under the fields
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String? _validateUsername(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Username wajib diisi.';
    if (text.length > 150) return 'Username maksimal 150 karakter.';
    if (!_usernamePattern.hasMatch(text)) {
      return 'Hanya huruf, angka, dan @ . + - _ yang diperbolehkan.';
    }
    return _serverErrors['username'];
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Password wajib diisi.';
    if (value.length < 8) return 'Password minimal 8 karakter.';
    if (RegExp(r'^\d+$').hasMatch(value)) {
      return 'Password tidak boleh hanya angka.';
    }
    return _serverErrors['password1'];
  }

  String? _validateConfirmation(String? value) {
    if (value == null || value.isEmpty) return 'Ulangi password.';
    if (value != _passwordController.text) return 'Password tidak sama.';
    return _serverErrors['password2'];
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final current = GoRouterState.of(context).uri;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(withReturnPath(AppRoutes.login, current)),
        ),
        title: const Text('Daftar'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.eco, size: 56, color: AppColors.primary),
                      const SizedBox(height: 12),
                      Text(
                        'Buat akun TerraPeer',
                        textAlign: TextAlign.center,
                        style: textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Akun ini juga bisa dipakai untuk masuk di situs web.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 28),
                      if (_errorMessage != null)
                        AuthErrorBanner(message: _errorMessage!),
                      TextFormField(
                        controller: _usernameController,
                        enabled: !_submitting,
                        autofillHints: const [AutofillHints.newUsername],
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Username',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: _validateUsername,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        enabled: !_submitting,
                        obscureText: _obscurePassword,
                        autofillHints: const [AutofillHints.newPassword],
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          helperText:
                              'Minimal 8 karakter, jangan yang mudah ditebak.',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? 'Tampilkan password'
                                : 'Sembunyikan password',
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                        ),
                        validator: _validatePassword,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _confirmController,
                        enabled: !_submitting,
                        obscureText: _obscurePassword,
                        autofillHints: const [AutofillHints.newPassword],
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'Ulangi password',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        validator: _validateConfirmation,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: _submitting ? null : _submit,
                        child: _submitting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Daftar'),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Sudah punya akun?',
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                          TextButton(
                            onPressed: _submitting
                                ? null
                                : () => context.go(
                                    withReturnPath(AppRoutes.login, current),
                                  ),
                            child: const Text('Masuk'),
                          ),
                        ],
                      ),
                    ],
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
