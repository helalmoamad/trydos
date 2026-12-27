import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/widgets.dart';
// `ImageEditor` ليس ضمن ما يُصدّره `simple_image_cropper.dart`، لكنّه تحت
// `lib/` لا `lib/src/` — فهو مُتاحٌ بمسارِه، ولا يحتاج تفريعَ الحزمة.
import 'package:simple_image_cropper/image_preview/image_editor.dart';
import 'package:simple_image_cropper/simple_image_cropper.dart';

import 'package:trydos/common/helper/dev_log.dart';

/// العلامتان على زاويتَي مستطيلِ القصّ تستجيبان للضغط.
///
/// ## ما المشكلة
///
/// الحزمةُ ترسم علامتين: `Icons.clear` (✕) أعلى اليسار لمسحِ التحديد، و
/// `Icons.sync` (سهمان حلقيّان) أسفل اليمين لتغييرِ الحجم. ولا تستجيب
/// واحدةٌ منهما **للضغط**:
///
/// فمستشعرُ الحزمةِ فيه `onPan*` وحدَها، و`PanGestureRecognizer` لا يُطلق
/// `onPanDown` إلّا حين **يفوز بالحلبة** — وضغطةٌ بلا حركةٍ قد لا تبلغ ذلك.
/// فتُضغط العلامةُ ولا يصل الحزمةَ شيء: لا مسحٌ، ولا دخولٌ في وضع
/// `resizing`.
///
/// > وهذا ما أخطأتُ فيه أوّلَ مرّة: بنيتُ المبادلةَ على أنّ الضغطةَ **قد**
/// > أدخلت الحزمةَ في `resizing`. فإن لم تدخل، بقي الوضعُ
/// > `boudingRectReady` — وهو فرعٌ لا يفعل شيئاً في `onPanUpdate`. فكان
/// > نداءُ التحديثِ يذهب هباءً، وبدا الزرُّ ميّتاً كما كان.
///
/// ## وما العلاج
///
/// لا نفترض شيئاً عن وضعِ الحزمة: **ننادي `onPanDown` بأنفسِنا** بموضعِ
/// الضغطةِ نفسِه. فإن كانت على ✕ مسحت الحزمةُ التحديد، وإن كانت على مقبضِ
/// الحجمِ دخلت في `resizing` — ثمّ نُتبعها بتحديثٍ محسوبٍ ونهاية. وإن كانت
/// الحزمةُ قد دخلت `resizing` أصلاً فنداؤنا لا يفعل شيئاً، فالنتيجةُ واحدةٌ
/// في الحالين.
///
/// والضغطةُ على مقبضِ الحجمِ تُبادل الطولَ بالعرض — أقربُ ما تَعِد به
/// أيقونتُه؛ والسحبُ يبقى كما هو يُغيّر الحجمَ حرّاً.
///
/// ## حدودُه
///
/// `SimpleImageCropperState.imageEditor` مكشوف، ومعه `region` و`scaleRatio`
/// و`imgOffset` و`globalToLocalPt` ومُدخلاتُ السحبِ الثلاثة. فلا نلمس شيئاً
/// خاصّاً بالحزمة ولا نُفرّعها.
///
/// > **وشرطٌ على من يستعمله:** `SimpleImageCropper.width` و`.height` يجب أن
/// > يكونا **قياسَ صندوقِه الفعليّ**. فالحزمةُ تبني تحويلَ إحداثيّاتِها من
/// > الوسيطين وحدَهما — `editorSize = (width-60, height-60)` ثمّ
/// > `imgOffset` ثمّ `globalToLocalPt` — وترسم عبر `FittedBox` داخلَ
/// > الصندوقِ الحقيقيّ. فإن اختلف الحقيقيُّ عمّا مُرِّر، رسمت في مكانٍ
/// > وفحصت في آخر: فتُضغط العلامةُ في موضعِها فلا شيء، وتستجيب على بُعدٍ
/// > منها. ولهذا تُمرَّر هذه القياساتُ من `LayoutBuilder` لا من
/// > `MediaQuery.size` — فشاشةٌ ذاتُ `AppBar` تخسر نحو 80 نقطةً من ارتفاعِها،
/// > وكان الانحرافُ 40 نقطةً رأسيّة.
///
/// > **وما لا يتّسع يُقصّ.** فالزاويةُ العليا ثابتةٌ في طريق المبادلة، فمستطيلٌ
/// > طويلٌ ملاصقٌ للحافّةِ اليمنى يُبادَل فيتجاوزها — و`InnerRectItem.resize`
/// > يحصره داخل الصورة. فيخرج أعرضَ ممّا كان وأقصرَ ممّا طُلب.
class CropHandleTaps extends StatefulWidget {
  const CropHandleTaps({
    super.key,
    required this.cropKey,
    required this.child,
  });

  /// مفتاحُ القاصِّ الذي يلفّه هذا الودجت.
  final GlobalKey<SimpleImageCropperState> cropKey;

  /// القاصُّ نفسُه — ويجب أن يكون ابناً مباشراً كي تتطابق الإحداثيّات.
  final Widget child;

  @override
  State<CropHandleTaps> createState() => _CropHandleTapsState();
}

/// أيُّ علامةٍ نزل عليها الإصبع.
enum _HandleHit { none, clear, resize }

class _CropHandleTapsState extends State<CropHandleTaps> {
  Offset? _downAt;
  _HandleHit _hit = _HandleHit.none;

  /// المستطيلُ لحظةَ نزولِ الإصبع.
  ///
  /// ويُلتقط عند النزولِ لا عند الرفع: فالحزمةُ قد تُغيّره بين الحدثين، فيصير
  /// الحسابُ على مستطيلٍ لم يرَه المستخدم.
  Region? _regionAtDown;

  /// نصفُ قطرِ العلامةِ مع تسامحِ اللمس، كما تحسبه `Corner.acceptEvent`:
  /// `15 + 10` مضروبةً في النسبة. والقياسُ تشيبيشيف لا إقليديّ، كما هناك.
  static const double _handleTolerance = 25;

  /// وبُعدُ مركزِ العلامةِ عن زاويةِ المستطيل، كما في `CornerGrabber.margin`.
  static const double _handleMargin = 15;

  @override
  Widget build(BuildContext context) {
    // `Listener` لا `GestureDetector`: فهو يُراقب المؤشّرَ ولا يدخل حلبةَ
    // الإيماءات، فسحبُ القاصِّ يبقى كما هو ولا يُنازعه أحد.
    return Listener(
      onPointerDown: _onDown,
      onPointerUp: _onUp,
      onPointerCancel: (_) => _reset(),
      child: widget.child,
    );
  }

  void _reset() {
    _downAt = null;
    _hit = _HandleHit.none;
    _regionAtDown = null;
  }

  void _onDown(PointerDownEvent event) {
    _downAt = event.localPosition;
    final ImageEditor? editor = widget.cropKey.currentState?.imageEditor;
    final Region? region = editor?.region;
    _regionAtDown = region;
    _hit = _hitTest(editor, region, event.localPosition);
  }

  void _onUp(PointerUpEvent event) {
    final Offset? down = _downAt;
    final _HandleHit hit = _hit;
    final Region? region = _regionAtDown;
    _reset();

    if (down == null || hit == _HandleHit.none) return;
    // تحرّك الإصبعُ؟ فتلك سحبةٌ تتولّاها الحزمةُ بنفسِها.
    if ((event.localPosition - down).distance > kTouchSlop) return;

    final ImageEditor? editor = widget.cropKey.currentState?.imageEditor;
    if (editor == null || region == null) return;

    try {
      // الخطوةُ المشتركة: نُبلّغ الحزمةَ بالنزولِ بأنفسِنا، فلا نعتمد على أن
      // يكون مستشعرُها قد أطلقه. وموضعُ الضغطةِ كما هو — فاختبارُ إصابتِنا
      // نسخةٌ من اختبارِها، فما قبلناه تقبله.
      editor.onPanDown(down);

      // ✕ انتهى عملُها هنا: `handleEvent` مسحت التحديدَ وأعادت الوضعَ `none`.
      if (hit == _HandleHit.clear) return;

      _swapSides(editor, region);
    } catch (e, s) {
      devLog('crop_handle_taps: tap failed', e, s);
    }
  }

  _HandleHit _hitTest(ImageEditor? editor, Region? region, Offset at) {
    if (editor == null || region == null || region.isEmpty) {
      return _HandleHit.none;
    }
    final double ratio = editor.scaleRatio;
    if (ratio <= 0) return _HandleHit.none;

    final Offset point = editor.globalToLocalPt(at);
    final Offset margin = const Offset(_handleMargin, _handleMargin) * ratio;
    final double tolerance = _handleTolerance * ratio;

    // ✕ تُفحص أوّلاً، كما تفحصها `CornerGrabber.handleEvent` — فمستطيلٌ صغيرٌ
    // تتقارب علامتاه، وهناك الأسبقيّةُ للمسح.
    if (_near(point, region.topLeft - margin, tolerance)) {
      return _HandleHit.clear;
    }
    if (_near(point, region.bottomRight + margin, tolerance)) {
      return _HandleHit.resize;
    }
    return _HandleHit.none;
  }

  static bool _near(Offset point, Offset target, double tolerance) =>
      (point.dx - target.dx).abs() <= tolerance &&
      (point.dy - target.dy).abs() <= tolerance;

  /// يُبادل الطولَ بالعرض، والزاويةُ العليا ثابتة.
  void _swapSides(ImageEditor editor, Region region) {
    final int width = region.width;
    final int height = region.height;
    // مربّعٌ لا تُغيّره المبادلة، فلا نُحرّك شيئاً ولا نُربك المستخدم.
    if (width == height || width == 0 || height == 0) return;

    final double ratio = editor.scaleRatio;
    if (ratio <= 0) return;

    // الزاويةُ الدنيا المطلوبة: الضلعان مقلوبان من الزاويةِ العليا نفسِها.
    final Offset wanted = Offset(
      region.x1 + height.toDouble(),
      region.y1 + width.toDouble(),
    );

    // وفي وضعِ `resizing` تطرح الحزمةُ الهامشَ مِمّا نُعطيها، فنزيده هنا كي
    // يصل ما أردناه بعد طرحِه. و`_panDownPt` عندها هو زاويةُ المستطيلِ العليا:
    // `onPanEnd` يضعها هناك في آخرِ كلِّ سحبة.
    final Offset margin = const Offset(_handleMargin, _handleMargin) * ratio;
    final Offset local = (wanted + margin) / ratio + editor.imgOffset;

    editor.onPanUpdate(local);
    editor.onPanEnd();
  }
}
