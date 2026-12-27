import 'package:flutter/material.dart';

import '../services/auth.dart';
import '../services/store.dart';
import '../theme.dart';
import '../widgets/garden.dart';
import '../widgets/paper.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _busy = false;

  Future<void> _google() async {
    setState(() => _busy = true);
    try {
      final u = await AuthService.signInWithGoogle();
      if (!mounted) return;
      await StoreScope.read(context).signIn(name: u.name, email: u.email, photo: u.photoUrl);
    } on AuthException catch (e) {
      if (mounted && !e.cancelled) _showError(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showError(String msg) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => PaperSheet(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SheetHandle(),
              const Text('Google girişi olmadı', style: GL.heading),
              const SizedBox(height: 8),
              Text(msg, style: const TextStyle(fontSize: 14, height: 1.5, color: GL.muted)),
              const SizedBox(height: 16),
              InkButton(
                label: 'E-posta ile devam et',
                onTap: () {
                  Navigator.pop(ctx);
                  _email();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _email() async {
    final res = await showModalBottomSheet<(String, String)>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _EmailSheet(),
    );
    if (res == null || !mounted) return;
    await StoreScope.read(context).signIn(name: res.$1, email: res.$2);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Scaffold(
      backgroundColor: GL.sage,
      body: LightStatusBar(
        child: Stack(
          children: [
            const Positioned(right: -90, top: -60, child: Rosette(size: 300, turns: .02)),
            const Positioned(left: -80, top: 130, child: Rosette(size: 190, turns: -.04, blue: true)),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 10, 24, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('green life', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
                    Expanded(
                      child: Center(
                        child: FloatY(
                          child: Hero(
                            tag: 'login-plant',
                            child: Image.asset('assets/plants/baris.webp',
                                width: size.width * .85, fit: BoxFit.contain, semanticLabel: 'Çiçek açmış barış çiçeği'),
                          ),
                        ),
                      ),
                    ),
                    Rise(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final line in const ['Bitkin susamadan', 'haberin olsun'])
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(line, style: GL.title.copyWith(fontSize: 38, color: GL.cream)),
                            ),
                          const SizedBox(height: 12),
                          const Text('Fotoğrafını çek, adını öğren. Gerisini takvim hatırlatsın.',
                              style: TextStyle(fontSize: 17, height: 1.35, color: Colors.white)),
                          const SizedBox(height: 22),
                          InkButton(
                            key: const ValueKey('google-login'),
                            label: 'Google ile devam et',
                            busy: _busy,
                            height: 56,
                            color: Colors.white,
                            ink: GL.ink,
                            onTap: _google,
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 56,
                            child: OutlinedButton(
                              key: const ValueKey('email-login'),
                              onPressed: _busy ? null : _email,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Color(0x80FFFFFF), width: 1.5),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                textStyle: const TextStyle(fontFamily: GL.font, fontWeight: FontWeight.w800, fontSize: 17),
                              ),
                              child: const Text('E-posta ile giriş yap'),
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text('Tamamen ücretsiz',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmailSheet extends StatefulWidget {
  const _EmailSheet();

  @override
  State<_EmailSheet> createState() => _EmailSheetState();
}

class _EmailSheetState extends State<_EmailSheet> {
  final _name = TextEditingController();
  final _mail = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _mail.dispose();
    super.dispose();
  }

  void _submit() {
    final n = _name.text.trim();
    final m = _mail.text.trim();
    if (n.isEmpty || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(m)) {
      setState(() => _error = 'Adını ve geçerli bir e-posta adresini yaz.');
      return;
    }
    Navigator.pop(context, (n, m));
  }

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: GL.paperDeep,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: PaperSheet(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SheetHandle(),
              const Text('E-posta ile giriş', style: GL.heading),
              const SizedBox(height: 4),
              const Text('Hesabın şimdilik bu telefonda saklanır.', style: TextStyle(color: GL.muted, fontSize: 13)),
              const SizedBox(height: 16),
              TextField(
                key: const ValueKey('name-field'),
                controller: _name,
                decoration: _dec('Adın'),
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 10),
              TextField(
                key: const ValueKey('mail-field'),
                controller: _mail,
                decoration: _dec('E-posta'),
                keyboardType: TextInputType.emailAddress,
                onSubmitted: (_) => _submit(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: const TextStyle(color: GL.danger, fontSize: 13)),
              ],
              const SizedBox(height: 16),
              InkButton(key: const ValueKey('email-continue'), label: 'Devam et', onTap: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
