/// مدخلُ نسخة الديمو — ألواحُ XD بلا باك.
///
/// ```sh
/// flutter run      -t lib/main_demo.dart
/// flutter build apk -t lib/main_demo.dart --release
/// ```
///
/// ومدخلٌ منفصلٌ عن `lib/main.dart` لا رايةٌ داخله: هذه الدالّةُ لا تنادي
/// `configureDependencies()` ولا `dotenv.load()` ولا تبني `HydratedStorage`.
/// فلا `Dio` في الذاكرة، ولا بلوك، ولا رمزَ دخولٍ يُقرأ من التخزين الآمن —
/// **فالطلبُ إلى الخادم ممتنعٌ بالبناء**، لا ممنوعٌ بشرطٍ قد يسهو عنه أحد.
///
/// وما لا يُنادى من هذا المدخل لا يدخل النسخةَ المبنيّة أصلاً: نسخةُ الأدمن
/// لا تحمل طبقةَ الشبكة ولا مفاتيحَها.
///
/// ## وما يُنادى: الترجمة
///
/// `EasyLocalization` **لازمة** وإن كانت ألواحُ XD إنكليزيّةً كلَّها: ودجاتُ
/// التصميم المشتركة تنادي `LocaleKeys.x.tr()` في داخلها، و`tr()` بلا
/// `EasyLocalization` فوقها **تُعيد المفتاحَ نفسَه** — فتظهر الشاشةُ مليئةً
/// بـ`send_photo` و`media_files`. وهي قراءةُ ملفّاتٍ من `assets/languages`
/// لا طلبَ شبكة، فلا تمسّ العقدَ أعلاه.
///
/// ولا تُستعمل `LocalizationService` هنا: لغتُها الأولى من
/// `HelperFunctions.getInitLocale()` وهي تقرأ `PrefsRepository` من `GetIt` —
/// وحاويةُ الحقن لا تُبنى في هذه النسخة. فاللغةُ الإنكليزيّةُ صراحةً، وهي
/// لغةُ الألواح.
library;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:trydos/demo/demo_app.dart';
import 'package:trydos/service/language_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ]);
  await EasyLocalization.ensureInitialized();
  runApp(
    EasyLocalization(
      path: 'assets/languages',
      supportedLocales: supportedLocal,
      startLocale: defaultLocal,
      fallbackLocale: defaultLocal,
      child: const DemoApp(),
    ),
  );
}
