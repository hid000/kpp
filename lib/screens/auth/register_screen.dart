import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/app_services.dart';
import '../../core/state/auth_view_model.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import '../../routes/app_routes.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _firstName = TextEditingController();
  final TextEditingController _lastName = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit(AuthViewModel auth) async {
    auth.clear();
    if (!_formKey.currentState!.validate()) return;

    final NavigatorState navigator = Navigator.of(context);
    if (await auth.signUp(
      email: _email.text,
      password: _password.text,
      displayName: '${_firstName.text.trim()} ${_lastName.text.trim()}',
    )) {
      navigator.pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
    }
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
      title: 'Реєстрація',
      subtitle: 'Створіть обліковий запис Job Search',
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AppTextField(
                      label: "Ім'я",
                      controller: _firstName,
                      enabled: !auth.loading,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.givenName],
                      validator: (v) => Validators.name(v),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: AppTextField(
                      label: 'Прізвище',
                      controller: _lastName,
                      enabled: !auth.loading,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.familyName],
                      validator: (v) => Validators.name(v, field: 'Прізвище'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              AppTextField(
                label: 'Електронна пошта',
                controller: _email,
                enabled: !auth.loading,
                prefixIcon: Icons.email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                validator: Validators.email,
              ),
              const SizedBox(height: 30),
              PasswordField(
                controller: _password,
                enabled: !auth.loading,
                helperText: 'Мінімум 8 символів, літери та цифри',
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                validator: Validators.newPassword,
              ),
              const SizedBox(height: 30),
              PasswordField(
                controller: _confirm,
                enabled: !auth.loading,
                label: 'Підтвердіть пароль',
                textInputAction: TextInputAction.done,
                validator: Validators.confirmPassword(() => _password.text),
                onFieldSubmitted: (_) => _submit(auth),
              ),
            ],
          ),
        ),
        if (auth.error != null) ...[
          const SizedBox(height: 24),
          ErrorBanner(message: auth.error!),
        ],
        const SizedBox(height: 40),
        PrimaryButton(
          text: auth.loading ? 'Створюємо…' : 'Створити обліковий запис',
          expanded: true,
          loading: auth.loading,
          onPressed: () => _submit(auth),
        ),
        const SizedBox(height: 16),
        TextLinkRow(
          text: 'Вже маєте обліковий запис?',
          linkText: 'Увійти',
          onTap: () => Navigator.maybePop(context),
        ),
      ],
    );
  }
}
