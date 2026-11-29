import 'stage.dart';

class Vacancy {
  const Vacancy({
    required this.id,
    required this.title,
    required this.company,
    required this.stage,
    this.location = '',
    this.appliedAt,
    this.workFormat = 'Гібридний',
    this.salary = '',
    this.link = '',
    this.notes = '',
    this.history = const {},
    this.deletedAt,
  });

  final String id;
  final String title;
  final String company;
  final Stage stage;
  final String location;
  final DateTime? appliedAt;
  final String workFormat;
  final String salary;
  final String link;
  final String notes;

  /// Коли заявка перейшла на кожен з етапів.
  final Map<Stage, DateTime> history;

  /// Не `null`, якщо вакансію переміщено до Кошика.
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  Vacancy copyWith({
    String? company,
    Stage? stage,
    Map<Stage, DateTime>? history,
    DateTime? Function()? deletedAt,
  }) => Vacancy(
    id: id,
    title: title,
    company: company ?? this.company,
    stage: stage ?? this.stage,
    location: location,
    appliedAt: appliedAt,
    workFormat: workFormat,
    salary: salary,
    link: link,
    notes: notes,
    history: history ?? this.history,
    deletedAt: deletedAt == null ? this.deletedAt : deletedAt(),
  );
}
