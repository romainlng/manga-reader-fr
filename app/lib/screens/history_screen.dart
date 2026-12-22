// L'historique des révisions, mois par mois : chaque jour est coloré selon le
// nombre de cartes revues (3 niveaux, voir intensity dans progress.dart).
// Toucher un jour donne son détail.

import 'package:material_ui/material_ui.dart';

import '../progress.dart';
import '../ui/cartoon.dart';

/// Couleurs des niveaux 0 à 3 (0 = rien, transparent).
const intensityColors = [Color(0x00000000), Color(0xFFFFE0D1), Color(0xFFFFB08C), Color(0xFFFF7A45)];

const _months = [
  'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin', //
  'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre',
];

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.byDay, required this.now});

  final Map<DateTime, int> byDay;
  final DateTime now;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late final _today = localDay(widget.now);
  late DateTime _month = DateTime(_today.year, _today.month);
  late DateTime _day = _today; // jour détaillé sous le calendrier

  /// Premier mois consultable : celui de la première révision.
  late final DateTime _first = () {
    final d = widget.byDay.keys.fold(_today, (a, b) => b.isBefore(a) ? b : a);
    return DateTime(d.year, d.month);
  }();

  bool get _hasPrevious => _month.isAfter(_first);
  bool get _hasNext => _month.isBefore(DateTime(_today.year, _today.month));

  void _move(int months) => setState(() {
    _month = DateTime(_month.year, _month.month + months);
    final isCurrent = _month.year == _today.year && _month.month == _today.month;
    _day = isCurrent ? _today : _month;
  });

  String _cards(int n) => n == 0 ? 'aucune carte' : '$n carte${n > 1 ? 's' : ''}';

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    final inMonth = {
      for (final e in widget.byDay.entries)
        if (e.key.year == _month.year && e.key.month == _month.month) e.key: e.value,
    };
    final total = inMonth.values.fold(0, (a, b) => a + b);
    final blanks = _month.weekday - 1; // cases vides avant le 1er (semaine du lundi)
    final length = DateTime(_month.year, _month.month + 1, 0).day;
    final rows = ((blanks + length) / 7).ceil();
    return Scaffold(
      body: Halftone(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              ScreenHeader(
                title: 'Historique',
                color: Pastel.flame,
                leading: [
                  SquareIconButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Retour',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Mois précédent',
                      icon: const Icon(Icons.chevron_left),
                      onPressed: _hasPrevious ? () => _move(-1) : null,
                    ),
                    Expanded(
                      child: Text(
                        '${_months[_month.month - 1]} ${_month.year}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: titleFont,
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                          color: c.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Mois suivant',
                      icon: const Icon(Icons.chevron_right),
                      onPressed: _hasNext ? () => _move(1) : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Glisser le doigt change aussi de mois.
              GestureDetector(
                onHorizontalDragEnd: (d) {
                  final v = d.primaryVelocity ?? 0;
                  if (v > 200 && _hasPrevious) _move(-1);
                  if (v < -200 && _hasNext) _move(1);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: CartoonBox(
                    padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            for (final l in const ['L', 'M', 'M', 'J', 'V', 'S', 'D'])
                              Expanded(
                                child: Text(
                                  l,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: c.mute, fontWeight: FontWeight.w800, fontSize: 12),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        for (var r = 0; r < rows; r++)
                          Row(
                            children: [
                              for (var i = r * 7 - blanks + 1; i <= r * 7 - blanks + 7; i++)
                                Expanded(
                                  child: i < 1 || i > length
                                      ? const SizedBox()
                                      : _DayCell(
                                          day: i,
                                          level: intensity(inMonth[DateTime(_month.year, _month.month, i)] ?? 0),
                                          future: DateTime(_month.year, _month.month, i).isAfter(_today),
                                          today: DateTime(_month.year, _month.month, i) == _today,
                                          selected: DateTime(_month.year, _month.month, i) == _day,
                                          label:
                                              '$i ${_months[_month.month - 1]}, '
                                              '${_cards(inMonth[DateTime(_month.year, _month.month, i)] ?? 0)}',
                                          onTap: () => setState(() => _day = DateTime(_month.year, _month.month, i)),
                                        ),
                                ),
                            ],
                          ),
                        const SizedBox(height: 10),
                        const _Legend(),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                child: CartoonBox(
                  seed: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_day == _today ? 'Aujourd’hui' : '${_day.day} ${_months[_day.month - 1].toLowerCase()}'} : '
                        '${_cards(widget.byDay[_day] ?? 0)}',
                        style: TextStyle(
                          fontFamily: titleFont,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: c.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        total == 0
                            ? 'Aucune révision ce mois-ci.'
                            : 'Sur le mois : ${inMonth.length} jour${inMonth.length > 1 ? 's' : ''} de révision, ${_cards(total)}.',
                        style: TextStyle(color: c.mute, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.level,
    required this.future,
    required this.today,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final int day, level;
  final bool future, today, selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Semantics(
      button: !future,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        customBorder: const CircleBorder(),
        enableFeedback: false,
        onTap: future ? null : onTap,
        child: AspectRatio(
          aspectRatio: 1,
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: CustomPaint(
              painter: SketchPainter(
                shape: SketchShape.ellipse,
                seed: day,
                fill: intensityColors[level],
                // Trait épais : jour choisi. Trait fin : jour travaillé ou aujourd'hui.
                line: selected || level > 0 || today ? c.line : Colors.transparent,
                width: selected ? 2.4 : 1.2,
              ),
              child: Center(
                child: FittedBox(
                  child: Text(
                    '$day',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: today ? FontWeight.w800 : FontWeight.w700,
                      color: level > 0
                          ? Pastel.ink
                          : future
                          ? c.mute.withValues(alpha: 0.4)
                          : c.ink,
                    ),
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

/// Les 3 niveaux, avec leurs seuils.
class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final c = Cartoon.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 14,
      runSpacing: 6,
      children: [
        for (final (level, text) in const [
          (1, 'moins de $mediumDay cartes'),
          (2, '$mediumDay à ${bigDay - 1}'),
          (3, '$bigDay et plus'),
        ])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: intensityColors[level],
                  shape: BoxShape.circle,
                  border: Border.all(color: c.line, width: 1.2),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  text,
                  style: TextStyle(color: c.mute, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
