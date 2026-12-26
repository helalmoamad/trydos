import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:trydos/common/helper/dev_log.dart';

/// أدواتُ تدويرِ الصورةِ قبلَ قصِّها.
///
/// الدورانُ يُطبَّق على البكسلات نفسِها لا على العرضِ وحدَه. فقاصُّ الصور
/// (`SimpleImageCropper`) يرسم `ui.Image` بنفسِه ويحسب منطقةَ القصّ في فضاءِ
/// بكسلاتِ الصورة؛ فلو دوّرنا العرضَ وحدَه لقصَّ من الزاويةِ الخطأ.
///
/// **ولا يمرّ هنا ترميزٌ ولا فكُّ ترميز.** فأوّلُ تنفيذٍ كان يُرمّز الناتجَ
/// PNG ويُسلّمه `MemoryImage` ليفكَّه القاصُّ من جديد: ثلاثُ نسخٍ من صورةٍ
/// بحجمِ كاميرا الهاتف (المصدرُ، وبايتاتُ PNG، والمفكوكةُ ثانيةً) ومئاتُ
/// الملّي ثانيةٍ في الترميز — فكان يُخفق على الأجهزة المتواضعة ولا يظهر منه
/// شيء. والآن تُسلَّم `ui.Image` المُدارةُ كما هي عبر [_RotatedImage].

/// يفكُّ ترميزَ [provider] ويُعيد معلوماتِ صورتِه.
///
/// والمنادي يملك الناتج، فعليه أن يستدعيَ `dispose()` عليه حين يفرغ منه —
/// فالمستمعُ يتسلّم نسخةً خاصّةً به لا تُحرَّر إلّا بيدِه.
Future<ImageInfo> resolveImageInfo(ImageProvider provider) {
  final Completer<ImageInfo> completer = Completer<ImageInfo>();
  final ImageStream stream = provider.resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;

  // يُنزَع المستمعُ في الحالتين كلتيهما، وإلّا بقي معلّقاً على المجرى بعد
  // انتهاءِ حاجتِنا إليه.
  listener = ImageStreamListener(
    (ImageInfo info, bool _) {
      stream.removeListener(listener);
      if (!completer.isCompleted) completer.complete(info);
    },
    onError: (Object error, StackTrace? stackTrace) {
      stream.removeListener(listener);
      // بلا هذا المخرجِ يبقى المنادي منتظراً إلى الأبد إن تعذّر فكُّ الترميز.
      if (!completer.isCompleted) completer.completeError(error, stackTrace);
    },
  );

  stream.addListener(listener);
  return completer.future;
}

/// يُعيد [src] مُدارةً [quarterTurns] ربعَ دورةٍ مع عقاربِ الساعة.
///
/// والناتجُ صورةٌ جديدةٌ يملكها المنادي: عليه أن يُحرّرها (`dispose`) حين
/// يستغني عنها.
Future<ui.Image> rotateImage(ui.Image src, int quarterTurns) async {
  final int turns = quarterTurns % 4;
  final double width = src.width.toDouble();
  final double height = src.height.toDouble();

  // ربعُ دورةٍ أو ثلاثةٌ تُبدّل الضلعين، فالناتجُ يقلب أبعادَه.
  final bool swapsAxes = turns.isOdd;
  final double outWidth = swapsAxes ? height : width;
  final double outHeight = swapsAxes ? width : height;

  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final ui.Canvas canvas = ui.Canvas(recorder);

  // ندير حولَ مركزِ اللوحةِ الناتجة ثمّ نُرجع الصورةَ نصفَ قياسِها، فيستقرّ
  // مركزُها على مركزِها مهما بُدِّل الضلعان.
  canvas.translate(outWidth / 2, outHeight / 2);
  canvas.rotate(turns * math.pi / 2);
  canvas.translate(-width / 2, -height / 2);
  canvas.drawImage(src, ui.Offset.zero, ui.Paint());

  final ui.Picture picture = recorder.endRecording();
  try {
    return await picture.toImage(outWidth.round(), outHeight.round());
  } finally {
    picture.dispose();
  }
}

/// مزوّدٌ يُسلّم `ui.Image` مفكوكةً جاهزةً.
///
/// فـ`ImageProvider` هو ما يقبله القاصّ، ولا مزوّدَ في فلاتر يأخذ صورةً
/// مفكوكة: `MemoryImage` يأخذ بايتاتٍ مرمَّزةً فيفرض ترميزاً ثمّ فكّاً.
///
/// والصورةُ تبقى ملكَ [CropRotation]، ويُسلَّم القارئُ **نسخةَ مقبضٍ**
/// (`clone`): فالمزوّدُ قد يُحمَّل أكثرَ من مرّة — ذاكرةُ الصور تُخلي ما تشاء
/// ثمّ يُعاد البناء — فلو سُلِّم المقبضُ نفسُه لحُرِّر مرّةً وبقي مطلوباً.
@immutable
class _RotatedImage extends ImageProvider<_RotatedImage> {
  const _RotatedImage(this.image, this.token);

  final ui.Image image;

  /// رقمٌ يخصّ هذه الدورةَ وحدَها.
  ///
  /// وهو مفتاحُ المساواة: فمقارنةُ صورتين بذاتهما تُخفق متى أُعيد بناءُ
  /// المزوّدِ لصورةٍ واحدة، وتكفي هنا — فلكلّ دورةٍ رقمٌ لا يتكرّر.
  final int token;

  @override
  Future<_RotatedImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<_RotatedImage>(this);

  @override
  ImageStreamCompleter loadImage(
    _RotatedImage key,
    ImageDecoderCallback decode,
  ) {
    // `Future.value` لا `SynchronousFuture`، **وهذا شرطٌ لا تحسين**.
    //
    // فالقاصُّ يستدعي `_getImage` من `didUpdateWidget` و`didChangeDependencies`
    // كلتيهما، ويُنادي `setState` في مستمعِه. فإطارٌ يُسلَّم **في اللحظة**
    // يجعل ذلك `setState` أثناءَ البناء. والتأجيلُ إلى المهمّةِ الصغرى
    // الأولى يُعيد السلوكَ الذي كان مع `MemoryImage` — بلا كلفةِ ترميزِه.
    return OneFrameImageStreamCompleter(
      Future<ImageInfo>.value(ImageInfo(image: image.clone())),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _RotatedImage && other.token == token;

  @override
  int get hashCode => token.hashCode;
}

/// حالةُ التدويرِ المشتركةُ بين شاشاتِ القصّ.
///
/// تُمسك الزاويةَ الحاليّةَ وتُسلّم للقاصِّ صورةً مُدارةً جاهزةً، فلا تحتاج
/// الشاشةُ إلّا إلى زرٍّ يُنادي [rotateQuarterTurn] وعرضٍ يقرأ [croppableImage].
mixin CropRotation<T extends StatefulWidget> on State<T> {
  /// الصورةُ كما جاءت. وكلُّ دورةٍ تُحسب منها لا من سابقتِها، فلا تتراكم
  /// أخطاءُ التقريبِ في الأبعادِ بعد أربعِ ضغطات.
  ImageProvider get originalImage;

  /// ما يعرضه القاصُّ الآن: الأصلُ ما لم يُدَر، والمُدارُ بعدَها.
  ImageProvider get croppableImage => _rotated ?? originalImage;

  /// عددُ أرباعِ الدورةِ المطبَّقة. صِفرٌ يعني أنّ الصورةَ لم تُمَسّ.
  int get quarterTurns => _quarterTurns;

  /// هل يجري تدويرٌ الآن — تُعطَّل به الأزرارُ أثناءَ العمل.
  bool get isRotating => _isRotating;

  _RotatedImage? _rotated;
  int _quarterTurns = 0;
  bool _isRotating = false;
  int _token = 0;

  /// يدير الصورةَ ربعَ دورةٍ أخرى مع عقاربِ الساعة.
  ///
  /// وإن أخفق، تبقى الصورةُ على حالِها ولا يُرمى شيءٌ في وجهِ المستخدم —
  /// فالتدويرُ تحسينٌ لا يُفسد القصَّ إن تعذّر. **ويُكتب الخطأُ في السجلّ**:
  /// فإخفاقٌ صامتٌ لا أثرَ له يُقرأ «الزرُّ لا يعمل».
  Future<void> rotateQuarterTurn() async {
    if (_isRotating) return;
    setState(() => _isRotating = true);

    try {
      final int next = (_quarterTurns + 1) % 4;

      // الدورةُ الرابعةُ تُعيد الصورةَ إلى وضعِها الأصلي، فنعودُ إلى الأصلِ
      // نفسِه بدلَ أن ندورَ إليه.
      if (next == 0) {
        _swapTo(null, next);
        return;
      }

      final ImageInfo info = await resolveImageInfo(originalImage);
      final ui.Image rotated;
      try {
        rotated = await rotateImage(info.image, next);
      } finally {
        info.dispose();
      }

      if (!mounted) {
        rotated.dispose();
        return;
      }
      _token++;
      _swapTo(_RotatedImage(rotated, _token), next);
    } catch (e, s) {
      devLog('image_rotation: rotate failed', e, s);
    } finally {
      if (mounted) setState(() => _isRotating = false);
    }
  }

  void _swapTo(_RotatedImage? next, int turns) {
    final _RotatedImage? previous = _rotated;
    setState(() {
      _rotated = next;
      _quarterTurns = turns;
    });
    _release(previous);
  }

  /// يُخلي دورةً انتهت: من ذاكرةِ الصورِ أوّلاً ثمّ من الذاكرةِ نفسِها.
  ///
  /// والترتيبُ مقصود: الإخلاءُ يُحرّر ما تحمله الذاكرةُ من نسخِ المقابض، ثمّ
  /// يُحرَّر المقبضُ الأصليُّ الذي كنّا نستنسخ منه.
  void _release(_RotatedImage? provider) {
    if (provider == null) return;
    unawaited(
      provider.evict().whenComplete(() {
        provider.image.dispose();
      }),
    );
  }

  @override
  void dispose() {
    _release(_rotated);
    _rotated = null;
    super.dispose();
  }
}
