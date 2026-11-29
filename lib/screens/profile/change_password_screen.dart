import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/app_services.dart';
import '../../core/state/auth_view_model.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import '../../routes/app_routes.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _current = TextEditingController();
  final TextEditingController _new = TextEditingController();
  final TextEditingController _confirm = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit(AuthViewModel auth) async {
    auth.clear();
    if (!_formKey.currentState!.validate()) return;

    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    if (await auth.changePassword(_current.text, _new.text)) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Пароль змінено'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      navigator.maybePop();
    }
  }

  /// Для `requires-recent-login`: завершує сеанс і повертає на екран входу.
  Future<void> _signInAgain(AuthViewModel auth) async {
    final NavigatorState navigator = Navigator.of(context);
    await auth.signOut();
    navigator.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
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
    final TextTheme text = Theme.of(context).textTheme;

    return AppShell(
      selectedIndex: 4,
      title: 'Зміна пароля',
      showBack: true,
      body: PageBody(
        children: [
          Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Новий пароль', style: text.titleLarge),
                        const SizedBox(height: 8),
                        Text(
                          'Для підтвердження особи введіть поточний пароль.',
                          style: text.bodyMedium,
                        ),
                        const SizedBox(height: 40),
                        PasswordField(
                          label: 'Поточний пароль',
                          controller: _current,
                          enabled: !auth.loading,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.password],
                          validator: Validators.loginPassword,
                        ),
                        const SizedBox(height: 30),
                        PasswordField(
                          label: 'Новий пароль',
                          controller: _new,
                          enabled: !auth.loading,
                          helperText: 'Мінімум 8 символів, літери та цифри',
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.newPassword],
                          validator: (v) {
                            final String? problem = Validators.newPassword(v);
                            if (problem != null) return problem;
                            return v == _current.text
                                ? 'Новий пароль має відрізнятися від поточного'
                                : null;
                          },
                        ),
                        const SizedBox(height: 30),
                        PasswordField(
                          label: 'Підтвердіть новий пароль',
                          controller: _confirm,
                          enabled: !auth.loading,
                          textInputAction: TextInputAction.done,
                          validator: Validators.confirmPassword(
                            () => _new.text,
                          ),
                          onFieldSubmitted: (_) => _submit(auth),
                        ),
                        if (auth.error != null) ...[
                          const SizedBox(height: 30),
                          ErrorBanner(
                            message: auth.error!,
                            action: auth.needsRelogin
                                ? TextButton(
                                    onPressed: () => _signInAgain(auth),
                                    child: const Text('Увійти знову'),
                                  )
                                : null,
                          ),
                        ],
                        const SizedBox(height: 40),
                        Wrap(
                          alignment: WrapAlignment.end,
                          spacing: 20,
                          runSpacing: 12,
                          children: [
                            SecondaryButton(
                              text: 'Скасувати',
                              onPressed: auth.loading
                                  ? null
                                  : () => Navigator.maybePop(context),
                            ),
                            PrimaryButton(
                              text: auth.loading
                                  ? 'Зберігаємо…'
                                  : 'Змінити пароль',
                              icon: Icons.check,
                              loading: auth.loading,
                              onPressed: () => _submit(auth),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
