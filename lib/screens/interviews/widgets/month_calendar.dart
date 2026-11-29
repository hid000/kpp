import 'package:flutter/material.dart';

import '../../../core/utils/date_format.dart';

/// Календар місяця з позначеними днями співбесід. Вибраний місяць — ефемерний
/// стан самого віджета.
class MonthCalendar extends StatefulWidget {
  const MonthCalendar({super.key, required this.dates});

  /// Дати співбесід.
  final List<DateTime> dates;

  @override
  State<MonthCalendar> createState() => _MonthCalendarState();
}

class _MonthCalendarState extends State<MonthCalendar> {
  static const List<String> _weekdays = [
    'Пн',
    'Вт',
    'Ср',
    'Чт',
    'Пт',
    'Сб',
    'Нд',
  ];

  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _shift(int months) =>
      setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    final DateTime now = DateTime.now();
    final int daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final int leading = _month.weekday - 1;
    final int cells = ((leading + daysInMonth) / 7).ceil() * 7;
    final Set<int> marked = {
      for (final d in widget.dates)
        if (d.year == _month.year && d.month == _month.month) d.day,
    };

    Widget dayCell(int index) {
      final int day = index - leading + 1;
      if (day < 1 || day > daysInMonth) return const SizedBox.shrink();
      final bool isMarked = marked.contains(day);
      final bool isToday =
          day == now.day &&
          _month.month == now.month &&
          _month.year == now.year;
      return Center(
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isMarked ? colors.primary : null,
            border: isToday && !isMarked
                ? Border.all(color: colors.primary, width: 1.5)
                : null,
          ),
          child: Text(
            '$day',
            style: text.titleMedium?.copyWith(
              color: isMarked ? colors.onPrimary : null,
            ),
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 24),
        child: Column(
          children: [
            Row(
              children: [
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${monthNames[_month.month - 1]} ${_month.year}',
                    style: text.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Попередній місяць',
                  onPressed: () => _shift(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                IconButton(
                  tooltip: 'Наступний місяць',
                  onPressed: () => _shift(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            Row(
              children: [
                for (final weekday in _weekdays)
                  Expanded(
                    child: Center(child: Text(weekday, style: text.bodyMedium)),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            for (int week = 0; week < cells ~/ 7; week++)
              SizedBox(
                height: 52,
                child: Row(
                  children: [
                    for (int d = 0; d < 7; d++)
                      Expanded(child: dayCell(week * 7 + d)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
