import 'package:flutter/widgets.dart';
// `ImageEditor` ليس ضمن ما يُصدّره `simple_image_cropper.dart`، لكنّه تحت
// `lib/` لا `lib/src/` — فهو مُتاحٌ بمسارِه، ولا يحتاج تفريعَ الحزمة.
import 'package:simple_image_cropper/image_preview/image_editor.dart';
import 'package:simple_image_cropper/simple_image_cropper.dart';

import 'package:trydos/common/helper/dev_log.dart';

/// ضغطةٌ على مقبضِ الزاويةِ تُبادل طولَ مستطيلِ القصِّ بعرضِه.
///
/// ## لماذا هذا الملفّ أصلاً
///
/// الحزمةُ ترسم في زاويةِ المستطيلِ السفليّةِ اليمنى مقبضاً بأيقونة
/// `Icons.sync` — سهمان حلقيّان. وهو **مقبضُ تغييرِ الحجمِ** لا زرَّ تدوير،
/// ولا يستجيب إلّا للسحب: مستشعرُ الحزمةِ فيه `onPan*` وحدَها، ولا `onTap`
/// فيه البتّة. فالضغطةُ عليه لا تُحدث شيئاً، والأيقونةُ تَعِد بما لا تفي.
///
/// فهذا يجعل الضغطةَ تفعل ما تَعِد به الأيقونةُ أقربَ شيء: تقلب المستطيلَ من
/// طوليٍّ إلى عرضيٍّ وبالعكس.
///
/// ## وكيف، بلا تفريعِ الحزمة
///
/// `SimpleImageCropperState.imageEditor` مكشوفٌ، ومعه `region` و`scaleRatio`
/// و`imgOffset` و`globalToLocalPt` ومُدخلاتُ السحبِ الثلاثة. فالمتاحُ يكفي:
///
///   1. **الضغطةُ نفسُها** تُدخل الحزمةَ في وضعِ `resizing`: فـ`onPanDown`
///      يُطلَق عند نزولِ الإصبع، ويُصيب `handleEvent` مقبضَ الزاوية. ويبقى
///      `_panDownPt` عندها على زاويةِ المستطيلِ العليا — لا يمسّه ذلك الفرع.
///   2. فيكفينا `onPanUpdate` بنقطةٍ واحدةٍ محسوبة: في وضعِ `resizing` يحسب
///      `resize(_panDownPt, currPt - margin)` — أي `resize(الزاويةُ العليا،
///      الزاويةُ الدنيا المطلوبة)`.
///   3. ثمّ `onPanEnd` يُثبّت الوضع.
///
/// ولا نَلمس شيئاً خاصّاً بالحزمة، ولا نَفترض إلّا ما هو مكشوفٌ في واجهتها.
///
/// > **وما لا يتّسع يُقصّ.** فالزاويةُ العليا ثابتةٌ في هذا الطريق، فمستطيلٌ
/// > طويلٌ ملاصقٌ للحافّةِ اليمنى يُبادَل فيتجاوزها — و`InnerRectItem.resize`
/// > يحصره داخل الصورة. فيخرج أعرضَ ممّا كان وأقصرَ ممّا طُلب. وهذا أقلُّ
/// > ضرراً من ألّا تستجيبَ الضغطةُ أصلاً.
class CropHandleSwap extends StatefulWidget {
  const CropHandleSwap({
    super.key,
    required this.cropKey,
    required this.child,
  });

  /// مفتاحُ القاصِّ الذي يلفّه هذا الودجت.
  final GlobalKey<SimpleImageCropperState> cropKey;

  /// القاصُّ نفسُه — ويجب أن يكون ابناً مباشراً كي تتطابق الإحداثيّات.
  final Widget child;

  @override
  State<CropHandleSwap> createState() => _CropHandleSwapState();
}

class _CropHandleSwapState extends State<CropHandleSwap> {
  /// حيث نزل الإصبع، بإحداثيّاتِ هذا الودجت.
  Offset? _downAt;

  /// ما دون هذا من إزاحةٍ ضغطةٌ لا سحب.
  static const double _tapSlop = 12;

  /// نصفُ قطرِ المقبضِ مع تسامحِ اللمس، كما تحسبه `Corner.acceptEvent`:
  /// `15 + 10` مضروبةً في النسبة. والقياسُ تشيبيشيف لا إقليديّ، كما هناك.
  static const double _handleTolerance = 25;

  /// وبُعدُ مركزِ المقبضِ عن زاويةِ المستطيل، كما في `CornerGrabber.margin`.
  static const double _handleMargin = 15;

  @override
  Widget build(BuildContext context) {
    // `Listener` لا `GestureDetector`: فهو يُراقب المؤشّرَ ولا يدخل حلبةَ
    // الإيماءات، فسحبُ القاصِّ يبقى كما هو ولا يُنازعه أحد.
    return Listener(
      onPointerDown: (PointerDownEvent event) => _downAt = event.localPosition,
      onPointerUp: _onUp,
      onPointerCancel: (_) => _downAt = null,
      child: widget.child,
    );
  }

  void _onUp(PointerUpEvent event) {
    final Offset? down = _downAt;
    _downAt = null;
    if (down == null) return;
    if ((event.localPosition - down).distance > _tapSlop) return;
    if (!_isOnResizeHandle(down)) return;
    _swapSides();
  }

  /// أنزل الإصبعُ على مقبضِ الحجم؟
  bool _isOnResizeHandle(Offset localPosition) {
    final ImageEditor? editor = widget.cropKey.currentState?.imageEditor;
    if (editor == null) return false;

    final Region region = editor.region;
    if (region.isEmpty) return false;

    final double ratio = editor.scaleRatio;
    if (ratio <= 0) return false;

    final Offset point = editor.globalToLocalPt(localPosition);
    final Offset margin = const Offset(_handleMargin, _handleMargin) * ratio;
    final double tolerance = _handleTolerance * ratio;

    // مقبضُ المسحِ (`Icons.clear`) أعلى اليسار يُفحص أوّلاً، كما تفحصه
    // `CornerGrabber.handleEvent` — فمستطيلٌ صغيرٌ يُقارب مقبضاه، وهناك
    // الأسبقيّةُ له. فلا نُبادل حين أراد المستخدمُ المسح.
    if (_near(point, region.topLeft - margin, tolerance)) return false;

    return _near(point, region.bottomRight + margin, tolerance);
  }

  static bool _near(Offset point, Offset target, double tolerance) =>
      (point.dx - target.dx).abs() <= tolerance &&
      (point.dy - target.dy).abs() <= tolerance;

  /// يُبادل الطولَ بالعرض، والزاويةُ العليا ثابتة.
  void _swapSides() {
    final ImageEditor? editor = widget.cropKey.currentState?.imageEditor;
    if (editor == null) return;

    final Region region = editor.region;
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
    // يصل ما أردناه بعد طرحِه.
    final Offset margin = const Offset(_handleMargin, _handleMargin) * ratio;
    final Offset local = (wanted + margin) / ratio + editor.imgOffset;

    try {
      editor.onPanUpdate(local);
      editor.onPanEnd();
    } catch (e, s) {
      devLog('crop_box_swap: swap failed', e, s);
    }
  }
}
