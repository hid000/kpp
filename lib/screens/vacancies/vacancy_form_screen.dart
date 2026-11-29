import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data/mock_data.dart';
import '../../core/models/stage.dart';
import '../../core/models/vacancy.dart';
import '../../core/services/app_services.dart';
import '../../core/state/job_store.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/widgets.dart';

/// Створення вакансії ([vacancyId] == null) або редагування наявної.
class VacancyFormScreen extends StatefulWidget {
  const VacancyFormScreen({super.key, this.vacancyId});

  final String? vacancyId;

  @override
  State<VacancyFormScreen> createState() => _VacancyFormScreenState();
}

class _VacancyFormScreenState extends State<VacancyFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final Vacancy? _original = context.read<JobStore>().vacancyById(
    widget.vacancyId,
  );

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
    final JobStore store = context.read<JobStore>();
    final NavigatorState navigator = Navigator.of(context);
    final AppServices services = AppServices.of(context);
    showInfoSnackBar(context, 'Вакансію збережено');
    await store.saveVacancy(
      Vacancy(
        id: _original?.id ?? store.newId('v'),
        title: _title.text.trim(),
        company: _company!,
        stage: Stage.values.firstWhere((s) => s.label == _stage),
        location: _location.text.trim(),
        appliedAt: _appliedAt,
        workFormat: _format,
        salary: _salary.text.trim(),
        link: _link.text.trim(),
        notes: _notes.text.trim(),
        history: _original?.history ?? const {},
      ),
    );
    await services.analytics.logEvent(
      _original == null ? 'vacancy_created' : 'vacancy_updated',
    );
    navigator.maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final JobStore store = context.watch<JobStore>();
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
