import 'package:flutter/material.dart';

import '../theme.dart';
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
    final background = switch (_tab) { 1 => GL.paper, 2 => GL.green, _ => GL.kraft };
    return Scaffold(
      body: PaperBackground(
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
      ),
      bottomNavigationBar: ColoredBox(
        color: const Color(0xFF243A28),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 70,
            child: Row(
              children: [
                _NavItem(icon: Icons.menu_book_rounded, label: 'Defter', active: _tab == 0, onTap: () => _go(0)),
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
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: GL.brick,
                              shape: BoxShape.circle,
                              border: Border.all(color: GL.paper, width: 2),
                            ),
                            child: const Icon(Icons.photo_camera_outlined, color: GL.paper, size: 26),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _NavItem(icon: Icons.healing_rounded, label: 'Teşhis', active: _tab == 2, onTap: () => _go(2)),
                _NavItem(icon: Icons.wb_sunny_outlined, label: 'Işık', active: _tab == 3, onTap: () => _go(3)),
              ],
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
  Widget build(BuildContext context) {
    final color = active ? GL.goldLight : GL.paper;
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        excludeSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: 34,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: active ? 1.14 : 1,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                child: Icon(icon, size: 23, color: color),
              ),
              const SizedBox(height: 3),
              Text(label,
                  maxLines: 1,
                  style: TextStyle(fontFamily: GL.serif, fontSize: 12.5, fontWeight: FontWeight.w700, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
