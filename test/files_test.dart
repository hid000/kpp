import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kpp/core/data/data_failure.dart';
import 'package:kpp/core/data/in_memory_repositories.dart';
import 'package:kpp/core/files/file_storage.dart';
import 'package:kpp/core/files/picked_file.dart';
import 'package:kpp/core/services/analytics_service.dart';
import 'package:kpp/core/services/app_services.dart';
import 'package:kpp/core/services/error_reporter.dart';
import 'package:kpp/core/state/attachments_view_model.dart';
import 'package:kpp/core/state/profile_view_model.dart';

import 'fakes/fake_auth_repository.dart';

void main() {
  late InMemoryRepository repository;
  late MemoryFileStorage storage;
  late FakeAuthRepository auth;
  PickedFile? next;

  AppServices services([FileStorage? files]) => AppServices(
    auth: auth,
    analytics: const NoopAnalyticsService(),
    errors: const NoopErrorReporter(),
    files: files ?? storage,
    pickFile: (_) async => next,
    child: const SizedBox(),
  );

  AttachmentsViewModel model([FileStorage? files]) => AttachmentsViewModel(
    repository: repository,
    services: services(files),
    vacancyId: 'v1',
  );

  setUp(() {
    repository = InMemoryRepository();
    storage = MemoryFileStorage();
    auth = FakeAuthRepository(signedIn: true);
    next = PickedFile(name: 'Моє резюме.pdf', bytes: Uint8List(100));
  });

  test('файл потрапляє у сховище, а метадані — в репозиторій', () async {
    final AttachmentsViewModel files = model();
    await files.load();
    expect(await files.pickAndUpload(), isTrue);
    expect(storage.files.keys.single, startsWith('users/uid-1/vacancies/v1/'));
    expect(storage.files.keys.single, endsWith('.pdf'));
    expect(files.items.single.name, 'Моє резюме.pdf');
    expect(await repository.getAttachments('v1'), hasLength(1));

    expect(await files.remove(files.items.single), isTrue);
    expect(storage.files, isEmpty);
    expect(files.items, isEmpty);
  });

  test('скасований вибір нічого не змінює', () async {
    next = null;
    final AttachmentsViewModel files = model();
    expect(await files.pickAndUpload(), isFalse);
    expect(files.error, isNull);
  });

  test('завеликий або недозволений файл відхиляється', () async {
    final AttachmentsViewModel files = model();
    next = PickedFile(
      name: 'big.pdf',
      bytes: Uint8List(FileRules.maxBytes + 1),
    );
    expect(await files.pickAndUpload(), isFalse);
    expect(files.error, contains('5 МБ'));

    next = PickedFile(name: 'virus.exe', bytes: Uint8List(10));
    expect(await files.pickAndUpload(), isFalse);
    expect(files.error, contains('Дозволені'));
    expect(storage.files, isEmpty);
  });

  test('без налаштованого сховища є пояснення', () async {
    final AttachmentsViewModel files = model(const DisabledFileStorage());
    expect(await files.pickAndUpload(), isFalse);
    expect(files.error, contains('SUPABASE_URL'));
  });

  test('якщо метадані не записались, файл прибирається', () async {
    final AttachmentsViewModel files = model();
    repository.failWith = DataFailure.fromCode('permission-denied');
    expect(await files.pickAndUpload(), isFalse);
    expect(storage.files, isEmpty);
  });

  test('фото профілю вантажиться у сховище і стає photoUrl', () async {
    next = PickedFile(name: 'me.png', bytes: Uint8List(10));
    final ProfileViewModel profile = ProfileViewModel(services(), repository);
    expect(await profile.uploadPhoto(), isTrue);
    expect(auth.currentUser!.photoUrl, contains('/avatar/'));
    expect(
      (await repository.getProfile())!.photoUrl,
      auth.currentUser!.photoUrl,
    );
    profile.dispose();
  });
}
