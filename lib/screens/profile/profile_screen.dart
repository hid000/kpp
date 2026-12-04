import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/app_user.dart';
import '../../core/data/repositories.dart';
import '../../core/services/app_services.dart';
import '../../core/state/profile_view_model.dart';
import '../../core/state/settings_model.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import '../../routes/app_routes.dart';
import 'widgets/photo_picker_dialog.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      // AppServices читається поза create: там не можна підписуватися.
      create: (_) => ProfileViewModel(
        AppServices.of(context),
        context.read<Repositories>().profile,
      ),
      child: Consumer<ProfileViewModel>(
        builder: (context, profile, _) {
          final AppUser? user = profile.user;
          if (user == null) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return _ProfileView(profile: profile, user: user);
        },
      ),
    );
  }
}

class _ProfileView extends StatefulWidget {
  const _ProfileView({required this.profile, required this.user});

  final ProfileViewModel profile;
  final AppUser user;

  @override
  State<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<_ProfileView> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstName = TextEditingController(
    text: widget.user.firstName,
  );
  late final TextEditingController _lastName = TextEditingController(
    text: widget.user.lastName,
  );
  late final TextEditingController _position = TextEditingController(
    text: context.read<SettingsModel>().desiredPosition,
  );

  @override
  void initState() {
    super.initState();
    _loadPosition();
  }

  /// Посада з Firestore має пріоритет над збереженою на пристрої.
  Future<void> _loadPosition() async {
    final SettingsModel settings = context.read<SettingsModel>();
    final String? remote = await widget.profile.loadDesiredPosition();
    if (remote == null || !mounted) return;
    _position.text = remote;
    await settings.setDesiredPosition(remote);
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _position.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    final SettingsModel settings = context.read<SettingsModel>();
    // Бажана посада не входить до Firebase Auth: копія лежить на пристрої,
    // основний запис — у Firestore.
    await settings.setDesiredPosition(_position.text);
    final bool ok = await widget.profile.updateProfile(
      firstName: _firstName.text,
      lastName: _lastName.text,
      desiredPosition: _position.text,
    );
    if (ok && mounted) showInfoSnackBar(context, 'Профіль оновлено');
  }

  Future<void> _changePhoto() async {
    final String? url = await showPhotoPickerDialog(
      context,
      name: widget.user.name,
      currentUrl: widget.user.photoUrl,
    );
    if (url == null || !mounted) return;
    final bool ok = await widget.profile.updatePhoto(url);
    if (ok && mounted) {
      showInfoSnackBar(
        context,
        url.isEmpty ? 'Фото прибрано' : 'Фото оновлено',
      );
    }
  }

  Future<void> _uploadPhoto() async {
    final bool ok = await widget.profile.uploadPhoto();
    if (ok && mounted) showInfoSnackBar(context, 'Фото завантажено');
  }

  Future<void> _logout() async {
    final bool confirmed = await showConfirmDialog(
      context,
      title: 'Вийти з облікового запису?',
      message: 'Щоб продовжити роботу, потрібно буде увійти знову.',
      confirmText: 'Вийти',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final NavigatorState navigator = Navigator.of(context);
    await widget.profile.signOut();
    navigator.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final ProfileViewModel profile = widget.profile;
    final AppUser user = widget.user;
    final bool saving = profile.saving;

    return AppShell(
      selectedIndex: 4,
      title: 'Профіль',
      body: PageBody(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(30),
              child: Wrap(
                spacing: 30,
                runSpacing: 20,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  PhotoAvatar(
                    name: user.name,
                    photoUrl: user.photoUrl,
                    size: 96,
                    filled: true,
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.name, style: text.headlineMedium),
                      const SizedBox(height: 6),
                      Text(user.email, style: text.titleMedium),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          SecondaryButton(
                            text: 'Змінити фото',
                            icon: Icons.photo_camera,
                            onPressed: saving ? null : _changePhoto,
                          ),
                          SecondaryButton(
                            text: 'Завантажити з пристрою',
                            icon: Icons.upload,
                            onPressed: saving ? null : _uploadPhoto,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 30),
          ResponsiveColumns(
            mainFlex: 3,
            sideFlex: 2,
            main: SectionCard(
              title: 'Особисті дані',
              showDivider: false,
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: AppTextField(
                            label: "Ім'я",
                            controller: _firstName,
                            enabled: !saving,
                            validator: (v) => Validators.name(v),
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: AppTextField(
                            label: 'Прізвище',
                            controller: _lastName,
                            enabled: !saving,
                            validator: (v) =>
                                Validators.name(v, field: 'Прізвище'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                    AppTextField(
                      label: 'Електронна пошта',
                      initialValue: user.email,
                      prefixIcon: Icons.email,
                      readOnly: true,
                      helperText: 'Адресу пошти змінити не можна',
                    ),
                    const SizedBox(height: 30),
                    AppTextField(
                      label: 'Бажана посада',
                      controller: _position,
                      enabled: !saving,
                      prefixIcon: Icons.work,
                      helperText: 'Зберігається у вашому профілі',
                    ),
                    if (profile.error != null) ...[
                      const SizedBox(height: 30),
                      ErrorBanner(message: profile.error!),
                    ],
                    const SizedBox(height: 40),
                    Align(
                      alignment: Alignment.centerRight,
                      child: PrimaryButton(
                        text: saving ? 'Зберігаємо…' : 'Зберегти зміни',
                        icon: Icons.check,
                        loading: saving,
                        onPressed: _saveProfile,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            side: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionCard(
                  title: 'Безпека',
                  showDivider: false,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.lock),
                    title: const Text('Пароль'),
                    subtitle: const Text('Змінити пароль входу'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.changePassword),
                  ),
                ),
                const SizedBox(height: 30),
                SectionCard(
                  title: 'Налаштування',
                  showDivider: false,
                  child: Column(
                    children: [
                      Consumer<SettingsModel>(
                        builder: (context, settings, _) => SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          secondary: const Icon(Icons.dark_mode),
                          title: const Text('Темна тема'),
                          value: settings.themeMode == ThemeMode.dark,
                          onChanged: settings.setDarkTheme,
                        ),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.dns),
                        title: const Text('Середовище'),
                        subtitle: Text(
                          AppServices.of(context).config.environment.name,
                        ),
                      ),
                      // Лише для середовища розробки: перевірка звітів Sentry.
                      if (AppServices.of(context).config.enableDebugTools)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.bug_report),
                          title: const Text('Згенерувати тестову помилку'),
                          subtitle: const Text('Перевірка звітів Sentry'),
                          onTap: () => throw StateError(
                            'Тестова помилка для перевірки Sentry (ЛР №4)',
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.centerLeft,
                  child: DangerTextButton(
                    text: 'Вийти з облікового запису',
                    icon: Icons.logout,
                    onPressed: _logout,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
