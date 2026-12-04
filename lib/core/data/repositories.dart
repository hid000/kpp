import '../models/attachment.dart';
import '../models/company.dart';
import '../models/interview.dart';
import '../models/user_profile.dart';
import '../models/vacancy.dart';

/// Облікові дані одним набором (для демонстраційного наповнення).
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

/// Репозиторії приховують джерело даних: стан застосунку працює лише з цими
/// інтерфейсами й не залежить від Firestore.
abstract interface class VacancyRepository {
  Future<List<Vacancy>> getVacancies();

  /// Створює документ або замінює наявний із тим самим id.
  Future<void> saveVacancy(Vacancy vacancy);
  Future<void> deleteVacancy(String id);
}

abstract interface class CompanyRepository {
  Future<List<Company>> getCompanies();
  Future<void> saveCompany(Company company);
  Future<void> deleteCompany(String id);
}

abstract interface class InterviewRepository {
  Future<List<Interview>> getInterviews();
  Future<void> saveInterview(Interview interview);
  Future<void> deleteInterview(String id);
}

/// Метадані файлів, прикріплених до вакансії (самі файли — у сховищі).
abstract interface class AttachmentRepository {
  Future<List<Attachment>> getAttachments(String vacancyId);
  Future<void> saveAttachment(String vacancyId, Attachment attachment);
  Future<void> deleteAttachment(String vacancyId, String id);
}

abstract interface class UserProfileRepository {
  /// `null`, якщо документ профілю ще не створено.
  Future<UserProfile?> getProfile();
  Future<void> saveProfile(UserProfile profile);
}

/// Усі репозиторії застосунку.
class Repositories {
  const Repositories({
    required this.vacancies,
    required this.companies,
    required this.interviews,
    required this.attachments,
    required this.profile,
  });

  final VacancyRepository vacancies;
  final CompanyRepository companies;
  final InterviewRepository interviews;
  final AttachmentRepository attachments;
  final UserProfileRepository profile;
}
