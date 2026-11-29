import '../models/company.dart';
import '../models/interview.dart';
import '../models/vacancy.dart';
import 'mock_data.dart';

/// Усі облікові дані застосунку одним знімком.
class JobData {
  const JobData({
    this.vacancies = const [],
    this.companies = const [],
    this.interviews = const [],
  });

  final List<Vacancy> vacancies;
  final List<Company> companies;
  final List<Interview> interviews;
}

/// Джерело даних. Стан застосунку працює лише з цим інтерфейсом, тож
/// захардкоджені дані можна замінити на Firestore без змін у віджетах.
abstract interface class JobRepository {
  Future<JobData> load();
  Future<void> save(JobData data);
}

/// Дані в пам'яті; [delay] імітує звернення до сервера.
class InMemoryJobRepository implements JobRepository {
  InMemoryJobRepository({JobData? initial, this.delay = Duration.zero})
    : _data = initial ?? MockData.seed(DateTime.now());

  final Duration delay;
  JobData _data;

  @override
  Future<JobData> load() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return _data;
  }

  @override
  Future<void> save(JobData data) async => _data = data;
}
