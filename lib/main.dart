import 'package:material_ui/material_ui.dart';

import 'repositories/auth_repository.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const ClassNotesOrganizerApp());
}

class ClassNotesOrganizerApp extends StatelessWidget {
  const ClassNotesOrganizerApp({super.key});

  static const appTitle = 'Class Notes Organizer';

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appTitle,
      theme: AppTheme.light,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, this.repository});

  final AuthRepository? repository;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final AuthRepository _repository;
  LocalUser? _user;
  Object? _loadError;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? AuthRepository();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final user = await _repository.getCurrentUser();
      if (!mounted) {
        return;
      }
      setState(() {
        _user = user;
        _loadError = null;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadError = error;
        _isLoading = false;
      });
    }
  }

  Future<void> _onAuthenticated(LocalUser user) async {
    if (mounted) {
      setState(() => _user = user);
    }
  }

  Future<void> _logout() async {
    await _repository.logout();
    if (mounted) {
      setState(() => _user = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_loadError != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline_rounded, size: 36),
                const SizedBox(height: 12),
                const Text('Unable to check your saved session.'),
                const SizedBox(height: 8),
                Text(_loadError.toString(), textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () {
                    setState(() => _isLoading = true);
                    _restoreSession();
                  },
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (_user == null) {
      return AuthScreen(
        onAuthenticated: _onAuthenticated,
        repository: _repository,
      );
    }
    return HomeScreen(onLogout: _logout);
  }
}
