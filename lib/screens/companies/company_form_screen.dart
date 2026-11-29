import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data/mock_data.dart';
import '../../core/models/company.dart';
import '../../core/state/job_store.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/widgets.dart';

/// Створення компанії ([companyId] == null) або редагування наявної.
class CompanyFormScreen extends StatefulWidget {
  const CompanyFormScreen({super.key, this.companyId});

  final String? companyId;

  @override
  State<CompanyFormScreen> createState() => _CompanyFormScreenState();
}

class _CompanyFormScreenState extends State<CompanyFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final Company? _original = context.read<JobStore>().companyById(
    widget.companyId,
  );

  late final TextEditingController _name = TextEditingController(
    text: _original?.name,
  );
  late final TextEditingController _website = TextEditingController(
    text: _original?.website,
  );
  late final TextEditingController _city = TextEditingController(
    text: _original?.city,
  );
  late final TextEditingController _notes = TextEditingController(
    text: _original?.notes,
  );
  late String _industry = _original?.industry ?? MockData.industries.first;

  @override
  void dispose() {
    _name.dispose();
    _website.dispose();
    _city.dispose();
    _notes.dispose();
    super.dispose();
  }

  /// Назва обов'язкова й унікальна: вакансії посилаються на компанію за нею.
  String? _validateName(String? value) {
    final String name = value?.trim() ?? '';
    if (name.isEmpty) return 'Введіть назву компанії';
    final JobStore store = context.read<JobStore>();
    final bool taken = [...store.companies, ...store.trashedCompanies].any(
      (c) =>
          c.id != _original?.id && c.name.toLowerCase() == name.toLowerCase(),
    );
    return taken ? 'Компанія з такою назвою вже є' : null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final JobStore store = context.read<JobStore>();
    final NavigatorState navigator = Navigator.of(context);
    showInfoSnackBar(context, 'Компанію збережено');
    await store.saveCompany(
      Company(
        id: _original?.id ?? store.newId('c'),
        name: _name.text.trim(),
        city: _city.text.trim(),
        industry: _industry,
        website: _website.text.trim(),
        notes: _notes.text.trim(),
      ),
    );
    navigator.maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      selectedIndex: 2,
      title: _original == null ? 'Нова компанія' : 'Редагування компанії',
      showBack: true,
      body: FormPage(
        formKey: _formKey,
        onSave: _save,
        fields: [
          AppTextField(
            label: 'Назва *',
            controller: _name,
            validator: _validateName,
          ),
          AppTextField(
            label: 'Вебсайт',
            controller: _website,
            prefixIcon: Icons.link,
            keyboardType: TextInputType.url,
            validator: Validators.optionalUrl,
          ),
          AppTextField(label: 'Місто', controller: _city),
          AppDropdownField(
            label: 'Сфера',
            initialValue: _industry,
            items: MockData.industries,
            onChanged: (value) => _industry = value!,
          ),
        ],
        footer: AppTextField(label: 'Нотатки', controller: _notes, maxLines: 4),
      ),
    );
  }
}
