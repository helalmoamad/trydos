/// عيّنةُ الملفّ الشخصيّ — منقولةٌ من `DEMO_PROFILE` في
/// `web_design/components/DemoApp/DemoData.tsx`.
///
/// والملفُّ يبدأ **فارغاً عن قصد**: الاسمُ والبريدُ والطولُ والوزنُ نصوصٌ
/// خالية، ولا عنوانَ ولا صورة. فألواحُ XD ترسم الحقلَ الفارغَ بنائبه
/// (placeholder)، وهذا ما يجب أن يراه الأدمن — لا اسماً مخترَعاً يخفي كيف
/// يبدو الحقلُ قبل أن يُملأ.
///
/// والثابتُ فيه ما يرسمه اللوحُ مملوءاً: رقمُ العميل، والهاتف، وأيّامُ
/// العضويّة، ورصيدُ المحفظة، وعددُ الطلبات.
library;

/// جنسُ العميل كما يسمّيه الويب — `DemoGender`.
enum DemoGender { man, women, other }

/// عنوانٌ في دفتر العناوين — `DemoAddress`.
class DemoAddress {
  const DemoAddress({
    required this.id,
    required this.title,
    required this.country,
    required this.area,
    required this.detail,
  });

  final String id;
  final String title;

  /// رمزُ البلد: `tr` · `sy` · `iq` · `lb`.
  final String country;

  /// الشارعُ والحيُّ والمنطقةُ والمحافظة، بترتيب التصميم.
  final List<String> area;

  final String detail;
}

/// قيمُ `DEMO_PROFILE` كما كتبها الويب.
abstract class DemoProfile {
  static const String clientId = '1012-3456';
  static const String phone = '+90 552 800 2000';

  /// فارغٌ في الملفّ — ليظهر نائبُ الحقل كما يرسمه اللوح.
  static const String name = '';
  static const String email = '';
  static const bool emailVerified = false;

  static const DemoGender gender = DemoGender.man;

  /// لا صورةَ — فيُرسم صندوقُ الأحرف أو النائب.
  static const String? photo = null;

  static const String height = '';
  static const String weight = '';
  static const String foot = '';

  static const List<DemoAddress> addresses = <DemoAddress>[];

  /// أيّامٌ منذ إنشاء الحساب.
  static const int clientSince = 23;

  static const int walletUsd = 120;
  static const int orderActions = 1;
}
