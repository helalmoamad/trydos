import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// أدواتُ تدويرِ الصورةِ قبلَ قصِّها.
///
/// الدورانُ يُطبَّق على البكسلات نفسِها لا على العرضِ وحدَه. فقاصُّ الصور
/// (`SimpleImageCropper`) يرسم `ui.Image` بنفسِه ويحسب منطقةَ القصّ في فضاءِ
/// بكسلاتِ الصورة؛ فلو دوّرنا العرضَ وحدَه لقصَّ من الزاويةِ الخطأ.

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

/// يُعيد بكسلاتِ [src] مُدارةً [quarterTurns] ربعَ دورةٍ مع عقاربِ الساعة،
/// مُرمَّزةً PNG.
///
/// وترميزُ PNG بلا فقد، فالدورانُ لا يُنقص جودةَ الصورةِ مهما تكرّر.
Future<Uint8List> rotateImageToPng(ui.Image src, int quarterTurns) async {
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
  ui.Image? rotated;
  try {
    rotated = await picture.toImage(outWidth.round(), outHeight.round());
    final ByteData? data = await rotated.toByteData(
      format: ui.ImageByteFormat.png,
    );
    if (data == null) {
      throw Exception('Failed to encode the rotated image');
    }
    return data.buffer.asUint8List();
  } finally {
    rotated?.dispose();
    picture.dispose();
  }
}

/// حالةُ التدويرِ المشتركةُ بين شاشتَي القصّ.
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

  MemoryImage? _rotated;
  int _quarterTurns = 0;
  bool _isRotating = false;

  /// يدير الصورةَ ربعَ دورةٍ أخرى مع عقاربِ الساعة.
  ///
  /// وإن أخفق فكُّ الترميزِ أو الترميز، تبقى الصورةُ على حالِها ولا يُرمى
  /// شيءٌ في وجهِ المستخدم — فالتدويرُ تحسينٌ لا يُفسد القصَّ إن تعذّر.
  Future<void> rotateQuarterTurn() async {
    if (_isRotating) return;
    setState(() => _isRotating = true);

    try {
      final int next = (_quarterTurns + 1) % 4;

      // الدورةُ الرابعةُ تُعيد الصورةَ إلى وضعِها الأصلي، فنعودُ إلى الأصلِ
      // نفسِه بدلَ إعادةِ ترميزِه.
      if (next == 0) {
        _swapTo(null, next);
        return;
      }

      final ImageInfo info = await resolveImageInfo(originalImage);
      final Uint8List bytes;
      try {
        bytes = await rotateImageToPng(info.image, next);
      } finally {
        info.dispose();
      }

      if (!mounted) return;
      _swapTo(MemoryImage(bytes), next);
    } catch (_) {
      // نتجاهل الإخفاق عمداً: الصورةُ لم تتغيّر، والمستخدمُ يستطيع القصَّ كما هو.
    } finally {
      if (mounted) setState(() => _isRotating = false);
    }
  }

  void _swapTo(MemoryImage? next, int turns) {
    final MemoryImage? previous = _rotated;
    setState(() {
      _rotated = next;
      _quarterTurns = turns;
    });

    // نُخلي بايتاتِ الدورةِ السابقةِ من ذاكرةِ الصور، وإلّا بقيت في الذاكرةِ
    // نسخةٌ كاملةٌ لكلِّ ضغطةِ تدوير.
    if (previous != null) unawaited(previous.evict());
  }

  @override
  void dispose() {
    _rotated?.evict();
    super.dispose();
  }
}
