import '../models/company.dart';
import 'save_view_model.dart';

/// Створення ([original] == null) та редагування компанії.
class CompanyEditorViewModel extends SaveViewModel {
  CompanyEditorViewModel(super.store, {String? companyId})
    : original = store.companyById(companyId);

  final Company? original;
  late final String _id = original?.id ?? store.newId('c');

  bool get isNew => original == null;

  /// Назва обов'язкова й унікальна: вакансії посилаються на компанію за нею.
  String? validateName(String? value) {
    final String name = value?.trim() ?? '';
    if (name.isEmpty) return 'Введіть назву компанії';
    final bool taken = [
      ...store.companies,
      ...store.trashedCompanies,
    ].any((c) => c.id != _id && c.name.toLowerCase() == name.toLowerCase());
    return taken ? 'Компанія з такою назвою вже є' : null;
  }

  Future<bool> submit({
    required String name,
    required String city,
    required String industry,
    required String website,
    required String notes,
  }) => run(
    () => store.saveCompany(
      Company(
        id: _id,
        name: name.trim(),
        city: city.trim(),
        industry: industry,
        website: website.trim(),
        notes: notes.trim(),
      ),
    ),
  );
}
