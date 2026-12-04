import 'package:flutter/material.dart';

import 'app_buttons.dart';
import 'app_shell.dart';
import 'feedback_widgets.dart';

/// Спільна розкладка форм створення й редагування: поля у дві колонки на
/// широкому екрані та кнопки «Скасувати» / «Зберегти».
class FormPage extends StatelessWidget {
  const FormPage({
    super.key,
    required this.formKey,
    required this.fields,
    required this.onSave,
    this.footer,
    this.saving = false,
    this.error,
  });

  final GlobalKey<FormState> formKey;
  final List<Widget> fields;

  /// Поле на всю ширину під сіткою (нотатки).
  final Widget? footer;
  final VoidCallback onSave;
  final bool saving;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Form(
              key: formKey,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  const double gap = 40;
                  final double width = constraints.maxWidth >= 700
                      ? (constraints.maxWidth - gap) / 2
                      : constraints.maxWidth;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: gap,
                        runSpacing: 30,
                        children: [
                          for (final field in fields)
                            SizedBox(width: width, child: field),
                        ],
                      ),
                      if (footer != null) ...[
                        const SizedBox(height: 30),
                        footer!,
                      ],
                      if (error != null) ...[
                        const SizedBox(height: 30),
                        ErrorBanner(message: error!),
                      ],
                      const SizedBox(height: 48),
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 20,
                        runSpacing: 12,
                        children: [
                          SecondaryButton(
                            text: 'Скасувати',
                            onPressed: () => Navigator.maybePop(context),
                          ),
                          PrimaryButton(
                            text: saving ? 'Зберігаємо…' : 'Зберегти',
                            icon: Icons.check,
                            loading: saving,
                            onPressed: onSave,
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
