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
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:trydos/demo/demo_app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ]);
  runApp(const DemoApp());
}
