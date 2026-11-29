import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/app_services.dart';
import '../../core/state/auth_view_model.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit(AuthViewModel auth) async {
    auth.clear();
    if (!_formKey.currentState!.validate()) return;
    await auth.sendPasswordReset(_email.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AuthViewModel(AppServices.of(context)),
      child: Consumer<AuthViewModel>(
        builder: (context, auth, _) => _form(context, auth),
      ),
    );
  }

  Widget _form(BuildContext context, AuthViewModel auth) {
    return AuthLayout(
      title: 'Відновлення пароля',
      subtitle: 'Вкажіть пошту — ми надішлемо посилання для скидання пароля.',
      top: Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(Icons.arrow_back),
          label: const Text('Назад до входу'),
          style: TextButton.styleFrom(
            textStyle: const TextStyle(fontSize: 16),
            padding: EdgeInsets.zero,
          ),
        ),
      ),
      children: [
        Form(
          key: _formKey,
          child: AppTextField(
            label: 'Електронна пошта',
            controller: _email,
            enabled: !auth.loading,
            prefixIcon: Icons.email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            validator: Validators.email,
            onFieldSubmitted: (_) => _submit(auth),
          ),
        ),
        const SizedBox(height: 30),
        PrimaryButton(
          text: auth.loading ? 'Надсилаємо…' : 'Надіслати посилання',
          expanded: true,
          loading: auth.loading,
          onPressed: () => _submit(auth),
        ),
        if (auth.error != null) ...[
          const SizedBox(height: 24),
          ErrorBanner(message: auth.error!),
        ],
        if (auth.resetSentTo != null) ...[
          const SizedBox(height: 40),
          SuccessBanner(
            title: 'Лист надіслано на ${auth.resetSentTo}.',
            message: 'Перевірте теку «Вхідні» або «Спам».',
          ),
        ],
      ],
    );
  }
}
