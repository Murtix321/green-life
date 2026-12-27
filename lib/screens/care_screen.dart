import 'package:flutter/material.dart';

import '../models/care.dart';
import '../services/store.dart';
import '../theme.dart';
import '../widgets/page.dart';
import '../widgets/paper.dart';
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
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          PageTitle('Bakım takvimi', note: Season.note() ?? 'Toprağı yokla, sonra sula.'),
          const SizedBox(height: 12),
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
          if (tasks.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 22),
              child: Text('Bu gün için yapılacak bakım yok.', style: GL.note),
            ),
          for (var i = 0; i < tasks.length; i++) _TaskRow(key: ValueKey(tasks[i].id), task: tasks[i]),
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
              color: selected ? GL.green : GL.paperDeep,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Text(shortDay(d), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: selected ? GL.paper : GL.ink)),
                Text('${d.day}',
                    style: TextStyle(fontFamily: GL.serif, fontSize: 19, fontWeight: FontWeight.w700, color: selected ? GL.paper : GL.ink)),
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: has ? GL.brick : Colors.transparent),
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
  const _TaskRow({super.key, required this.task});

  @override
  Widget build(BuildContext context) {
    final t = task;
    final n = AppStore.daysFromToday(t.due);
    // Günü gelmemiş görev işaretlenemez.
    final open = t.done || n <= 0;
    return InkWell(
      onTap: () => Navigator.of(context).push(glRoute(PlantDetailScreen(plantId: t.plant.id))),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: GL.line))),
        child: Row(
          children: [
            SizedBox(
              width: 46,
              child: Column(
                children: [
                  Text('${t.due.day}',
                      style: TextStyle(
                          fontFamily: GL.serif, fontSize: 23, height: 1.1, fontWeight: FontWeight.w700, color: n <= 0 ? GL.brick : GL.ink)),
                  Text(monthName(t.due).substring(0, 3), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Icon(_CareScreenState.icon(t.kind), size: 20, color: t.kind == CareKind.water ? GL.water : GL.greenDark),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.title,
                      style: TextStyle(fontWeight: FontWeight.w800, decoration: t.done ? TextDecoration.lineThrough : null)),
                  Text(t.sub, style: const TextStyle(fontSize: 13, color: GL.muted)),
                ],
              ),
            ),
            if (open)
              CheckCircle(
                key: ValueKey('check-${t.id}'),
                done: t.done,
                label: '${t.title} yapıldı',
                onTap: () => StoreScope.read(context).toggleTask(t),
              ),
          ],
        ),
      ),
    );
  }
}

class _AlarmCard extends StatelessWidget {
  const _AlarmCard();

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return PaperCard(
      fill: GL.paperDeep,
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
