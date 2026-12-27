import 'package:flutter/material.dart';

import '../theme.dart';
import 'paper.dart';

/// Defterin sekme dışı sayfaları (Bitkilerim, Profil): geri düğmesi + içerik.
class SubPage extends StatelessWidget {
  final Widget child;
  const SubPage({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: PaperBackground(
          color: GL.paperDeep,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: InkIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Geri', onTap: () => Navigator.pop(context)),
                  ),
                ),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      );
}

/// Sayfa başlığı ve altında el yazısı not.
class PageTitle extends StatelessWidget {
  final String title;
  final String? note;
  final Widget? trailing;
  final Color color;
  const PageTitle(this.title, {super.key, this.note, this.trailing, this.color = GL.ink});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: GL.title.copyWith(color: color == GL.paper ? GL.cream : color))),
              if (trailing != null) trailing!,
            ],
          ),
          if (note != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(note!, style: GL.note.copyWith(color: color))),
        ],
      );
}

const _months = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
const _days = ['pazartesi', 'salı', 'çarşamba', 'perşembe', 'cuma', 'cumartesi', 'pazar'];
const _short = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

String longDate(DateTime d) => '${d.day} ${_months[d.month - 1]}, ${_days[d.weekday - 1]}';
String shortDay(DateTime d) => _short[d.weekday - 1];
String monthName(DateTime d) => _months[d.month - 1];
