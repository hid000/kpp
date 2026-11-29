import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/app_services.dart';
import '../../core/state/auth_view_model.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import '../../routes/app_routes.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit(AuthViewModel auth) async {
    auth.clear();
    if (!_formKey.currentState!.validate()) return;

    final NavigatorState navigator = Navigator.of(context);
    if (await auth.signIn(_email.text, _password.text)) {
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
      title: 'Вхід',
      subtitle: 'Увійдіть, щоб продовжити пошук роботи',
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                validator: Validators.loginPassword,
                onFieldSubmitted: (_) => _submit(auth),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: auth.loading
                ? null
                : () => Navigator.pushNamed(context, AppRoutes.forgotPassword),
            style: TextButton.styleFrom(
              textStyle: const TextStyle(fontSize: 16),
            ),
            child: const Text('Забули пароль?'),
          ),
        ),
        if (auth.error != null) ...[
          const SizedBox(height: 8),
          ErrorBanner(message: auth.error!),
        ],
        const SizedBox(height: 24),
        PrimaryButton(
          text: auth.loading ? 'Входимо…' : 'Увійти',
          expanded: true,
          loading: auth.loading,
          onPressed: () => _submit(auth),
        ),
        const SizedBox(height: 16),
        TextLinkRow(
          text: 'Немає облікового запису?',
          linkText: 'Зареєструватися',
          onTap: () => Navigator.pushNamed(context, AppRoutes.register),
        ),
      ],
    );
  }
}
