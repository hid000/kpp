# Job Search — трекер пошуку роботи

Flutter-застосунок з дисципліни «Кросплатформне програмування».

- **ЛР №3** — структура застосунку та екрани за дизайном із Figma без бізнес-логіки.
- **ЛР №4** — автентифікація через Firebase Auth (реєстрація, вхід, відновлення та зміна пароля,
  профіль), валідація форм, аналітика Firebase Analytics, звіти про помилки через Sentry
  (Firebase Crashlytics не підтримує Web).
- **ЛР №5** — керування станом (Provider), повний перегляд, створення, редагування й видалення
  вакансій, компаній і співбесід, пошук, фільтри та сортування, Кошик, збереження налаштувань
  у SharedPreferences.
- **ЛР №6** — дані користувача в Cloud Firestore з правилами доступу, файли (резюме, листи,
  фото профілю) у Supabase Storage.
- **ЛР №7** — середовища dev і prod та CI/CD у GitHub Actions з розгортанням у Firebase Hosting.

## Екрани

- **Авторизація:** вхід, реєстрація, відновлення пароля через email.
- **Головний екран:** статистика, найближчі співбесіди, останні вакансії, воронка заявок.
- **Профіль:** особисті дані, зміна пароля, перемикач темної теми, вихід.
- **Вакансії:** список із пошуком, фільтром і сортуванням, форма, сторінка вакансії з етапами.
- **Компанії:** сітка карток, сторінка компанії, форма.
- **Співбесіди:** вкладки «Заплановані» й «Минулі», календар, сторінка та форма співбесіди.
- **Кошик:** відновлення або остаточне видалення вакансій і компаній.

Інтерфейс адаптивний: на широкому екрані бокова навігація, на телефоні нижня.

## Структура

```
lib/
├── main.dart                 точка входу
├── firebase_options.dart     конфігурація Firebase (генерує flutterfire configure)
├── app.dart                  MaterialApp, теми, маршрути
├── routes/app_routes.dart    іменовані маршрути
├── theme/                    кольори, світла й темна теми
├── core/
│   ├── auth/                 AuthRepository (Firebase Auth), AppUser, AuthFailure
│   ├── services/             аналітика, звіти про помилки, AppServices
│   ├── utils/validators.dart правила валідації полів форм
│   ├── data/                 репозиторії (Firestore, у пам'яті) і демонстраційні дані
│   ├── files/                хмарне файлове сховище (Supabase) і вибір файлів
│   ├── state/                JobStore та інші моделі ChangeNotifier (Provider)
│   ├── storage/              налаштування у SharedPreferences
│   ├── models/               Vacancy, Company, Interview, Stage
│   └── widgets/              віджети, що перевикористовуються
└── screens/
    ├── auth/                 вхід, реєстрація, відновлення пароля
    ├── home/                 головний екран
    ├── vacancies/            список, форма, деталі вакансії
    ├── companies/            компанії
    ├── interviews/           співбесіди
    ├── trash/                Кошик
    └── profile/              профіль і зміна пароля
```

## Налаштування Firebase

`lib/firebase_options.dart` — заготовка з фіктивними значеннями. Щоб підключити власний проєкт:

```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --platforms=web   # перезапише lib/firebase_options.dart
```

У консолі Firebase: **Authentication → Sign-in method → Email/Password → Enable**;
**Analytics** вмикається разом із Google Analytics для проєкту.

## Cloud Firestore

1. Консоль Firebase → **Firestore Database → Create database** (режим Production).
2. Вкладка **Rules**: вставити вміст `firestore.rules` і натиснути **Publish**.

Структура: `users/{uid}` і підколекції `vacancies` (з `attachments`), `companies`, `interviews`.

## Supabase Storage

1. Створити проєкт на supabase.com.
2. **SQL Editor**: виконати `supabase/policies.sql` (створює bucket `job-files` і політики).
3. Скопіювати `env.example.json` у `env.json` і вписати Project URL та publishable/anon ключ.
   `env.json` не комітиться. Ключ `service_role` / `secret` у застосунок вставляти не можна.

## Середовища

| Параметр | `.env.dev` | `.env.prod` |
|---|---|---|
| `APP_ENV` | development | production |
| `APP_NAME` | Job Search Dev | Job Search |
| `ENABLE_LOGGING` | true | false |
| `ENABLE_DEBUG_TOOLS` | true | false |

Ці файли не містять секретів і зберігаються в репозиторії. Ключі сервісів — окремо, в `env.json`.
Без файлу середовища застосунок збирається як production.

## Запуск

```bash
flutter pub get
flutter run -d chrome --web-port=5000 --dart-define-from-file=.env.dev --dart-define-from-file=env.json
flutter run -d chrome --web-port=5000 --release --dart-define-from-file=.env.prod --dart-define-from-file=env.json
flutter build web --release --dart-define-from-file=.env.prod --dart-define-from-file=env.json
flutter test
```

Без ключів Supabase застосунок працює, але завантаження файлів вимкнене. Без `SENTRY_DSN`
відправлення звітів про помилки вимкнено.

## CI/CD

`.github/workflows/ci-cd.yml`: аналіз і тести → збірка dev і prod (артефакти `web-dev`, `web-prod`)
→ розгортання у Firebase Hosting (prod — https://kpp-lab-711a4.web.app, dev — preview-канал `dev`).

Налаштування репозиторію GitHub (**Settings → Secrets and variables → Actions**):

- Secret `FIREBASE_SERVICE_ACCOUNT_KPP_LAB_711A4` — ключ сервісного акаунта (обов'язковий для розгортання).
- Variables `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SENTRY_DSN` — необов'язкові.
