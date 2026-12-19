/// حضورُ الطرف الآخر: «متّصل الآن» أو «آخر ظهور».
///
/// ## لماذا خارجَ الحالة
///
/// الحضورُ **لحظيّ**: قيمتُه تصلح للحظة قراءتها ولا تصلح بعدها. و`ChatState`
/// محفوظةٌ على القرص (`hydrated_bloc`)، فلو سكن فيها لعاد مع فتح التطبيق
/// فأظهرنا «متّصل الآن» عن شخصٍ خرج أمس. فهو هنا في مُبلِّغٍ لا يُخزَّن.
///
/// وكان قبلَ هذا نصّاً **مفرداً** في الحالة (`userConnectedStatuse`): حقلٌ
/// واحدٌ لكلّ الأصدقاء، يكتب حضورُ أحدِهم فوق حضور الآخر. وهنا خريطةٌ بمعرّف
/// الصديق، فتصلح للمحادثة المفتوحة ولصفوف القائمة معاً.
///
/// ## العقد
///
/// الكاتبُ ينشر وقتَه الحاليَّ كلَّ [heartbeat]، والقارئُ يَعُدُّه متّصلاً ما
/// دام آخرُ ظهورٍ أحدثَ من [onlineWindow]. فالنبضةُ **أقصرُ من الحدّ**، وبينهما
/// هامشٌ يحتمل تأخّرَ الشبكة: بلا هذا الهامش يومض المستخدمُ بين «متّصل»
/// و«آخر ظهور» كلَّما تأخّرت نبضة.
library;

import 'package:flutter/foundation.dart';

abstract class ChatPresence {
  /// آخرُ ظهورٍ لكلّ صديق، بالتوقيت العالميّ — معرّفُ المستخدم مفتاحُه.
  ///
  /// والخريطةُ تُستبدل لا تُعدَّل، كي يُنبّه [ValueNotifier] مستمعيه.
  static final ValueNotifier<Map<int, DateTime>> lastSeen =
      ValueNotifier<Map<int, DateTime>>(<int, DateTime>{});

  /// ما دام آخرُ ظهورٍ أحدثَ من هذا، فصاحبُه متّصلٌ الآن.
  static const Duration onlineWindow = Duration(minutes: 5);

  /// كلَّ هذه المدّة يُنشر وقتُنا — أقصرُ من [onlineWindow] بثلاث دقائق.
  static const Duration heartbeat = Duration(minutes: 2);

  /// هل صاحبُ [seen] متّصلٌ الآن؟
  ///
  /// و[now] تُمرَّر في الاختبار. والمستقبلُ يُعَدُّ حضوراً: ساعةُ الطرف الآخر
  /// قد تسبق ساعتَنا بثوانٍ، فلا يصحّ أن يُعَدَّ ذلك غياباً.
  static bool isOnline(DateTime? seen, {DateTime? now}) {
    if (seen == null) return false;
    final DateTime reference = (now ?? DateTime.now().toUtc()).toUtc();
    final Duration since = reference.difference(seen.toUtc());
    return since <= onlineWindow;
  }

  /// آخرُ ظهورٍ لهذا الصديق، أو `null` إن لم يصل عنه شيءٌ بعد.
  static DateTime? of(int? friendId) =>
      friendId == null ? null : lastSeen.value[friendId];

  /// يُثبت آخرَ ظهورٍ لصديق.
  static void remember(int friendId, DateTime seen) {
    final DateTime? known = lastSeen.value[friendId];
    // لا نُنبّه على قيمةٍ لم تتبدّل: `onValue` في Firebase يُعيد إطلاق القيمة
    // نفسِها، وكلُّ إطلاقٍ كان يُعيد بناء الترويسة.
    if (known != null && known.isAtSameMomentAs(seen)) return;
    lastSeen.value = <int, DateTime>{...lastSeen.value, friendId: seen};
  }

  /// يمحو ما حُفظ — عند الخروج من الحساب.
  static void forgetAll() {
    if (lastSeen.value.isEmpty) return;
    lastSeen.value = <int, DateTime>{};
  }

  /// يقرأ ما تحمله عقدةُ الحضور في Firebase.
  ///
  /// والقيمةُ تأتي بشكلين، ولكلٍّ سببُه:
  ///
  ///   * **نصُّ ISO** — ما تكتبه النبضةُ وهي تعمل.
  ///   * **رقمٌ بالمللي ثانية** — ما يكتبه `onDisconnect` بوقت **الخادم** حين
  ///     يسقط الاتّصال فجأةً. فالعميلُ لا يعرف لحظةَ سقوطه، فيترك للخادم أن
  ///     يكتبها. وبلا هذا يبقى آخرُ ظهورٍ على آخر نبضةٍ نجحت، فيُقرأ متّصلاً
  ///     دقائقَ بعد خروجه.
  static DateTime? parse(Object? value) {
    if (value == null) return null;
    if (value is num) {
      final int ms = value.toInt();
      if (ms <= 0) return null;
      return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
    }
    final String text = value.toString().trim();
    if (text.isEmpty || text == 'null') return null;

    // نصٌّ بلا منطقةٍ زمنيّة يقرؤه `DateTime.parse` **محلّيّاً**، فيُزاح
    // بفارق الجهاز عن العالميّ حين يُحوَّل. والعقدُ هنا أنّ المنشورَ عالميٌّ
    // دائماً، فيُقرأ كذلك: جهازان في منطقتين مختلفتين يجب أن يقرآ القيمةَ
    // نفسَها لحظةً واحدة.
    final bool hasZone =
        text.endsWith('Z') ||
        text.endsWith('z') ||
        RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(text);
    return DateTime.tryParse(hasZone ? text : '${text}Z')?.toUtc();
  }
}
