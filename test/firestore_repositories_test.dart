import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kpp/core/data/data_failure.dart';
import 'package:kpp/core/data/firestore_repositories.dart';
import 'package:kpp/core/data/mock_data.dart';
import 'package:kpp/core/data/repositories.dart';
import 'package:kpp/core/models/attachment.dart';
import 'package:kpp/core/models/stage.dart';
import 'package:kpp/core/models/user_profile.dart';
import 'package:kpp/core/models/vacancy.dart';
import 'package:kpp/core/state/job_store.dart';

void main() {
  late FakeFirebaseFirestore db;
  late Repositories repositories;
  String? uid;

  setUp(() {
    db = FakeFirebaseFirestore();
    uid = 'uid-1';
    repositories = firestoreRepositories(db, () => uid);
  });

  final Vacancy vacancy = MockData.seed(DateTime(2026, 12, 5)).vacancies.first;

  test('вакансія зберігається у users/{uid}/vacancies і читається', () async {
    await repositories.vacancies.saveVacancy(vacancy);
    final doc = await db.doc('users/uid-1/vacancies/${vacancy.id}').get();
    expect(doc.data()!['stage'], 'applied');

    final Vacancy read = (await repositories.vacancies.getVacancies()).single;
    expect(read.title, vacancy.title);
    expect(read.stage, Stage.applied);
    expect(read.appliedAt, vacancy.appliedAt);
    expect(read.history, vacancy.history);
    expect(read.isDeleted, isFalse);

    await repositories.vacancies.deleteVacancy(vacancy.id);
    expect(await repositories.vacancies.getVacancies(), isEmpty);
  });

  test('кожен користувач бачить лише свої записи', () async {
    await repositories.vacancies.saveVacancy(vacancy);
    uid = 'uid-2';
    expect(await repositories.vacancies.getVacancies(), isEmpty);
  });

  test('без входу репозиторій повертає зрозумілу помилку', () async {
    uid = null;
    await expectLater(
      repositories.companies.getCompanies(),
      throwsA(isA<DataFailure>()),
    );
  });

  test('метадані файлу лежать у підколекції вакансії', () async {
    await repositories.attachments.saveAttachment(
      'v1',
      Attachment(
        id: 'a1',
        name: 'Резюме.pdf',
        url: 'https://example.com/a1.pdf',
        path: 'users/uid-1/vacancies/v1/a1.pdf',
        size: 2048,
        contentType: 'application/pdf',
        uploadedAt: DateTime(2026, 12, 5),
      ),
    );
    expect(
      (await db.collection('users/uid-1/vacancies/v1/attachments').get()).size,
      1,
    );
    expect(
      (await repositories.attachments.getAttachments('v1')).single.name,
      'Резюме.pdf',
    );
  });

  test('профіль зберігається в документі users/{uid}', () async {
    expect(await repositories.profile.getProfile(), isNull);
    await repositories.profile.saveProfile(
      const UserProfile(desiredPosition: 'Flutter Developer'),
    );
    expect(
      (await repositories.profile.getProfile())!.desiredPosition,
      'Flutter Developer',
    );
  });

  test('JobStore наповнює порожній обліковий запис прикладами', () async {
    final JobStore store = JobStore(repositories);
    await store.load();
    expect(store.isEmpty, isTrue);
    expect(await store.importDemoData(), isTrue);

    final JobStore restored = JobStore(repositories);
    await restored.load();
    expect(restored.vacancies, hasLength(6));
    expect(restored.companies, hasLength(6));
    expect(restored.interviews, hasLength(4));
  });
}
