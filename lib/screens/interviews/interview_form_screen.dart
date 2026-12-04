import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/interview.dart';
import '../../core/models/vacancy.dart';
import '../../core/state/interview_editor_view_model.dart';
import '../../core/state/job_store.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/widgets.dart';
import '../../routes/app_routes.dart';

/// Планування нової співбесіди або редагування наявної.
class InterviewFormScreen extends StatelessWidget {
  const InterviewFormScreen({super.key, required this.args});

  final InterviewFormArgs args;

  @override
  Widget build(BuildContext context) => StoreView(
    builder: (context, _) => ChangeNotifierProvider(
      create: (context) => InterviewEditorViewModel(
        context.read<JobStore>(),
        interviewId: args.id,
      ),
      child: _InterviewForm(args: args),
    ),
  );
}

class _InterviewForm extends StatefulWidget {
  const _InterviewForm({required this.args});

  final InterviewFormArgs args;

  @override
  State<_InterviewForm> createState() => _InterviewFormState();
}

class _InterviewFormState extends State<_InterviewForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final Interview? _original = context
      .read<InterviewEditorViewModel>()
      .original;

  late String? _vacancyId = _original?.vacancyId ?? widget.args.vacancyId;
  late DateTime? _date = _original?.dateTime;
  late TimeOfDay? _time = _original == null
      ? null
      : TimeOfDay.fromDateTime(_original.dateTime);

  late final TextEditingController _title = TextEditingController(
    text: _original?.title,
  );
  late final TextEditingController _place = TextEditingController(
    text: _original?.place,
  );
  late final TextEditingController _dateText = TextEditingController(
    text: _date == null ? '' : formatDate(_date!),
  );
  late final TextEditingController _timeText = TextEditingController(
    text: _original?.time ?? '',
  );

  @override
  void dispose() {
    _title.dispose();
    _place.dispose();
    _dateText.dispose();
    _timeText.dispose();
    super.dispose();
  }

  static String _label(Vacancy v) => '${v.title} · ${v.company}';

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = picked;
      _dateText.text = formatDate(picked);
    });
  }

  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 12, minute: 0),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _time = picked;
      _timeText.text = formatTime(
        DateTime(0, 1, 1, picked.hour, picked.minute),
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool ok = await context.read<InterviewEditorViewModel>().submit(
      vacancyId: _vacancyId!,
      title: _title.text,
      dateTime: DateTime(
        _date!.year,
        _date!.month,
        _date!.day,
        _time!.hour,
        _time!.minute,
      ),
      place: _place.text,
    );
    if (!ok || !mounted) return;
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Співбесіду збережено'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    navigator.maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final JobStore store = context.watch<JobStore>();
    final InterviewEditorViewModel editor = context
        .watch<InterviewEditorViewModel>();
    final Map<String, String> vacancies = {
      for (final v in store.vacancies) _label(v): v.id,
    };
    final Vacancy? selected = store.vacancyById(_vacancyId);

    return AppShell(
      selectedIndex: 3,
      title: _original == null ? 'Нова співбесіда' : 'Редагування співбесіди',
      showBack: true,
      body: FormPage(
        formKey: _formKey,
        onSave: _save,
        saving: editor.saving,
        error: editor.error,
        fields: [
          AppDropdownField(
            label: 'Вакансія *',
            initialValue: selected == null ? null : _label(selected),
            items: vacancies.keys.toList(),
            onChanged: (value) => _vacancyId = vacancies[value],
            validator: (v) => Validators.required(v, 'Оберіть вакансію'),
          ),
          AppTextField(
            label: 'Назва *',
            controller: _title,
            validator: (v) => Validators.required(v, 'Введіть назву'),
          ),
          AppTextField(
            label: 'Дата *',
            controller: _dateText,
            readOnly: true,
            onTap: _pickDate,
            suffixIcon: const Icon(Icons.event),
            validator: (v) => Validators.required(v, 'Оберіть дату'),
          ),
          AppTextField(
            label: 'Час *',
            controller: _timeText,
            readOnly: true,
            onTap: _pickTime,
            suffixIcon: const Icon(Icons.schedule),
            validator: (v) => Validators.required(v, 'Оберіть час'),
          ),
          AppTextField(label: 'Місце або посилання', controller: _place),
        ],
      ),
    );
  }
}
