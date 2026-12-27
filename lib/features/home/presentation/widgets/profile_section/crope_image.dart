import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:trydos/config/theme/typography.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';
import 'package:simple_image_cropper/simple_image_cropper.dart';
import 'package:trydos/common/helper/crop_handle_taps.dart';
import 'package:trydos/common/helper/image_rotation.dart';
import 'package:trydos/core/utils/extensions/build_context.dart';
import 'package:trydos/features/home/presentation/manager/categoryBloc/category_bloc.dart';
import 'package:trydos/features/home/presentation/manager/categoryBloc/category_event.dart';
import 'package:trydos/features/home/presentation/manager/orderBloc/order_bloc.dart';
import 'package:trydos/features/home/presentation/manager/orderBloc/order_event.dart';
import 'package:trydos/generated/locale_keys.g.dart';
import 'package:trydos/core/utils/last_pages_tracker.dart';

class CopperImage extends StatefulWidget {
  final File image;
  final bool? fromOrder;
  final bool? forSearchImage;
  final bool? fromSearch;
  final ValueNotifier<bool>? visiblecamera;
  final ValueNotifier<bool>? visibleSave;
  final ValueNotifier<File?>? visiblePersonPhoto;

  final ValueNotifier<bool>? visibleNewImage;
  CopperImage({
    Key? key,
    required this.image,
    this.fromOrder = false,
    this.forSearchImage,
    this.visiblePersonPhoto,
    this.visibleNewImage,
    this.visiblecamera,
    this.fromSearch,
    this.visibleSave,
  }) : super(key: key);

  @override
  _CopperImageState createState() => _CopperImageState();
}

class _CopperImageState extends State<CopperImage>
    with CropRotation<CopperImage> {
  late final ImageProvider _image;

  /// بلوكا الإرجاع والبحث — **يُقرآن عند الحاجة لا في الإنشاء**.
  ///
  /// فكلٌّ منهما يُستعمل في فرعٍ واحدٍ من ثلاثة: `fromOrder` و`forSearchImage`.
  /// وقراءتُهما في `initState` تطلبهما من الشجرة **دائماً**، فتسقط الصفحةُ
  /// حيث لا وجودَ لهما — وهو ما يقع في مسار صورة الملفّ الشخصيّ بنسخة
  /// الديمو: `BlocProvider.of() called with a context that does not contain
  /// a OrderBloc`.
  OrderBloc get orderBloc => BlocProvider.of<OrderBloc>(context);
  CategoryBloc get categoryBloc => BlocProvider.of<CategoryBloc>(context);
  final GlobalKey<SimpleImageCropperState> cropKey = GlobalKey();

  @override
  ImageProvider get originalImage => _image;

  @override
  void initState() {
    LastPagesTracker.push('CopperImage');
    _image = FileImage(widget.image);
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    Future<ui.Image> convertImageProviderToUiImage(
      ImageProvider imageProvider,
    ) async {
      final ImageStream stream = imageProvider.resolve(
        ImageConfiguration.empty,
      );
      final Completer<ui.Image> completer = Completer();
      stream.addListener(
        ImageStreamListener((image, _) {
          completer.complete(image.image);
        }),
      );
      return completer.future;
    }

    Future<File> convertImageToFile(ui.Image image) async {
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData != null) {
        final buffer = byteData.buffer;
        final directory = await getTemporaryDirectory();
        // `split('.').last` returns the whole path when the picked file has no
        // dot in its name, and that path carries separators — the write would
        // then land outside the temp directory. Keep it only when it looks like
        // a real extension.
        final String rawFormat = widget.image.path.split('.').last;
        final String fileFormat =
            RegExp(r'^[A-Za-z0-9]{1,5}$').hasMatch(rawFormat)
            ? rawFormat
            : 'png';
        int currentUnix = DateTime.now().millisecondsSinceEpoch;
        // nosemgrep: trydos-sec-path-from-interpolation -- fileFormat is checked against ^[A-Za-z0-9]{1,5}$ above; currentUnix is a timestamp
        final file = File('${directory.path}/$currentUnix.$fileFormat');
        await file.writeAsBytes(buffer.asUint8List());
        return file;
      } else {
        throw Exception('Failed to convert image to byte data');
      }
    }

    return Scaffold(
      // زرّان في مسارٍ واحد، فلكلٍّ منهما وسمُ بطلٍ خاصّ — وإلّا تصادما على
      // الوسمِ الافتراضيِّ نفسِه وسقط التطبيق.
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton(
            heroTag: 'copperImageRotate',
            child: isRotating
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.rotate_right),
            onPressed: isRotating ? null : rotateQuarterTurn,
          ),
          SizedBox(height: 12.h),
          FloatingActionButton(
            heroTag: 'copperImageCrop',
            child: const Icon(Icons.crop),
            onPressed: isRotating
                ? null
                : () async {
                    Image? image = await cropKey.currentState?.cropImage();

                    final ui.Image uiImage = await convertImageProviderToUiImage(
                      image?.image ?? croppableImage,
                    );
                    final File file = await convertImageToFile(uiImage);

                    Navigator.pop(context);
                    if (widget.fromOrder ?? false) {
                      //  List<File?> files = widget.orderPhotos?.value ?? [];
                      //   files.add(file);
                      // widget.orderPhotos?.value = [...files];
                      orderBloc.add(UploadImagesForReturnProductEvent(file));
                      widget.visiblecamera?.value = false;
                      return;
                    }
                    if (widget.forSearchImage ?? false) {
                      categoryBloc.add(
                        ReplyFromGeminiEvent(
                          fromSearch: widget.fromSearch ?? true,
                          image: file,
                        ),
                      );
                      return;
                    }
                    widget.visibleNewImage?.value = true;
                    widget.visiblePersonPhoto?.value = file;
                    widget.visiblecamera?.value = false;
                    widget.visibleSave?.value = true;
                  },
          ),
        ],
      ),
      // قياسُ الصندوقِ الحقيقيُّ لا `MediaQuery.size`: القاصُّ يبني تحويلَ
      // إحداثيّاتِه من `width`/`height` ويرسم في صندوقِه الفعليّ، فإن اختلفا
      // رسم في مكانٍ وفحص في آخر — فلا تستجيب علامتا الزاويتين في موضعِهما
      // ولا يتبع المستطيلُ الإصبعَ تماماً. انظر `crop_image_screen.dart`.
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) => Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              height: constraints.maxHeight,
              width: constraints.maxWidth,
              child: CropHandleTaps(
                cropKey: cropKey,
                child: SimpleImageCropper(
                  key: cropKey,
                  height: constraints.maxHeight,
                  width: constraints.maxWidth,
                  image: croppableImage,
                ),
              ),
            ),
            Positioned(
              top: 50.h,
              child: Container(
                color: Colors.black,
                alignment: Alignment.center,
                width: 350.w,
                height: 50.h,
                child: Text(
                  LocaleKeys.select_the_part_of_the_image.tr(),
                  style: context.textTheme.bodyMedium?.mq.copyWith(
                    color: const ui.Color.fromARGB(255, 253, 253, 253),
                    letterSpacing: 0.18,
                    fontSize: 14.sp,
                    height: 1.2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
