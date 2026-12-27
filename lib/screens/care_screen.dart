import 'package:flutter/material.dart';

import '../models/care.dart';
import '../services/store.dart';
import '../theme.dart';
import '../widgets/garden.dart';
import '../widgets/page.dart';
import '../widgets/paper.dart';
import '../widgets/plant_visual.dart';
import '../widgets/stamps.dart';
import 'plant_detail_screen.dart';

/// Bakım takvimi: hafta şeridi, sulama / nem / gübre / saksı görevleri, damgalar, alarm.
class CareScreen extends StatefulWidget {
  const CareScreen({super.key});

  @override
  State<CareScreen> createState() => _CareScreenState();
}

class _CareScreenState extends State<CareScreen> {
  int _tab = 0;
  DateTime? _day;

  static IconData icon(CareKind k) => switch (k) {
        CareKind.water => Icons.water_drop_rounded,
        CareKind.mist => Icons.grain_rounded,
        CareKind.fertilize => Icons.spa_rounded,
        CareKind.repot => Icons.yard_rounded,
        CareKind.treat => Icons.healing_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final all = store.allTasks;
    final today = DateTime.now();
    final List<CareTask> tasks;
    if (_day != null) {
      tasks = all.where((t) => AppStore.daysFromToday(t.due) == AppStore.daysFromToday(_day!)).toList();
    } else {
      tasks = _tab == 0 ? store.todayTasks : store.upcomingTasks.take(12).toList();
    }
    final open = store.todayTasks.where((t) => !t.done).length;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        ColoredBox(
          color: GL.sage,
          child: Stack(
            children: [
              const Positioned(right: -48, bottom: -36, child: Rosette(size: 176, turns: -.03, blue: true)),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 26),
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Bugünün\nbakım sırası', key: const ValueKey('care-title'), style: GL.title.copyWith(fontSize: 34, color: GL.cream)),
                        const SizedBox(height: 10),
                        Text('${longDate(today)}, ${open == 0 ? 'iş kalmadı' : '$open iş var'}',
                            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
                        if (Season.note() != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4, right: 90),
                            child: Text(Season.note()!, style: const TextStyle(color: Colors.white, fontSize: 14)),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        ColoredBox(
          color: GL.sage,
          child: Container(
            decoration: sheetDecoration(),
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    for (var i = 0; i < 7; i++) _dayChip(DateTime(today.year, today.month, today.day + i), all),
                  ],
                ),
                const SizedBox(height: 14),
                TabStrip(
                  labels: const ['Bugün', 'Yaklaşan'],
                  index: _tab,
                  onChanged: (i) => setState(() {
                    _tab = i;
                    _day = null;
                  }),
                ),
                const SizedBox(height: 6),
                if (tasks.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 22),
                    child: Text('Bu gün için yapılacak bakım yok.', style: GL.note),
                  ),
                for (var i = 0; i < tasks.length; i++) _TaskRow(key: ValueKey(tasks[i].id), task: tasks[i], number: i + 1),
                const SizedBox(height: 14),
                const _TipCard(),
                const SizedBox(height: 22),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 10,
                  children: [
                    const Text('Damgaların', style: GL.heading),
                    Text('${store.streak} gün gecikmesiz', style: GL.note.copyWith(color: GL.brick)),
                  ],
                ),
                const SizedBox(height: 12),
                StampBoard(earned: store.stamps),
                const SizedBox(height: 18),
                const _AlarmCard(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _dayChip(DateTime d, List<CareTask> all) {
    final offset = AppStore.daysFromToday(d);
    final selected = _day == null ? offset == 0 : AppStore.daysFromToday(_day!) == offset;
    final has = all.any((t) => !t.done && AppStore.daysFromToday(t.due) == offset);
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          key: ValueKey('day-$offset'),
          onTap: () => setState(() => _day = offset == 0 ? null : d),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            margin: const EdgeInsets.symmetric(horizontal: 2),
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: BoxDecoration(
              color: selected ? GL.green : GL.paper,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Text(shortDay(d), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: selected ? Colors.white : GL.ink)),
                Text('${d.day}',
                    style: TextStyle(fontFamily: GL.serif, fontSize: 19, fontWeight: FontWeight.w700, color: selected ? Colors.white : GL.ink)),
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: has ? GL.orange : Colors.transparent),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  final CareTask task;
  final int number;
  const _TaskRow({super.key, required this.task, required this.number});

  @override
  Widget build(BuildContext context) {
    final t = task;
    final n = AppStore.daysFromToday(t.due);
    // Günü gelmemiş görev işaretlenemez.
    final open = t.done || n <= 0;
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () => Navigator.of(context).push(glRoute(PlantDetailScreen(plantId: t.plant.id))),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Container(
              width: 80,
              height: 86,
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(color: const Color(0xFFE9ECE6), borderRadius: BorderRadius.circular(22)),
              child: PlantVisual(t.plant, radius: 14),
            ),
            const SizedBox(width: 12),
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: GL.green, shape: BoxShape.circle),
              child: Text('$number', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.title,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, decoration: t.done ? TextDecoration.lineThrough : null)),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(_CareScreenState.icon(t.kind), size: 15, color: t.kind == CareKind.water ? GL.water : GL.greenDark),
                      const SizedBox(width: 4),
                      Expanded(child: Text(t.sub, style: const TextStyle(fontSize: 13, color: GL.muted))),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (open)
              CheckCircle(
                key: ValueKey('check-${t.id}'),
                done: t.done,
                label: '${t.title} yapıldı',
                onTap: () => StoreScope.read(context).toggleTask(t),
              )
            else
              SizedBox(
                width: 50,
                child: Text('${t.due.day}\n${monthName(t.due).substring(0, 3)}',
                    textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, height: 1.2)),
              ),
          ],
        ),
      ),
    );
  }
}

/// "Biliyor muydun?" kartı.
class _TipCard extends StatefulWidget {
  const _TipCard();

  @override
  State<_TipCard> createState() => _TipCardState();
}

class _TipCardState extends State<_TipCard> {
  static const _tips = [
    'Sulamadan önce parmağınla toprağı yokla; üst iki santim kuru olmalı.',
    'Alt tabakta biriken su kökleri çürütebilir; on dakika sonra dök.',
    'Yapraklardaki toz ışığı keser; nemli bezle sil.',
    'Kışın çoğu salon bitkisi daha az su ister.',
  ];
  int _i = DateTime.now().day % _tips.length;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 10, 16),
        decoration: BoxDecoration(color: GL.sage, borderRadius: BorderRadius.circular(28)),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 20,
              backgroundColor: GL.ink,
              foregroundColor: Colors.white,
              child: Text('i', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Biliyor muydun?', style: TextStyle(color: GL.cream, fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(_tips[_i], style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.4)),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Sonraki ipucu',
              onPressed: () => setState(() => _i = (_i + 1) % _tips.length),
              style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: GL.ink),
              icon: const Icon(Icons.arrow_forward_rounded),
            ),
          ],
        ),
      );
}

class _AlarmCard extends StatelessWidget {
  const _AlarmCard();

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return PaperCard(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      child: Row(
        children: [
          const Icon(Icons.alarm_rounded, color: GL.greenDark),
          const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: () async {
                final t = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay(hour: store.alarmHour, minute: store.alarmMinute),
                  helpText: 'Sulama alarmı saati',
                );
                if (t != null) store.setAlarmTime(t.hour, t.minute);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Sulama alarmı', style: TextStyle(fontWeight: FontWeight.w800)),
                    Text('Saat ${store.alarmTimeText} · değiştirmek için dokun', style: const TextStyle(fontSize: 13, color: GL.muted)),
                  ],
                ),
              ),
            ),
          ),
          Switch(key: const ValueKey('alarm-switch'), value: store.alarmOn, onChanged: store.setAlarm),
        ],
      ),
    );
  }
}
