import '../models/company.dart';
import '../models/interview.dart';
import '../models/stage.dart';
import '../models/vacancy.dart';
import 'job_repository.dart';

/// Статичні дані замість бекенду. Дати рахуються від [now], щоб заплановані
/// співбесіди залишалися майбутніми в будь-який день запуску.
abstract final class MockData {
  static const List<String> industries = [
    'ІТ-аутсорсинг',
    'ІТ-послуги',
    'Розробка ПЗ',
    'Продуктова розробка',
    'Автомобільне ПЗ',
  ];

  static const List<String> workFormats = ['Офіс', 'Гібридний', 'Віддалений'];

  static JobData seed(DateTime now) {
    DateTime day(int offset, [int hour = 0, int minute = 0]) =>
        DateTime(now.year, now.month, now.day + offset, hour, minute);

    Vacancy vacancy(
      String id,
      String title,
      String company,
      Stage stage, {
      String location = 'Львів',
      String workFormat = 'Гібридний',
      int? applied,
      String salary = '',
      String link = '',
      String notes = '',
    }) => Vacancy(
      id: id,
      title: title,
      company: company,
      stage: stage,
      location: location,
      workFormat: workFormat,
      appliedAt: applied == null ? null : day(-applied),
      salary: salary,
      link: link,
      notes: notes,
      history: {
        Stage.saved: day(-(applied ?? 1) - 2),
        if (applied != null) Stage.applied: day(-applied),
        if (stage != Stage.saved && stage != Stage.applied) stage: day(-1),
      },
    );

    Interview interview(
      String id,
      Vacancy vacancy,
      String title,
      DateTime dateTime,
      String place, [
      Stage stage = Stage.interview,
    ]) => Interview(
      id: id,
      vacancyId: vacancy.id,
      title: title,
      company: vacancy.company,
      position: vacancy.title,
      dateTime: dateTime,
      place: place,
      stage: stage,
    );

    Company company(
      String id,
      String name,
      String city,
      String industry, {
      String website = '',
      String notes = '',
    }) => Company(
      id: id,
      name: name,
      city: city,
      industry: industry,
      website: website,
      notes: notes,
    );

    final List<Vacancy> vacancies = [
      vacancy(
        'v1',
        'Junior Flutter Developer',
        'SoftServe',
        Stage.applied,
        applied: 5,
        salary: '30 000 – 40 000',
        link: 'https://careers.softserveinc.com',
        notes: 'Підготувати портфоліо та пройти тест з Dart до співбесіди',
      ),
      vacancy(
        'v2',
        'Frontend Developer (React)',
        'EPAM',
        Stage.interview,
        location: 'Віддалено',
        workFormat: 'Віддалений',
        applied: 9,
      ),
      vacancy('v3', 'QA Engineer', 'GlobalLogic', Stage.testTask, applied: 12),
      vacancy(
        'v4',
        'Mobile Developer',
        'Ciklum',
        Stage.offer,
        location: 'Київ',
        applied: 19,
      ),
      vacancy(
        'v5',
        'Backend Developer (.NET)',
        'Intellias',
        Stage.rejected,
        location: 'Віддалено',
        workFormat: 'Віддалений',
        applied: 23,
      ),
      vacancy('v6', 'Trainee Software Engineer', 'Lohika', Stage.saved),
    ];

    return JobData(
      vacancies: vacancies,
      companies: [
        company(
          'c1',
          'SoftServe',
          'Львів',
          'ІТ-аутсорсинг',
          website: 'https://www.softserveinc.com',
        ),
        company(
          'c2',
          'EPAM',
          'Київ',
          'ІТ-послуги',
          website: 'https://www.epam.com',
        ),
        company('c3', 'GlobalLogic', 'Львів', 'Розробка ПЗ'),
        company(
          'c4',
          'Ciklum',
          'Київ',
          'Продуктова розробка',
          website: 'https://www.ciklum.com',
          notes: 'Контакт рекрутера: hr@ciklum.com',
        ),
        company('c5', 'Intellias', 'Львів', 'Автомобільне ПЗ'),
        company('c6', 'Lohika', 'Львів', 'Розробка ПЗ'),
      ],
      interviews: [
        interview(
          'i1',
          vacancies[1],
          'HR-співбесіда',
          day(2, 10),
          'Google Meet',
        ),
        interview(
          'i2',
          vacancies[0],
          'Технічна співбесіда',
          day(4, 15, 30),
          'Офіс, Львів',
        ),
        interview(
          'i3',
          vacancies[2],
          'Перевірка тестового завдання',
          day(8, 12),
          'Zoom',
          Stage.testTask,
        ),
        interview(
          'i4',
          vacancies[3],
          'Ознайомча розмова з рекрутером',
          day(-10, 11),
          'Телефон',
          Stage.offer,
        ),
      ],
    );
  }
}
