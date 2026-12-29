import 'package:material_ui/material_ui.dart';

import '../repositories/auth_repository.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.onAuthenticated, this.repository});

  final Future<void> Function(LocalUser user) onAuthenticated;
  final AuthRepository? repository;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  late final AuthRepository _repository;
  bool _isRegistering = false;
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  bool _rememberMe = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? AuthRepository();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final LocalUser user;
      if (_isRegistering) {
        user = await _repository.register(
          fullName: _fullNameController.text,
          email: _emailController.text,
          password: _passwordController.text,
        );
      } else {
        user = await _repository.login(
          email: _emailController.text,
          password: _passwordController.text,
          rememberMe: _rememberMe,
        );
      }

      await widget.onAuthenticated(user);
    } on AuthException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = error.message);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Unable to continue right now. $error');
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) {
      return 'Email address is required.';
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required.';
    }
    if (_isRegistering && value.length < 8) {
      return 'Use at least 8 characters.';
    }
    return null;
  }

  Widget _buildBrandMark({bool light = false}) {
    final foreground = light ? Colors.white : const Color(0xFF10253E);
    final muted = light ? const Color(0xFFB8C8D9) : const Color(0xFF64748B);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: light
                ? Colors.white.withValues(alpha: 0.12)
                : const Color(0xFFE1F2EF),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(
            Icons.menu_book_rounded,
            color: light ? const Color(0xFF6EE7D8) : const Color(0xFF0F766E),
            size: 23,
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'CLASS NOTES',
              style: TextStyle(
                color: foreground,
                fontSize: 13,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.15,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'ORGANIZER',
              style: TextStyle(
                color: muted,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.7,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBrandPanel() {
    return Container(
      height: 620,
      constraints: const BoxConstraints(minHeight: 620),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF10253E),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10253E).withValues(alpha: 0.15),
            blurRadius: 35,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -120,
            top: 100,
            child: Container(
              width: 330,
              height: 330,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.06),
                  width: 1,
                ),
              ),
            ),
          ),
          Positioned(
            right: -76,
            top: 144,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.06),
                  width: 1,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildBrandMark(light: true),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A3A51),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: const Color(0xFF31536A)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome_outlined,
                        color: Color(0xFF6EE7D8),
                        size: 15,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'A calmer way to study',
                        style: TextStyle(
                          color: Color(0xFFD8E5EE),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                const Text(
                  'Make room\nfor learning.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 42,
                    fontWeight: FontWeight.w700,
                    height: 1.12,
                    letterSpacing: -1.2,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Keep every class, idea, and useful detail\norganized in one thoughtful space.',
                  style: TextStyle(
                    color: Color(0xFFB8C8D9),
                    fontSize: 15,
                    height: 1.65,
                  ),
                ),
                const Spacer(),
                const Divider(color: Color(0xFF294157)),
                const SizedBox(height: 18),
                const Row(
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      color: Color(0xFF6EE7D8),
                      size: 18,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Your account and notes stay on this device.',
                        style: TextStyle(
                          color: Color(0xFFD8E5EE),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    Key? fieldKey,
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    bool obscureText = false,
    Widget? suffixIcon,
    Iterable<String>? autofillHints,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF26374A),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          key: fieldKey,
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          obscureText: obscureText,
          autofillHints: autofillHints,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, size: 19, color: const Color(0xFF718096)),
            suffixIcon: suffixIcon,
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordField({
    required Key fieldKey,
    required String label,
    required TextEditingController controller,
    required bool visible,
    required VoidCallback onToggle,
    required String? Function(String?) validator,
    String? Function(String?)? extraValidator,
  }) {
    return _buildTextField(
      fieldKey: fieldKey,
      label: label,
      hint: 'Enter your password',
      controller: controller,
      icon: Icons.lock_outline_rounded,
      validator: (value) => extraValidator?.call(value) ?? validator(value),
      obscureText: !visible,
      textInputAction: _isRegistering
          ? TextInputAction.next
          : TextInputAction.done,
      autofillHints: _isRegistering
          ? const [AutofillHints.newPassword]
          : const [AutofillHints.password],
      suffixIcon: IconButton(
        onPressed: onToggle,
        tooltip: visible ? 'Hide password' : 'Show password',
        icon: Icon(
          visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          size: 19,
        ),
      ),
    );
  }

  Widget _buildFormCard() {
    final isRegistering = _isRegistering;
    final horizontalPadding = MediaQuery.sizeOf(context).width <= 360
        ? 24.0
        : 38.0;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: 36,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE7ECF0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10253E).withValues(alpha: 0.06),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildBrandMark(),
              const SizedBox(height: 36),
              Text(
                isRegistering ? 'Create your account' : 'Welcome Back',
                style: const TextStyle(
                  color: Color(0xFF10253E),
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.75,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                isRegistering
                    ? 'Start building a more organized study routine.'
                    : 'Sign in to pick up right where you left off.',
                style: const TextStyle(
                  color: Color(0xFF68788A),
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF1F0),
                    border: Border.all(color: const Color(0xFFF4C7C4)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: Color(0xFFB42318),
                        size: 18,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: Color(0xFF912018),
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
              ],
              if (isRegistering) ...[
                _buildTextField(
                  fieldKey: const ValueKey('auth-full-name-field'),
                  label: 'Full name',
                  hint: 'Your name',
                  controller: _fullNameController,
                  icon: Icons.person_outline_rounded,
                  validator: (value) => (value?.trim().isNotEmpty ?? false)
                      ? null
                      : 'Full name is required.',
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                ),
                const SizedBox(height: 18),
              ],
              _buildTextField(
                fieldKey: const ValueKey('auth-email-field'),
                label: 'Email address',
                hint: 'you@example.com',
                controller: _emailController,
                icon: Icons.mail_outline_rounded,
                validator: _validateEmail,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
              ),
              const SizedBox(height: 18),
              _buildPasswordField(
                fieldKey: const ValueKey('auth-password-field'),
                label: 'Password',
                controller: _passwordController,
                visible: _isPasswordVisible,
                onToggle: () =>
                    setState(() => _isPasswordVisible = !_isPasswordVisible),
                validator: _validatePassword,
              ),
              if (isRegistering) ...[
                const SizedBox(height: 18),
                _buildPasswordField(
                  fieldKey: const ValueKey('auth-confirm-password-field'),
                  label: 'Confirm password',
                  controller: _confirmPasswordController,
                  visible: _isConfirmPasswordVisible,
                  onToggle: () => setState(
                    () =>
                        _isConfirmPasswordVisible = !_isConfirmPasswordVisible,
                  ),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Confirm your password.'
                      : null,
                  extraValidator: (value) => value == _passwordController.text
                      ? null
                      : 'Passwords do not match.',
                ),
              ],
              if (!isRegistering) ...[
                const SizedBox(height: 14),
                Material(
                  color: Colors.transparent,
                  child: CheckboxListTile(
                    value: _rememberMe,
                    onChanged: _isSubmitting
                        ? null
                        : (value) =>
                              setState(() => _rememberMe = value ?? false),
                    title: const Text(
                      'Remember me on this device',
                      style: TextStyle(color: Color(0xFF536477), fontSize: 13),
                    ),
                    contentPadding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: _isSubmitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 21,
                          height: 21,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              isRegistering ? 'Create Account' : 'Log In',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(width: 9),
                            const Icon(Icons.arrow_forward_rounded, size: 18),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 22),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    isRegistering
                        ? 'Already have an account?'
                        : 'New to Class Notes Organizer?',
                    style: const TextStyle(
                      color: Color(0xFF68788A),
                      fontSize: 13,
                    ),
                  ),
                  TextButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => setState(() {
                            _isRegistering = !_isRegistering;
                            _errorMessage = null;
                          }),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF0F766E),
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                    ),
                    child: Text(
                      isRegistering ? 'Log in' : 'Create account',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Divider(color: Color(0xFFE9EEF2)),
              const SizedBox(height: 15),
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: Color(0xFF7C8B99),
                    size: 16,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Local account only — it won’t sync across devices. '
                      'Notes remain in this device’s shared library.',
                      style: TextStyle(
                        color: Color(0xFF7C8B99),
                        fontSize: 11,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6F8),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 860;
            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: isWide ? 36 : 20,
                vertical: isWide ? 40 : 24,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: isWide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(flex: 5, child: _buildBrandPanel()),
                            const SizedBox(width: 32),
                            Expanded(flex: 4, child: _buildFormCard()),
                          ],
                        )
                      : Column(
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 500),
                              child: _buildFormCard(),
                            ),
                          ],
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
