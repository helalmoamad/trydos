import 'dart:io';
import 'dart:math';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:trydos/features/app/trydos_shimmer_loading_stateless.dart';
import 'package:trydos/common/helper/dev_log.dart';

class MyCachedNetworkImage extends StatelessWidget {
  const MyCachedNetworkImage({
    Key? key,
    required this.imageUrl,
    required this.width,
    required this.height,
    required this.imageFit,
    this.logoTextWidth,
    this.ordinalHeight,
    this.ordinalwidth,
    this.logoTextHeight,
    this.imageWidth,
    this.imageHeight,
    this.imageBuilder,
    this.imageColor,
    this.progressIndicatorBuilderWidget,
    this.callWhenDisplayImage,
    this.callWhenLoadingImage,
    this.radius = 12,
    this.innerShadowYOffset,
    this.withImageShadow = false,
    this.withInnerShadow = false,
    this.fromBoutique = false,
    this.fromStory,
    this.circleDimensions,
    this.imageSource,
  }) : super(key: key);

  final String imageUrl;
  final double width;
  final double height;
  final BoxFit imageFit;
  final double radius;
  final double? logoTextWidth;
  final double? imageWidth;
  final double? imageHeight;
  final double? ordinalHeight;
  final double? ordinalwidth;
  final double? logoTextHeight;
  final double? innerShadowYOffset;
  final bool withImageShadow;
  final bool withInnerShadow;
  final bool? fromStory;
  final bool? fromBoutique;
  final ImageWidgetBuilder? imageBuilder;
  final double? circleDimensions;
  final Color? imageColor;
  final void Function()? callWhenDisplayImage;
  final void Function()? callWhenLoadingImage;
  final Widget? progressIndicatorBuilderWidget;
  final String? imageSource;

  // ⚡ ثوابت الذاكرة لمنع إعادة إنشائها مع كل Build
  static final CustomCacheManagers _cacheManager = CustomCacheManagers();
  static final Map<String, String> _httpHeaders = {
    'User-Agent':
        '${kDebugMode ? "developer" : "users"}device OS:${Platform.isAndroid ? 'Android' : 'IOS'}, application version: 1.0.0',
    "Referer":
        '${kDebugMode ? "developer" : "users"}device OS:${Platform.isAndroid ? 'Android' : 'IOS'}',
  };

  @override
  Widget build(BuildContext context) {
    final bool isBoutique = fromBoutique ?? false;
    const double safeRatio = 1;

    final double effectiveWidth = width.isInfinite
        ? MediaQuery.sizeOf(context).width
        : width;
    final double safeFallbackHeight = height > 0 ? height : 180.0;

    String url = addSuitableWidthAndHeightToImage(
      imageUrl: imageUrl,
      height: safeFallbackHeight,
      width: effectiveWidth,
      fromBoutique: isBoutique,
    );

    if (url.isEmpty || url == "null" || url == "undefined") {
      url = imageUrl;
    }

    if (url.isEmpty || url == "null" || url == "undefined") {
      return _buildErrorWidget(
        isBoutique,
        safeFallbackHeight,
        effectiveWidth,
        url,
        null,
      );
    }

    final int safeMemWidth = max(10, (effectiveWidth * safeRatio).round());
    final int? safeMemHeight = isBoutique
        ? null
        : max(10, (safeFallbackHeight * safeRatio).round());

    // ⚡ خفيف: الحالة الوحيدة المحفوظة هي عدّاد إعادة المحاولة اليدوية
    return SizedBox(
      width: effectiveWidth,
      height: isBoutique ? null : safeFallbackHeight,
      child: _RetryScope(
        builder: (attempt, retry) => CachedNetworkImage(
          // تغيير الـ Key يجبر إعادة تحميل الصورة من الصفر عند الضغط على السهم
          key: attempt == 0 ? null : ValueKey<String>('$url#$attempt'),
          httpHeaders: _httpHeaders,
          imageUrl: url,
          width: effectiveWidth,
          height: isBoutique ? null : safeFallbackHeight,
          cacheManager: _cacheManager,
          memCacheWidth: safeMemWidth,
          memCacheHeight: safeMemHeight,
          placeholder: (context, url) {
            callWhenLoadingImage?.call();
            return _buildSimpleShimmer(
              isBoutique,
              safeFallbackHeight,
              effectiveWidth,
            );
          },
          fadeInDuration: Duration.zero,
          placeholderFadeInDuration: Duration.zero,
          fadeOutDuration: Duration.zero,
          // يُبقي الصورة المعروضة ظاهرة أثناء تحميل الصورة التالية بدل
          // العودة إلى الشيمر — يمنع الوميض عند إعادة بناء الويدجت بمصدر
          // جديد (كما يحدث عند وصول ردّ تفاصيل المنتج)
          useOldImageOnUrlChange: true,
          imageBuilder:
              imageBuilder ??
              (ctx, imageProvider) {
                callWhenDisplayImage?.call();

                if (isBoutique) {
                  return Container(
                    width: effectiveWidth,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(radius),
                    ),
                    child: Image(
                      image: imageProvider,
                      width: effectiveWidth,
                      fit: BoxFit.fitWidth,
                      // low بدل medium الافتراضية: يلغي بناء mipmaps بلا فائدة
                      // (الصور تُكبَّر لا تُصغَّر) ويخفّف كلفة الرسم على Impeller
                      filterQuality: FilterQuality.low,
                      color: imageColor,
                      colorBlendMode: imageColor != null
                          ? BlendMode.srcIn
                          : null,
                    ),
                  );
                }

                return Container(
                  width: effectiveWidth,
                  height: safeFallbackHeight,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius),
                    image: DecorationImage(
                      image: imageProvider,
                      fit: imageFit,
                      // low بدل medium الافتراضية: يلغي بناء mipmaps بلا فائدة
                      // (الصور تُكبَّر لا تُصغَّر) ويخفّف كلفة الرسم على Impeller
                      filterQuality: FilterQuality.low,
                      colorFilter: imageColor != null
                          ? ColorFilter.mode(imageColor!, BlendMode.srcIn)
                          : null,
                    ),
                  ),
                );
              },
          // عند الفشل يعرض سهم إعادة التحميل فوراً وبشكل مستقر وبسيط
          errorWidget: (context, errorUrl, error) {
            // ويُسجَّل الرابطُ الفاشلُ وسببُه.
            //
            // فالتسخينُ يُسجّل فشلَه («Error warming disk cache for …») ولم
            // يكن العرضُ يُسجّل شيئاً — فإذا عُطبت صورةٌ لم يكن في اليد ما
            // يُقابَل: أهو الرابطُ نفسُه في الجانبين أم رابطان؟ ومع هذين
            // السطرين يُقرأ الجوابُ من السجلّ بلا تخمين.
            devLog('image failed: $errorUrl', error);
            return _buildErrorWidget(
              isBoutique,
              safeFallbackHeight,
              effectiveWidth,
              url,
              retry,
            );
          },
        ),
      ),
    );
  }

  Widget _buildErrorWidget(
    bool isBoutique,
    double safeHeight,
    double currentWidth,
    String failedUrl,
    VoidCallback? onRetry,
  ) {
    final double boxHeight = isBoutique ? 150 : safeHeight;
    // حجم الأيقونة يتبع أصغر بُعد في الصندوق: كانت 26 ثابتة داخل IconButton
    // (بمساحة لمس 48×48) فتطفح على الصور الصغيرة كأيقونات التصنيفات والعلامات
    final double shortestSide = min(currentWidth, boxHeight);
    final double iconSize = shortestSide <= 0
        ? 12
        : (shortestSide * 0.5).clamp(10.0, 26.0);

    Future<void> handleRetry() async {
      if (failedUrl.isNotEmpty) {
        try {
          await _cacheManager.removeFile(failedUrl);
        } catch (_) {
          // الملف غير موجود في الكاش أصلاً — نتابع إعادة المحاولة
        }
      }
      // إعادة بناء الصورة بمفتاح جديد لبدء تحميل جديد فعلياً
      onRetry!();
    }

    final Widget icon = Icon(
      Icons.refresh_rounded,
      color: Colors.black87,
      size: iconSize,
    );

    return Container(
      width: currentWidth,
      height: boxHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: Colors.grey[200],
      ),
      // GestureDetector بدل IconButton: الأخير يفرض حدّاً أدنى 48×48 لمساحة
      // اللمس فيتجاوز صندوق الصور الصغيرة
      child: Center(
        // **لا أيقونةَ حيث لا إعادةَ**: `onRetry` يأتي `null` من الفرع الذي
        // يسبق الشبكة — رابطٌ فارغ. وذاك ليس فشلاً بل **قيمةً لم تصل**:
        // الصفحاتُ تمرّر `?? ""` وقيمةُ الصورة تأتي مع ردّ التفاصيل بعد
        // لحظة (وهو ما يذكره `useOldImageOnUrlChange` أعلاه). فكانت تُرسم
        // أيقونةُ إعادةٍ **لا تُلمَس** على كلّ صورةٍ حتّى يصل الردّ، فتظهر
        // الشاشةُ كلُّها مضروبةً ثمّ تصحّ.
        //
        // ويبقى الصندوقُ الرماديُّ: فهو موضعُ صورةٍ لم تأتِ — أو لا وجودَ
        // لها، فيستوي الحالان. وأمّا الفشلُ الحقيقيُّ فيُمرَّر معه `retry`،
        // فتظهر الأيقونةُ وتعمل.
        child: onRetry == null
            ? const SizedBox.shrink()
            : GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: handleRetry,
                child: icon,
              ),
      ),
    );
  }

  Widget _buildSimpleShimmer(
    bool isBoutique,
    double safeHeight,
    double currentWidth,
  ) {
    final double shimmerHeight = isBoutique ? 200 : safeHeight;
    return TrydosShimmerLoadingStateless(
      width: currentWidth,
      height: shimmerHeight,
      logoTextWidth: logoTextWidth ?? currentWidth * 0.6,
      logoTextHeight: logoTextHeight ?? shimmerHeight * 0.3,
      radius: radius,
      circleDimensions: circleDimensions,
    );
  }
}

/// حامل حالة صغير: يحفظ عدّاد إعادة المحاولة اليدوية فقط،
/// ليبقى [MyCachedNetworkImage] نفسه بلا حالة.
class _RetryScope extends StatefulWidget {
  const _RetryScope({required this.builder});

  final Widget Function(int attempt, VoidCallback retry) builder;

  @override
  State<_RetryScope> createState() => _RetryScopeState();
}

class _RetryScopeState extends State<_RetryScope> {
  int _attempt = 0;

  void _retry() {
    if (!mounted) return;
    setState(() => _attempt++);
  }

  @override
  Widget build(BuildContext context) => widget.builder(_attempt, _retry);
}

class CustomCacheManagers extends CacheManager {
  static const key = 'customCaches';
  static CustomCacheManagers? _instance;

  factory CustomCacheManagers() {
    return _instance ??= CustomCacheManagers._internal();
  }

  CustomCacheManagers._internal()
    : super(
        Config(
          key,
          maxNrOfCacheObjects: 500,
          stalePeriod: const Duration(days: 7),
        ),
      );
}

void clearCustomCashe() async {
  await CustomCacheManagers().emptyCache();
}

String addSuitableWidthAndHeightToImage({
  required String imageUrl,
  bool? fromBoutique,
  required double width,
  required double height,
}) {
  if (imageUrl.isEmpty || imageUrl == "null" || imageUrl == "undefined") {
    return imageUrl;
  }

  if (!imageUrl.contains('upload')) {
    return imageUrl;
  }

  final int fWidth = max(10, (width * 1.5).round());
  final int fHeight = max(10, (height * 1.5).round());

  // الشقُّ عند **أوّل** `upload` لا على كلّ وقوعٍ لها.
  //
  // وكان `split('upload')` ثمّ `list[0]` و`list[1]`: فرابطٌ تكرّرت فيه
  // الكلمةُ — وهو ما يقع متى رُكّبت قاعدةٌ تنتهي بـ`/image/upload` على مسارٍ
  // يبدأ بـ`/image/upload/` — يُعيد ثلاثةَ أجزاءٍ فيُهمل الثالثَ: فلا يخرج
  // الرابطُ مكرَّراً فحسب، بل **مقطوعَ الذيل**. وهذه القراءةُ تحفظ الذيل،
  // ومخرجُها لوقوعٍ واحدٍ هو مخرجُ السابق حرفاً بحرف.
  const String marker = 'upload';
  final int cut = imageUrl.indexOf(marker);
  final List<String> list = <String>[imageUrl.substring(0, cut)];

  String pathAfterUpload = imageUrl.substring(cut + marker.length);
  if (!pathAfterUpload.startsWith('/')) {
    pathAfterUpload = '/$pathAfterUpload';
  }

  if (imageUrl.contains('media_server')) {
    if (fromBoutique ?? false) {
      return '${list[0]}upload/w_$fWidth,c_pad,b_auto/f_auto/q_auto:good/fl_lossy/so_0$pathAfterUpload';
    } else {
      if (imageUrl.contains("/brand/")) {
        return '${list[0]}upload/h_$fHeight,w_$fWidth,b_auto/f_auto/q_auto:good/fl_lossy/so_0$pathAfterUpload';
      }
      return '${list[0]}upload/h_$fHeight,w_$fWidth,c_pad,b_auto/f_auto/q_auto:good/fl_lossy/so_0$pathAfterUpload';
    }
  }

  if (fromBoutique ?? false) {
    return '${list[0]}upload/w_$fWidth,f_webp,q_80$pathAfterUpload';
  } else {
    return '${list[0]}upload/w_$fWidth,h_${fHeight},c_pad,b_auto,f_webp,q_80$pathAfterUpload';
  }
}
