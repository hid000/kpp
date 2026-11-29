/// Форматування дат українською без сторонніх бібліотек.
const List<String> _monthsShort = [
  'січ', 'лют', 'бер', 'кві', 'тра', 'чер', //
  'лип', 'сер', 'вер', 'жов', 'лис', 'гру',
];

const List<String> monthNames = [
  'Січень', 'Лютий', 'Березень', 'Квітень', 'Травень', 'Червень', //
  'Липень', 'Серпень', 'Вересень', 'Жовтень', 'Листопад', 'Грудень',
];

String _two(int value) => value.toString().padLeft(2, '0');

String formatDate(DateTime date) =>
    '${_two(date.day)}.${_two(date.month)}.${date.year}';

String formatTime(DateTime date) => '${_two(date.hour)}:${_two(date.minute)}';

String monthShort(DateTime date) => _monthsShort[date.month - 1];
