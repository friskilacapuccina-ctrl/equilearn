import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'learning/voice_guide.dart';

import 'auth_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({
    required this.authController,
    required this.onAuthenticated,
    this.voiceGuide,
    this.onBack,
    super.key,
  });

  final AuthController authController;
  final ValueChanged<String> onAuthenticated;
  final VoiceGuide? voiceGuide;
  final VoidCallback? onBack;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _hidePassword = true;
  String? _errorMessage;
  late final VoiceGuide _voiceGuide;
  late final bool _ownsVoiceGuide;

  @override
  void initState() {
    super.initState();
    _ownsVoiceGuide = widget.voiceGuide == null;
    _voiceGuide = widget.voiceGuide ?? VoiceGuide();
    WidgetsBinding.instance.addPostFrameCallback((_) => _announceLogin());
  }

  Future<void> _announceLogin() async {
    await _voiceGuide.speak(
      'Hai! Selamat datang di EquiLearn. Masukkan email dan kata sandi untuk mulai belajar. Kalau belum punya akun, pilih Daftar, ya!',
    );
  }

  @override
  void dispose() {
    if (_ownsVoiceGuide) {
      unawaited(_voiceGuide.stopSpeaking());
      unawaited(_voiceGuide.disposeVoiceGuide());
    }
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    // Use the login gesture to unlock browser speech before async auth work.
    _voiceGuide.speakFromUserGesture(
      'Baik, kita masuk ke EquiLearn. Sebentar, ya.',
    );
    // Prime microphone permission from this direct tap. The dashboard starts
    // listening automatically after navigation, when browsers may block a new
    // permission prompt because it is no longer tied to a user gesture.
    unawaited(_voiceGuide.prepareListening());
    setState(() => _errorMessage = null);
    try {
      await widget.authController.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      widget.onAuthenticated(
        widget.authController.sessionRemembered
            ? 'Berhasil masuk. Sesi tersimpan di perangkat ini; kamu akan langsung masuk saat aplikasi dibuka lagi.'
            : 'Berhasil masuk, tetapi sesi tidak dapat disimpan. Periksa ruang penyimpanan perangkat agar tidak perlu masuk lagi.',
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMessage = 'Login belum berhasil. Silakan coba lagi.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => _AuthShell(
    onBack: widget.onBack,
    title: 'Masuk ke EquiLearn',
    description: 'Senang melihatmu kembali. Lanjutkan belajarmu.',
    children: [
      Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              key: const ValueKey('login-email'),
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: _inputDecoration(
                label: 'Email',
                icon: Icons.email_outlined,
                helperText: 'Gunakan email lengkap, bukan username.',
              ),
              validator: _validateEmail,
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const ValueKey('login-password'),
              controller: _passwordController,
              obscureText: _hidePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => _login(),
              decoration:
                  _inputDecoration(
                    label: 'Kata sandi',
                    icon: Icons.lock_outline_rounded,
                    helperText: 'Minimal 8 karakter untuk mode demo.',
                  ).copyWith(
                    suffixIcon: IconButton(
                      tooltip: _hidePassword
                          ? 'Tampilkan kata sandi'
                          : 'Sembunyikan kata sandi',
                      onPressed: () =>
                          setState(() => _hidePassword = !_hidePassword),
                      icon: Icon(
                        _hidePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
              validator: _validatePassword,
            ),
            const SizedBox(height: 20),
            const _PrototypeNotice(),
            if (_errorMessage != null) ...[
              const SizedBox(height: 14),
              _StatusNotice(message: _errorMessage!, isError: true),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                key: const ValueKey('login-submit'),
                onPressed: _login,
                child: const Text('Masuk'),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Center(
        child: TextButton(
          key: const ValueKey('open-register'),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => RegisterPage(
                authController: widget.authController,
                onAuthenticated: widget.onAuthenticated,
                voiceGuide: _voiceGuide,
              ),
            ),
          ),
          child: const Text('Belum punya akun? Daftar'),
        ),
      ),
    ],
  );
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({
    required this.authController,
    required this.onAuthenticated,
    this.voiceGuide,
    super.key,
  });

  final AuthController authController;
  final ValueChanged<String> onAuthenticated;
  final VoiceGuide? voiceGuide;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _hidePassword = true;
  bool _hideConfirmation = true;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    widget.voiceGuide?.speakFromUserGesture(
      'Baik, kita siapkan akun EquiLearn dulu, ya.',
    );
    if (widget.voiceGuide != null) {
      unawaited(widget.voiceGuide!.prepareListening());
    }
    setState(() => _errorMessage = null);
    try {
      await widget.authController.register(
        fullName: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      widget.onAuthenticated(
        widget.authController.sessionRemembered
            ? 'Akun demo dibuat. Sesi tersimpan di perangkat ini; kamu akan langsung masuk saat aplikasi dibuka lagi.'
            : 'Akun demo dibuat, tetapi sesi tidak dapat disimpan. Periksa ruang penyimpanan perangkat agar tidak perlu masuk lagi.',
      );
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _errorMessage = 'Pendaftaran belum berhasil. Silakan coba lagi.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => _AuthShell(
    title: 'Buat akun EquiLearn',
    description: 'Satu langkah kecil untuk belajar lebih mudah.',
    children: [
      Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              key: const ValueKey('register-name'),
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              decoration: _inputDecoration(
                label: 'Nama lengkap',
                icon: Icons.person_outline_rounded,
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Masukkan nama lengkap.'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const ValueKey('register-email'),
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newUsername],
              decoration: _inputDecoration(
                label: 'Email',
                icon: Icons.email_outlined,
              ),
              validator: _validateEmail,
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const ValueKey('register-password'),
              controller: _passwordController,
              obscureText: _hidePassword,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              decoration:
                  _inputDecoration(
                    label: 'Kata sandi',
                    icon: Icons.lock_outline_rounded,
                    helperText: 'Gunakan minimal 8 karakter.',
                  ).copyWith(
                    suffixIcon: IconButton(
                      tooltip: _hidePassword
                          ? 'Tampilkan kata sandi'
                          : 'Sembunyikan kata sandi',
                      onPressed: () =>
                          setState(() => _hidePassword = !_hidePassword),
                      icon: Icon(
                        _hidePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
              validator: _validatePassword,
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const ValueKey('register-confirm-password'),
              obscureText: _hideConfirmation,
              textInputAction: TextInputAction.done,
              decoration:
                  _inputDecoration(
                    label: 'Ulangi kata sandi',
                    icon: Icons.lock_reset_rounded,
                  ).copyWith(
                    suffixIcon: IconButton(
                      tooltip: _hideConfirmation
                          ? 'Tampilkan kata sandi'
                          : 'Sembunyikan kata sandi',
                      onPressed: () => setState(
                        () => _hideConfirmation = !_hideConfirmation,
                      ),
                      icon: Icon(
                        _hideConfirmation
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Ulangi kata sandi untuk konfirmasi.';
                }
                if (value != _passwordController.text) {
                  return 'Kata sandi belum sama.';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            const _PrototypeNotice(),
            if (_errorMessage != null) ...[
              const SizedBox(height: 14),
              _StatusNotice(message: _errorMessage!, isError: true),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                key: const ValueKey('register-submit'),
                onPressed: _register,
                child: const Text('Daftar'),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      Center(
        child: TextButton(
          key: const ValueKey('open-login'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Sudah punya akun? Masuk'),
        ),
      ),
    ],
  );
}

class _AuthShell extends StatelessWidget {
  const _AuthShell({
    required this.title,
    required this.description,
    required this.children,
    this.onBack,
  });

  final String title;
  final String description;
  final List<Widget> children;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        tooltip: 'Kembali',
                        onPressed:
                            onBack ?? () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const _BrandMark(),
                    const SizedBox(height: 24),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      description,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 28),
                    ...children,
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

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Semantics(
        label: 'Ilustrasi buku EquiLearn dengan bintang dan pelangi',
        image: true,
        child: ExcludeSemantics(
          child: Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF3A8C77), Color(0xFF68AF98)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x223A8C77),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: const Center(
              child: Text('📚', style: TextStyle(fontSize: 44)),
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Text('EquiLearn', style: Theme.of(context).textTheme.titleLarge),
      Text(
        'Ayo belajar, bermain, dan bertumbuh!',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    ],
  );
}

class _PrototypeNotice extends StatelessWidget {
  const _PrototypeNotice();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF1C9),
      borderRadius: BorderRadius.circular(14),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline_rounded, color: Color(0xFF795400)),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            'Masuk demo memakai formulir yang bisa dinavigasi dengan pembaca layar. Sesi disimpan di perangkat dan tetap masuk setelah aplikasi dibuka ulang. SSO nyata perlu disambungkan ke penyedia sekolah. Jangan gunakan kata sandi penting di demo ini.',
            style: TextStyle(color: Color(0xFF503B08), fontSize: 13),
          ),
        ),
      ],
    ),
  );
}

class _StatusNotice extends StatelessWidget {
  const _StatusNotice({required this.message, this.isError = false});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isError ? const Color(0xFFFFE7DE) : const Color(0xFFE3F2EA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: isError ? const Color(0xFF842F1C) : const Color(0xFF174638),
          fontSize: 13,
        ),
      ),
    ),
  );
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({required this.user, required this.onLogout, super.key});

  final AuthUser user;
  final VoidCallback onLogout;

  String get _username => user.email.split('@').first;

  Future<void> _copy(BuildContext context, String value, String label) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$label disalin.')));
  }

  Future<void> _showPasswordNotice(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.lock_outline_rounded),
      title: const Text('Ganti kata sandi'),
      content: const Text(
        'Akun ini masih memakai login demo. Kata sandi belum dikelola oleh penyedia akun, jadi fitur ganti sandi aktif setelah login sekolah disambungkan.',
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Mengerti'),
        ),
      ],
    ),
  );

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.logout_rounded),
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu bisa masuk kembali kapan saja.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed == true) onLogout();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Kembali ke dashboard',
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      title: const Text('Profil'),
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: EdgeInsets.all(
              MediaQuery.sizeOf(context).width < 600 ? 16 : 24,
            ),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFE7EFE5),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFD1E0CE)),
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 42,
                      backgroundColor: const Color(0xFF145B50),
                      child: Text(
                        user.fullName.isEmpty
                            ? '?'
                            : user.fullName[0].toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user.fullName,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Profil belajar EquiLearn',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Informasi akun',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              Card(
                color: const Color(0xFFFFFBF4),
                child: Column(
                  children: [
                    _ProfileInfoRow(
                      label: 'Username',
                      value: _username,
                      icon: Icons.person_outline_rounded,
                      onCopy: () => _copy(context, _username, 'Username'),
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    _ProfileInfoRow(
                      label: 'Email untuk masuk',
                      value: user.email,
                      icon: Icons.mail_outline_rounded,
                      onCopy: () => _copy(context, user.email, 'Email'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Card(
                color: const Color(0xFFFFFBF4),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.lock_outline_rounded),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Kata sandi',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                const Text('Tidak ditampilkan demi keamanan'),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          key: const ValueKey('change-password-button'),
                          onPressed: () => _showPasswordNotice(context),
                          icon: const Icon(Icons.key_rounded),
                          label: const Text('Ganti kata sandi'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  key: const ValueKey('logout-button-body'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF9E4937),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _confirmLogout(context),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Keluar dari akun'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({
    required this.label,
    required this.value,
    required this.icon,
    required this.onCopy,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, color: const Color(0xFF145B50)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 3),
              SelectableText(
                value,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Salin $label',
          onPressed: onCopy,
          icon: const Icon(Icons.content_copy_rounded),
        ),
      ],
    ),
  );
}

InputDecoration _inputDecoration({
  required String label,
  required IconData icon,
  String? helperText,
}) => InputDecoration(
  labelText: label,
  helperText: helperText,
  prefixIcon: Icon(icon),
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: Color(0xFFB8C7C1)),
  ),
);

String? _validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Masukkan alamat email.';
  if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
    return 'Periksa format email, contoh: nama@email.com.';
  }
  return null;
}

String? _validatePassword(String? value) {
  if (value == null || value.isEmpty) return 'Masukkan kata sandi.';
  if (value.length < 8) return 'Kata sandi minimal 8 karakter.';
  return null;
}
