import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/garden.dart';
import '../widgets/paper.dart';
import 'care_screen.dart';
import 'diagnosis_screen.dart';
import 'home_screen.dart';
import 'light_screen.dart';
import 'scan_screen.dart';

/// Alt menülü iskelet: Defter · Takvim · (Tara) · Teşhis · Işık
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  void _scan() => Navigator.of(context).push(glRoute(const ScanScreen(), fullscreen: true));
  void _go(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    final page = switch (_tab) {
      0 => HomeScreen(onScan: _scan, onOpenCare: () => _go(1)),
      1 => const CareScreen(),
      2 => DiagnosisScreen(onSaved: () => _go(1)),
      _ => const LightScreen(),
    };
    final green = _tab >= 2;
    final background = green ? GL.sage : GL.paperDeep;
    final body = PaperBackground(
      color: background,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 380),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(position: Tween(begin: const Offset(.04, 0), end: Offset.zero).animate(a), child: child),
        ),
        child: KeyedSubtree(key: ValueKey(_tab), child: page),
      ),
    );
    return Scaffold(
      body: LightStatusBar(child: body),
      bottomNavigationBar: ColoredBox(
        color: background,
        child: Container(
          decoration: const BoxDecoration(
            color: GL.paper,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [BoxShadow(color: Color(0x1A142819), blurRadius: 20, offset: Offset(0, -6))],
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 76,
              child: Row(
                children: [
                  _NavItem(icon: Icons.home_outlined, label: 'Bahçem', active: _tab == 0, onTap: () => _go(0)),
                  _NavItem(icon: Icons.calendar_today_rounded, label: 'Takvim', active: _tab == 1, onTap: () => _go(1)),
                  Expanded(
                    child: Center(
                      child: Semantics(
                        button: true,
                        label: 'Bitki tara',
                        child: Tooltip(
                          message: 'Bitki tara',
                          child: Pressable(
                            onTap: _scan,
                            child: Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                color: GL.orange,
                                borderRadius: BorderRadius.circular(22),
                                boxShadow: const [BoxShadow(color: Color(0x59A05A1E), blurRadius: 16, offset: Offset(0, 8))],
                              ),
                              child: const Icon(Icons.photo_camera_outlined, color: GL.ink, size: 28),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  _NavItem(icon: Icons.wb_sunny_outlined, label: 'Işık', active: _tab == 3, onTap: () => _go(3)),
                  _NavItem(icon: Icons.healing_rounded, label: 'Teşhis', active: _tab == 2, onTap: () => _go(2)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _NavItem({required this.icon, required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Center(
          child: Semantics(
            selected: active,
            child: IconButton(
              tooltip: label,
              onPressed: onTap,
              iconSize: 25,
              style: IconButton.styleFrom(
                minimumSize: const Size(52, 52),
                backgroundColor: active ? GL.sage : Colors.transparent,
                foregroundColor: active ? Colors.white : GL.muted,
              ),
              icon: Icon(icon),
            ),
          ),
        ),
      );
}
