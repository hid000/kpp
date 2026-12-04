import '../models/attachment.dart';
import '../models/company.dart';
import '../models/interview.dart';
import '../models/user_profile.dart';
import '../models/vacancy.dart';
import 'mock_data.dart';
import 'repositories.dart';

/// Репозиторії в пам'яті для тестів і демонстрації без Firebase.
/// [delay] імітує звернення до сервера.
class InMemoryRepository
    implements
        VacancyRepository,
        CompanyRepository,
        InterviewRepository,
        AttachmentRepository,
        UserProfileRepository {
  InMemoryRepository({JobData? initial, this.delay = Duration.zero}) {
    final JobData data = initial ?? MockData.seed(DateTime.now());
    _vacancies = {for (final v in data.vacancies) v.id: v};
    _companies = {for (final c in data.companies) c.id: c};
    _interviews = {for (final i in data.interviews) i.id: i};
  }

  final Duration delay;

  /// Якщо задано, кожна операція завершується цією помилкою.
  Object? failWith;

  late final Map<String, Vacancy> _vacancies;
  late final Map<String, Company> _companies;
  late final Map<String, Interview> _interviews;
  final Map<String, Map<String, Attachment>> _attachments = {};
  UserProfile? _profile;

  Repositories get repositories => Repositories(
    vacancies: this,
    companies: this,
    interviews: this,
    attachments: this,
    profile: this,
  );

  Future<T> _run<T>(T Function() action) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (failWith != null) throw failWith!;
    return action();
  }

  @override
  Future<List<Vacancy>> getVacancies() => _run(() => [..._vacancies.values]);

  @override
  Future<void> saveVacancy(Vacancy vacancy) =>
      _run(() => _vacancies[vacancy.id] = vacancy);

  @override
  Future<void> deleteVacancy(String id) => _run(() => _vacancies.remove(id));

  @override
  Future<List<Company>> getCompanies() => _run(() => [..._companies.values]);

  @override
  Future<void> saveCompany(Company company) =>
      _run(() => _companies[company.id] = company);

  @override
  Future<void> deleteCompany(String id) => _run(() => _companies.remove(id));

  @override
  Future<List<Interview>> getInterviews() =>
      _run(() => [..._interviews.values]);

  @override
  Future<void> saveInterview(Interview interview) =>
      _run(() => _interviews[interview.id] = interview);

  @override
  Future<void> deleteInterview(String id) => _run(() => _interviews.remove(id));

  @override
  Future<List<Attachment>> getAttachments(String vacancyId) =>
      _run(() => [...?_attachments[vacancyId]?.values]);

  @override
  Future<void> saveAttachment(String vacancyId, Attachment attachment) =>
      _run(() => (_attachments[vacancyId] ??= {})[attachment.id] = attachment);

  @override
  Future<void> deleteAttachment(String vacancyId, String id) =>
      _run(() => _attachments[vacancyId]?.remove(id));

  @override
  Future<UserProfile?> getProfile() => _run(() => _profile);

  @override
  Future<void> saveProfile(UserProfile profile) =>
      _run(() => _profile = profile);
}
