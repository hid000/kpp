import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data/mock_data.dart';
import '../../core/models/stage.dart';
import '../../core/models/vacancy.dart';
import '../../core/services/analytics_service.dart';
import '../../core/services/app_services.dart';
import '../../core/state/job_store.dart';
import '../../core/state/vacancy_editor_view_model.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/widgets.dart';

/// Створення вакансії ([vacancyId] == null) або редагування наявної.
class VacancyFormScreen extends StatelessWidget {
  const VacancyFormScreen({super.key, this.vacancyId});

  final String? vacancyId;

  @override
  Widget build(BuildContext context) {
    final AnalyticsService analytics = AppServices.of(context).analytics;
    return StoreView(
      builder: (context, _) => ChangeNotifierProvider(
        create: (context) => VacancyEditorViewModel(
          context.read<JobStore>(),
          analytics: analytics,
          vacancyId: vacancyId,
        ),
        child: const _VacancyForm(),
      ),
    );
  }
}

class _VacancyForm extends StatefulWidget {
  const _VacancyForm();

  @override
  State<_VacancyForm> createState() => _VacancyFormState();
}

class _VacancyFormState extends State<_VacancyForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final Vacancy? _original = context
      .read<VacancyEditorViewModel>()
      .original;

  late final TextEditingController _title = _controller(_original?.title);
  late final TextEditingController _location = _controller(_original?.location);
  late final TextEditingController _salary = _controller(_original?.salary);
  late final TextEditingController _link = _controller(_original?.link);
  late final TextEditingController _notes = _controller(_original?.notes);
  late final TextEditingController _date = _controller(
    _original?.appliedAt == null ? null : formatDate(_original!.appliedAt!),
  );

  late String? _company = _original?.company;
  late String _stage = (_original?.stage ?? Stage.saved).label;
  late String _format = _original?.workFormat ?? MockData.workFormats[1];
  late DateTime? _appliedAt = _original?.appliedAt;

  TextEditingController _controller(String? text) =>
      TextEditingController(text: text ?? '');

  @override
  void dispose() {
    for (final controller in [
      _title,
      _location,
      _salary,
      _link,
      _notes,
      _date,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _appliedAt ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _appliedAt = picked;
      _date.text = formatDate(picked);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool ok = await context.read<VacancyEditorViewModel>().submit(
      title: _title.text,
      company: _company!,
      stage: Stage.values.firstWhere((s) => s.label == _stage),
      location: _location.text,
      appliedAt: _appliedAt,
      workFormat: _format,
      salary: _salary.text,
      link: _link.text,
      notes: _notes.text,
    );
    if (!ok || !mounted) return;
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Вакансію збережено'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    navigator.maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final JobStore store = context.watch<JobStore>();
    final VacancyEditorViewModel editor = context
        .watch<VacancyEditorViewModel>();
    // Компанія наявної вакансії могла потрапити до Кошика.
    final List<String> companies = {
      for (final c in store.companies) c.name,
      ?_original?.company,
    }.toList();

    return AppShell(
      selectedIndex: 1,
      title: _original == null ? 'Нова вакансія' : 'Редагування вакансії',
      showBack: true,
      body: FormPage(
        formKey: _formKey,
        onSave: _save,
        saving: editor.saving,
        error: editor.error,
        fields: [
          AppTextField(
            label: 'Посада *',
            controller: _title,
            validator: (v) => Validators.required(v, 'Введіть посаду'),
          ),
          AppDropdownField(
            label: 'Компанія *',
            initialValue: _company,
            items: companies,
            onChanged: (value) => _company = value,
            validator: (v) => Validators.required(v, 'Оберіть компанію'),
          ),
          AppDropdownField(
            label: 'Етап розгляду *',
            initialValue: _stage,
            items: [for (final s in Stage.values) s.label],
            onChanged: (value) => _stage = value!,
          ),
          AppTextField(
            label: 'Дата подання',
            controller: _date,
            readOnly: true,
            onTap: _pickDate,
            suffixIcon: const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Icon(Icons.event),
            ),
          ),
          AppTextField(label: 'Локація', controller: _location),
          AppDropdownField(
            label: 'Формат роботи',
            initialValue: _format,
            items: MockData.workFormats,
            onChanged: (value) => _format = value!,
          ),
          AppTextField(label: 'Зарплатна вилка (грн)', controller: _salary),
          AppTextField(
            label: 'Посилання на вакансію',
            controller: _link,
            prefixIcon: Icons.link,
            keyboardType: TextInputType.url,
            validator: Validators.optionalUrl,
          ),
        ],
        footer: AppTextField(label: 'Нотатки', controller: _notes, maxLines: 4),
      ),
    );
  }
}
