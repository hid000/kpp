import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data/mock_data.dart';
import '../../core/models/company.dart';
import '../../core/state/company_editor_view_model.dart';
import '../../core/state/job_store.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/widgets.dart';

/// Створення компанії ([companyId] == null) або редагування наявної.
class CompanyFormScreen extends StatelessWidget {
  const CompanyFormScreen({super.key, this.companyId});

  final String? companyId;

  @override
  Widget build(BuildContext context) => StoreView(
    builder: (context, _) => ChangeNotifierProvider(
      create: (context) => CompanyEditorViewModel(
        context.read<JobStore>(),
        companyId: companyId,
      ),
      child: const _CompanyForm(),
    ),
  );
}

class _CompanyForm extends StatefulWidget {
  const _CompanyForm();

  @override
  State<_CompanyForm> createState() => _CompanyFormState();
}

class _CompanyFormState extends State<_CompanyForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final Company? _original = context
      .read<CompanyEditorViewModel>()
      .original;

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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool ok = await context.read<CompanyEditorViewModel>().submit(
      name: _name.text,
      city: _city.text,
      industry: _industry,
      website: _website.text,
      notes: _notes.text,
    );
    if (!ok || !mounted) return;
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Компанію збережено'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    navigator.maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final CompanyEditorViewModel editor = context
        .watch<CompanyEditorViewModel>();
    return AppShell(
      selectedIndex: 2,
      title: _original == null ? 'Нова компанія' : 'Редагування компанії',
      showBack: true,
      body: FormPage(
        formKey: _formKey,
        onSave: _save,
        saving: editor.saving,
        error: editor.error,
        fields: [
          AppTextField(
            label: 'Назва *',
            controller: _name,
            validator: editor.validateName,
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
