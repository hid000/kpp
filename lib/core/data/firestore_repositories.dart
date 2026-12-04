import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/attachment.dart';
import '../models/company.dart';
import '../models/interview.dart';
import '../models/user_profile.dart';
import '../models/vacancy.dart';
import 'data_failure.dart';
import 'firestore_mappers.dart';
import 'repositories.dart';

/// Спільна основа репозиторіїв Cloud Firestore. Дані кожного користувача
/// лежать у `users/{uid}/...`.
abstract class _FirestoreBase {
  _FirestoreBase(this._db, this._uid);

  final FirebaseFirestore _db;
  final String? Function() _uid;

  static const Duration _timeout = Duration(seconds: 15);

  DocumentReference<Map<String, dynamic>> get userDocument {
    final String? uid = _uid();
    if (uid == null) throw DataFailure.fromCode('unauthenticated');
    return _db.collection('users').doc(uid);
  }

  /// Виконує запит і перетворює [FirebaseException] на [DataFailure].
  Future<T> guard<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(
        _timeout,
        onTimeout: () => throw DataFailure.fromCode('unavailable'),
      );
    } on FirebaseException catch (e) {
      throw DataFailure.fromCode(e.code);
    }
  }

  Future<List<T>> readAll<T>(
    CollectionReference<Map<String, dynamic>> Function() collection,
    T Function(String id, Map<String, dynamic> data) fromMap,
  ) => guard(() async {
    final QuerySnapshot<Map<String, dynamic>> snapshot = await collection()
        .get();
    return [for (final doc in snapshot.docs) fromMap(doc.id, doc.data())];
  });
}

class FirestoreVacancyRepository extends _FirestoreBase
    implements VacancyRepository {
  FirestoreVacancyRepository(super.db, super.uid);

  CollectionReference<Map<String, dynamic>> get _collection =>
      userDocument.collection('vacancies');

  @override
  Future<List<Vacancy>> getVacancies() =>
      readAll(() => _collection, vacancyFromMap);

  @override
  Future<void> saveVacancy(Vacancy vacancy) =>
      guard(() => _collection.doc(vacancy.id).set(vacancyToMap(vacancy)));

  @override
  Future<void> deleteVacancy(String id) =>
      guard(() => _collection.doc(id).delete());
}

class FirestoreCompanyRepository extends _FirestoreBase
    implements CompanyRepository {
  FirestoreCompanyRepository(super.db, super.uid);

  CollectionReference<Map<String, dynamic>> get _collection =>
      userDocument.collection('companies');

  @override
  Future<List<Company>> getCompanies() =>
      readAll(() => _collection, companyFromMap);

  @override
  Future<void> saveCompany(Company company) =>
      guard(() => _collection.doc(company.id).set(companyToMap(company)));

  @override
  Future<void> deleteCompany(String id) =>
      guard(() => _collection.doc(id).delete());
}

class FirestoreInterviewRepository extends _FirestoreBase
    implements InterviewRepository {
  FirestoreInterviewRepository(super.db, super.uid);

  CollectionReference<Map<String, dynamic>> get _collection =>
      userDocument.collection('interviews');

  @override
  Future<List<Interview>> getInterviews() =>
      readAll(() => _collection, interviewFromMap);

  @override
  Future<void> saveInterview(Interview interview) =>
      guard(() => _collection.doc(interview.id).set(interviewToMap(interview)));

  @override
  Future<void> deleteInterview(String id) =>
      guard(() => _collection.doc(id).delete());
}

/// Підколекція `users/{uid}/vacancies/{vacancyId}/attachments`.
class FirestoreAttachmentRepository extends _FirestoreBase
    implements AttachmentRepository {
  FirestoreAttachmentRepository(super.db, super.uid);

  CollectionReference<Map<String, dynamic>> _collection(String vacancyId) =>
      userDocument
          .collection('vacancies')
          .doc(vacancyId)
          .collection('attachments');

  @override
  Future<List<Attachment>> getAttachments(String vacancyId) =>
      readAll(() => _collection(vacancyId), attachmentFromMap);

  @override
  Future<void> saveAttachment(String vacancyId, Attachment attachment) => guard(
    () => _collection(
      vacancyId,
    ).doc(attachment.id).set(attachmentToMap(attachment)),
  );

  @override
  Future<void> deleteAttachment(String vacancyId, String id) =>
      guard(() => _collection(vacancyId).doc(id).delete());
}

/// Документ профілю `users/{uid}`.
class FirestoreUserProfileRepository extends _FirestoreBase
    implements UserProfileRepository {
  FirestoreUserProfileRepository(super.db, super.uid);

  @override
  Future<UserProfile?> getProfile() => guard(() async {
    final Map<String, dynamic>? data = (await userDocument.get()).data();
    return data == null ? null : profileFromMap(data);
  });

  @override
  Future<void> saveProfile(UserProfile profile) =>
      guard(() => userDocument.set(profileToMap(profile)));
}

Repositories firestoreRepositories(
  FirebaseFirestore db,
  String? Function() uid,
) => Repositories(
  vacancies: FirestoreVacancyRepository(db, uid),
  companies: FirestoreCompanyRepository(db, uid),
  interviews: FirestoreInterviewRepository(db, uid),
  attachments: FirestoreAttachmentRepository(db, uid),
  profile: FirestoreUserProfileRepository(db, uid),
);
