import 'package:flutter/foundation.dart';

import '../models/stage.dart';
import '../models/vacancy.dart';

enum VacancySort {
  newest('Спочатку нові'),
  title('За посадою'),
  company('За компанією');

  const VacancySort(this.label);

  final String label;
}

/// Пошук і фільтр списку вакансій; зберігаються, поки застосунок відкритий.
class VacancyFilter extends ChangeNotifier {
  String _query = '';
  Stage? _stage;

  String get query => _query;

  /// `null` — фільтр «Усі».
  Stage? get stage => _stage;

  set query(String value) {
    _query = value;
    notifyListeners();
  }

  set stage(Stage? value) {
    _stage = value;
    notifyListeners();
  }

  List<Vacancy> apply(List<Vacancy> source, VacancySort sort) {
    final String needle = _query.trim().toLowerCase();
    final List<Vacancy> result = [
      for (final v in source)
        if ((_stage == null || v.stage == _stage) &&
            (v.title.toLowerCase().contains(needle) ||
                v.company.toLowerCase().contains(needle)))
          v,
    ];
    int byText(String a, String b) =>
        a.toLowerCase().compareTo(b.toLowerCase());
    final DateTime never = DateTime(0);
    result.sort(
      (a, b) => switch (sort) {
        VacancySort.newest => (b.appliedAt ?? never).compareTo(
          a.appliedAt ?? never,
        ),
        VacancySort.title => byText(a.title, b.title),
        VacancySort.company => byText(a.company, b.company),
      },
    );
    return result;
  }
}
