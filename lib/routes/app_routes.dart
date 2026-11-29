import 'package:flutter/material.dart';

import '../core/widgets/auth_gate.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/companies/companies_screen.dart';
import '../screens/companies/company_details_screen.dart';
import '../screens/companies/company_form_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/interviews/interview_details_screen.dart';
import '../screens/interviews/interview_form_screen.dart';
import '../screens/interviews/interviews_screen.dart';
import '../screens/profile/change_password_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/trash/trash_screen.dart';
import '../screens/vacancies/vacancies_screen.dart';
import '../screens/vacancies/vacancy_details_screen.dart';
import '../screens/vacancies/vacancy_form_screen.dart';

/// Аргументи форми співбесіди: редагування [id] або нова для [vacancyId].
typedef InterviewFormArgs = ({String? id, String? vacancyId});

abstract final class AppRoutes {
  static const String login = '/';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';

  static const String home = '/home';
  static const String vacancies = '/vacancies';
  static const String companies = '/companies';
  static const String interviews = '/interviews';
  static const String profile = '/profile';

  // Аргумент — id запису; форма без аргументу створює новий.
  static const String vacancyForm = '/vacancies/edit';
  static const String vacancyDetails = '/vacancies/details';
  static const String companyForm = '/companies/edit';
  static const String companyDetails = '/companies/details';
  static const String interviewForm = '/interviews/edit';
  static const String interviewDetails = '/interviews/details';

  static const String trash = '/trash';
  static const String changePassword = '/profile/change-password';

  /// Розділи бокової навігації, у тому ж порядку, що й у дизайні.
  static const List<String> tabs = [
    home,
    vacancies,
    companies,
    interviews,
    profile,
  ];

  /// Екрани, доступні без входу.
  static const Set<String> _public = {login, register, forgotPassword};

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final Object? args = settings.arguments;
    final String? id = args is String ? args : null;
    final Widget? page = switch (settings.name) {
      // Збережений сеанс одразу відкриває головний екран.
      login => const AuthGate(signedIn: HomeScreen(), signedOut: LoginScreen()),
      register => const RegisterScreen(),
      forgotPassword => const ForgotPasswordScreen(),
      home => const HomeScreen(),
      vacancies => const VacanciesScreen(),
      companies => const CompaniesScreen(),
      interviews => const InterviewsScreen(),
      profile => const ProfileScreen(),
      vacancyForm => VacancyFormScreen(vacancyId: id),
      vacancyDetails => VacancyDetailsScreen(vacancyId: id),
      companyForm => CompanyFormScreen(companyId: id),
      companyDetails => CompanyDetailsScreen(companyId: id),
      interviewForm => InterviewFormScreen(
        args: args as InterviewFormArgs? ?? (id: null, vacancyId: null),
      ),
      interviewDetails => InterviewDetailsScreen(interviewId: id),
      trash => const TrashScreen(),
      changePassword => const ChangePasswordScreen(),
      _ => null,
    };
    if (page == null) return null;

    // Захищені екрани без входу замінюються екраном входу.
    final Widget guarded = _public.contains(settings.name)
        ? page
        : AuthGate(signedIn: page, signedOut: const LoginScreen());

    // Перемикання між розділами навігації відбувається без анімації.
    if (tabs.contains(settings.name)) {
      return PageRouteBuilder(
        settings: settings,
        pageBuilder: (_, _, _) => guarded,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      );
    }
    return MaterialPageRoute(settings: settings, builder: (_) => guarded);
  }
}
