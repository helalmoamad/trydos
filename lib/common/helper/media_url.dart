/// رابطُ العرض لوسائط الستوري والدردشة — تنفيذٌ للقسم ٥ من
/// `media-paths-mobile-app-guide.md` (قرار «لا مضيفَ في المحفوظ»).
///
/// > من الآن لا يحفظ عميلٌ رابطاً كاملاً على خادم. يحفظ **مساراً بلا مضيف**
/// > (`/image/upload/stories/1781.jpg`)، ويُركّب كلُّ عميلٍ المضيفَ الذي هو
/// > مضبوطٌ عليه اليوم.
///
/// فالسجلّاتُ القديمة تحمل رابطاً كاملاً والجديدةُ تحمل مساراً، **والقارئ
/// يقبل الشكلين**. وهذه هي الخطوة الأولى في جدول العمل: تُطلَق وحدَها، ولا
/// تنتظر خادماً — ويجب أن تكون في أيدي الناس **قبل** أن يبدأ الويبُ بحفظ
/// المسارات، وإلّا ظهرت وسائطُه معطوبةً في التطبيق.
///
/// ## ولا تُستعمل هذه لقيم خادم السوق
///
/// لصور الحساب والمنتجات والتقييمات دالّةٌ أخرى:
/// [mediaDisplayUrl] في `lib/core/utils/media_display_url.dart`. وقاعدتُها
/// `Media_S3_Server` **تنتهي بـ`/image/upload`**، فهي تنتظر مساراً فرعيّاً
/// (`rating_orders/uuid.jpg`) أو اسمَ ملفٍّ مجرّداً.
///
/// وتبديلُ إحداهما بالأخرى هو الخطأُ الذي يُحذّر منه الدليلُ بالنصّ: مسارُ
/// ستوري (`/image/upload/stories/1781.jpg`) على تلك القاعدة يُخرج
/// `…/image/upload/image/upload/stories/1781.jpg`. فالفرقُ بين الدالّتين
/// **القاعدة**: هذه مجرّدةٌ وتلك تحمل مجلّد التسليم.
library;

import 'package:flutter_dotenv/flutter_dotenv.dart';

abstract class MediaUrl {
  /// القاعدةُ **المجرّدة**: المضيفُ وحدَه بلا مسارٍ وبلا شرطةٍ في آخره.
  ///
  /// و`MEDIA_SERVER_URL` في `.env` ينتهي بشرطة، والمساراتُ تبدأ بشرطة —
  /// فجمعُهما كما هما يُخرج `//` في منتصف الرابط. وهنا تُقلَّم.
  ///
  /// ولا يصحّ أن تُستعمل هنا `Images_Url` أو `Media_S3_Server`: كلتاهما
  /// تنتهي بـ`/image/upload`، والمساراتُ تبدأ بنوعها (`/image/upload/…`
  /// و`/video/upload/…` و`/chat/file/…`) — فيتكرّر المقطعُ ولا يُحمَّل شيء.
  /// وهي المصيدةُ التي يُحذّر منها القسمُ ٦ بالنصّ.
  static String get base {
    final String raw = dotenv.env['MEDIA_SERVER_URL'] ?? '';
    final Uri? parsed = Uri.tryParse(raw);
    if (parsed == null || !parsed.hasAuthority) {
      // قيمةٌ غيرُ صالحة: نقلّم الشرطَ فحسب، فلا نزيد الطينَ بلّة.
      return _trimSlashes(raw);
    }
    return '${parsed.scheme}://${parsed.authority}';
  }

  static String _trimSlashes(String value) {
    String out = value.trim();
    while (out.endsWith('/')) {
      out = out.substring(0, out.length - 1);
    }
    return out;
  }

  /// مضائفُ الوسائط المعروفة — **للكتابة وحدَها** ([pathOf]).
  ///
  /// فرفعُ الدردشة على خادم الميديا كان يبني رابطَه من ترويسة `Host` إن لم
  /// يُضبط له رابطٌ عامّ، والترويسةُ يضبطها العميل — فقد حُفظت روابطُ تشير
  /// إلى مواقعَ أخرى. فلا يُحوَّل رابطٌ كهذا إلى مسارٍ يُحفظ.
  ///
  /// ولا تُستعمل هذه في [display]: الحجبُ عند القراءة يُخفي ما يُعرض اليوم —
  /// وقد جُرِّب فأخفى.
  ///
  /// وتُقرأ من `.env` فلا تُكرَّر القيمُ في موضعين.
  static final Set<String> hosts = <String>{
    for (final String key in <String>[
      'MEDIA_SERVER_URL',
      'Media_S3_Server',
      'Images_Url',
      'Video_url',
    ])
      ?_hostOf(dotenv.env[key]),
    ..._legacyHosts,
  };

  /// مضائفُ وسائطٍ لم تَعُد تُرفع إليها، وفي السجلّات روابطُ إليها.
  static const Set<String> _legacyHosts = <String>{'res.cloudinary.com'};

  static String? _hostOf(String? value) {
    if (value == null) return null;
    final Uri? parsed = Uri.tryParse(value.trim());
    final String? host = parsed?.host;
    return (host == null || host.isEmpty) ? null : host;
  }

  /// رابطُ العرض.
  ///
  /// **قاعدةٌ واحدةٌ تُضاف، ولا شيءَ يُنقَص:**
  ///
  ///   1. يبدأ بـ`/` → سجلٌّ جديد، فيُركّب على [base]. والاستعلامُ يُحمل معه،
  ///      فـ`?target=story` و`?target=snapshot` يمرّان كما هما.
  ///   2. **ما سواه يُعاد كما هو، بحرفه.**
  ///
  /// والثانيةُ مقصودةٌ قصداً. فالدليلُ يطلب زيادةً عليها — أن يُحجب المضيفُ
  /// المجهولُ وأن تُعدَّ القيمةُ التي لا شكلَ لها مفقودةً — وقد فعلتُ ذلك
  /// فكان خطأً: شكلُ القيم في البيانات الحيّة أوسعُ مِمّا أحصيتُ (منها ما
  /// لا مخطَّطَ له أصلاً، كما ينصّ اختبارُ [mediaDisplayUrl]: `res.cloudinary
  /// .com/…`)، فعادت `null` عن صورٍ كانت تُعرض — فاختفت صورُ المحادثات.
  ///
  /// فالعقدُ الآن صريح: **لا تُعيد هذه الدالّةُ أبداً أقلَّ ممّا كان يُعرض
  /// قبلها.** وما كان يُمرَّر خامّاً يبقى يُمرَّر خامّاً، والفارقُ الوحيدُ
  /// أنّ المسارَ المبدوءَ بشرطةٍ — وهو ما لم يكن يُحمَّل بحالٍ — صار يُحمَّل.
  ///
  /// والحجبُ باقٍ حيث يصحّ: في [pathOf]، أي عند **الكتابة** — فمضيفٌ مجهولٌ
  /// هناك خطأُ رفعٍ لا يُحفظ، ولا يُفقد به شيءٌ معروض.
  static String? display(String? value) {
    final String raw = (value ?? '').trim();
    // لا شيءَ هنا: تُعاد القيمةُ كما جاءت — `null` تبقى `null` والفراغُ
    // فراغاً — فيُعاملها المتّصلُ كما عاملها دائماً.
    if (raw.isEmpty) return value;

    if (_isServerPath(raw)) {
      final String root = base;
      return root.isEmpty ? value : '$root$raw';
    }

    return value;
  }

  /// جذورُ خادم الميديا — القسمُ ٣ من الدليل يُحصيها.
  ///
  /// والمسارُ يُعرَف بجذره لا بشرطته الأولى وحدَها: **فالمسارُ المحلّيُّ على
  /// الجهاز يبدأ بشرطةٍ أيضاً** — `/data/user/0/…` على أندرويد و
  /// `/private/var/…` على iOS. فلو كانت الشرطةُ وحدَها علامةً لصار ملفٌّ
  /// مُنتقًى من المعرض رابطاً إلى خادم الميديا، فلا يُعرض شيءٌ ممّا يُرسَل.
  static const List<String> _serverRoots = <String>[
    '/image/upload/',
    '/video/upload/',
    '/chat/file/',
  ];

  /// أهذه القيمةُ مسارٌ على خادم الميديا؟
  ///
  /// وما لم يُعرَف جذرُه يُعاد بحرفه (انظر [display]) — فجذرٌ جديدٌ لم يُحصَ
  /// هنا يُسلك كما كان يُسلك قبل هذه الدالّة، لا أسوأ. فالتضييقُ يَنقص من
  /// **الزيادة** ولا يَنقص من القائم.
  static bool _isServerPath(String raw) {
    if (!raw.startsWith('/')) return false;
    for (final String root in _serverRoots) {
      if (raw.startsWith(root)) return true;
    }
    return false;
  }

  /// مضيفُ هذا الرابط من [hosts].
  static bool isKnownHost(String url) {
    final String? host = _hostOf(url);
    return host != null && hosts.contains(host);
  }

  /// المسارُ وحدَه من رابطٍ كامل — القسمُ ٧.
  ///
  /// مستعملٌ بعدُ: يُنتظر تأكيدُ الخوادم (الخطوة ٤) و`data.path` لمرفق
  /// الدردشة. وهو هنا كي يكون التحويلُ في موضعٍ واحدٍ متى حان وقتُه.
  ///
  /// يُستعمل في الكتابة متى جهزت الخوادم، وحتّى يُرسل خادمُ الميديا
  /// `data.path` لمرفق الدردشة. ويردّ `null` لمضيفٍ مجهولٍ: فذاك خطأُ رفعٍ
  /// يُبلَّغ، لا قيمةٌ تُحفظ.
  ///
  /// ولا يصحّ هنا استبدالُ نصٍّ ثابت: المضيفُ يأتي بمنفذٍ، وبـ`http` بدل
  /// `https`، ومن نطاقٍ قديم — فيُقرأ الرابطُ قراءةً.
  static String? pathOf(String? value) {
    final String raw = (value ?? '').trim();
    if (raw.isEmpty) return null;
    if (raw.startsWith('/')) return raw;

    final Uri? parsed = Uri.tryParse(raw);
    if (parsed == null || !parsed.hasAuthority) return null;
    if (!hosts.contains(parsed.host)) return null;

    final String path = parsed.path.startsWith('/')
        ? parsed.path
        : '/${parsed.path}';
    return parsed.hasQuery ? '$path?${parsed.query}' : path;
  }
}

/// [MediaUrl.display] في موضع الاستعمال.
///
/// فمواضعُ العرض تقرأ الوسيطةَ في آخر سلسلةٍ طويلة
/// (`state.storiesCollections[i].stories![j].photoPath`)، ولفُّ السلسلة
/// بدالّةٍ يُعيد تشكيلَ خمسة أسطرٍ في كلّ موضع. وبالامتداد يصير التعديلُ
/// كلمةً تُلحَق بالقيمة — وتسقط معه `!` القاسرة: فسجلٌّ لا يُحمَّل يُعيد
/// فراغاً أو `null` كما يُعيده ملفٌّ مفقود، ولا يرفع استثناءً.
extension MediaValueDisplay on String? {
  /// رابطُ العرض، أو `null` لما لا يُحمَّل.
  String? get asMediaUrl => MediaUrl.display(this);

  /// ومثلُه، فراغاً لمن يأخذ `String` غيرَ لاغٍ.
  String get asMediaUrlOrEmpty => MediaUrl.display(this) ?? '';
}
