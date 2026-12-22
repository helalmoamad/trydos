/// قراءةُ حقلٍ من JSON بما لا يتعلّق بنوعه الدقيق.
///
/// `qty: json["qty"]` في حقلٍ `int?` **إسنادٌ ضمنيُّ النوع**: يعمل ما دام
/// الخادمُ يرسل `2`، ويرفع `type 'double' is not a subtype of type 'int?'`
/// يومَ يرسل `2.0`. ولا يُلتقط ذلك الخطأ: هو في `fromJson`، فيُسقط **تحليلَ
/// الردّ كلِّه** لا الحقلَ وحدَه — فتفرغ قائمةُ الطلبات بأكملها لأنّ رقماً
/// واحداً صار عشريّاً على الخادم.
///
/// وقد وقع هذا مرّتين: في `Variation.qty` من قبل، وفي
/// `GetOrderVariationModel.qty` بعده. والسببُ واحد: تغييرٌ في نوع حقلٍ على
/// الخادم لا يُنبّه أحداً هنا، فلا يظهر إلّا على جهاز المستخدم.
///
/// فهذه الدوالُّ تقرأ **القيمة** لا النوع: رقماً كان أو نصّاً يحمل رقماً.
/// وما لا يُقرأ يعود `null` — حقلٌ فارغٌ أهونُ من ردٍّ ساقط.
library;

/// عددٌ صحيحٌ من أيّ شكلٍ يحمل عدداً.
///
/// `2` و`2.0` و`"2"` و`"2.0"` كلُّها 2 — و`int.tryParse('2.0')` وحدَه يعود
/// `null`، فيُقرأ عشريّاً أوّلاً ثمّ يُقتطع.
///
/// والمنطقيُّ عددٌ كذلك: `true` واحدٌ و`false` صفر. فحقولُ الأعلام عندنا
/// أعدادٌ (`is_blocked` و`mute` و`pin`)، وخادمٌ يرسل أحدَها منطقيّاً يوماً
/// كان يُقرأ `null` — أي **«غيرُ محظور» عن محظور**، وهو خطأٌ صامتٌ أسوأُ من
/// الاستثناء.
int? jsonInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is bool) return value ? 1 : 0;
  if (value is num) return value.toInt();
  final String text = value.toString().trim();
  if (text == 'true') return 1;
  if (text == 'false') return 0;
  return double.tryParse(text)?.toInt();
}

/// عددٌ عشريٌّ من أيّ شكلٍ يحمل عدداً.
double? jsonDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString().trim());
}

/// خريطةٌ إن كانت القيمةُ خريطةً، وإلّا `null`.
///
/// فخادمُنا يجعل `data` خريطةً حين يكون فيها شيء، و**قائمةً فارغةً** حين لا
/// يكون (`hasContent: false` ومعها `data: []`). و`Map.from` على قائمةٍ ترفع
/// `type 'List<dynamic>' is not a subtype of type 'Map<dynamic, dynamic>'` —
/// فيسقط تحليلُ ردٍّ **ناجح**.
Map<String, dynamic>? jsonMap(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : null;

/// نصٌّ من أيّ قيمةٍ ليست لاغية.
///
/// فحقلٌ نصّيٌّ يصله رقمٌ يرفع الخطأَ نفسَه في الاتّجاه المعاكس. ويُقرأ
/// الفراغُ غياباً: حقلٌ نصُّه `""` لا يُميَّز عن غيابه في أيّ موضعٍ يستعمله.
String? jsonText(dynamic value) {
  if (value == null) return null;
  final String text = value.toString();
  return text.isEmpty ? null : text;
}
