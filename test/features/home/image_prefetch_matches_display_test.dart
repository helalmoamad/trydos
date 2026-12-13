import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trydos/common/constant/design/image_fetch_size.dart';
import 'package:trydos/features/app/my_cached_network_image.dart';

/// Test ledger · wave 01 Core runtime · unit "Image prefetch".
///
/// The requested size and the boutique flag are written into the url, so the
/// warmed file is only the displayed file when the prefetch asks with exactly
/// the arguments the widget asks with. Nothing enforces that: the two sides
/// sit in different layers, and a size changed on one side used to leave the
/// other behind — which is why [ImageFetch] exists.
///
/// Each case below pairs the arguments the bloc passes with the arguments the
/// widget passes, named by the file each comes from, and asserts the two urls
/// are the same string. A failure here means the app downloads one file and
/// then asks the network for another.
void main() {
  // The design board, so `.w` and `.h` resolve the same way on both sides.
  const Size board = Size(430, 932);

  late String stored;

  setUp(() {
    // What the core server stores for a product image, already turned into a
    // url by the model: `Media_S3_Server` + the path it returns.
    stored = 'https://media.test/image/upload/product/abc.jpg';
  });

  Widget harness(void Function(BuildContext) body) {
    return ScreenUtilInit(
      designSize: board,
      builder: (BuildContext context, Widget? _) => Builder(
        builder: (BuildContext context) {
          body(context);
          return const SizedBox.shrink();
        },
      ),
    );
  }

  /// Both sides of one image kind, as each layer actually calls it.
  void expectSameUrl({
    required String kind,
    required double Function() prefetchWidth,
    required double Function() prefetchHeight,
    required double Function() displayWidth,
    required double Function() displayHeight,
    bool fromBoutique = false,
  }) {
    final String warmed = addSuitableWidthAndHeightToImage(
      imageUrl: stored,
      width: prefetchWidth(),
      height: prefetchHeight(),
      fromBoutique: fromBoutique,
    );
    final String shown = addSuitableWidthAndHeightToImage(
      imageUrl: stored,
      width: displayWidth(),
      height: displayHeight(),
      fromBoutique: fromBoutique,
    );

    expect(
      warmed,
      shown,
      reason:
          '$kind: the prefetch warms a different file than the screen asks '
          'for, so the download is wasted and the image still arrives cold',
    );
  }

  testWidgets('every prefetched kind warms the file its screen asks for', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      harness((BuildContext context) {
        // ── product card in the listing ───────────────────────────────────
        // prefetch: boutique_bloc, type "productListingImages"
        // display : product_listing_with_silder.dart
        expectSameUrl(
          kind: 'product card (listing)',
          prefetchWidth: () => ImageFetch.listingCardW.w,
          prefetchHeight: () => ImageFetch.listingCardH.h,
          displayWidth: () => ImageFetch.listingCardW.w,
          displayHeight: () => ImageFetch.listingCardH.h,
        );

        // ── product details ───────────────────────────────────────────────
        // prefetch: boutique_bloc, type "productDetailsImages"
        // display : product_details_image_widget.dart, which falls back to
        //           320.w x 464.h when the caller passes nothing
        expectSameUrl(
          kind: 'product details',
          prefetchWidth: () => ImageFetch.detailsImageW.w,
          prefetchHeight: () => ImageFetch.detailsImageH.h,
          displayWidth: () => 320.w,
          displayHeight: () => 464.h,
        );

        // ── category icon ─────────────────────────────────────────────────
        // prefetch: boutique_bloc, type "categoryListingImages"
        // display : categories_filter_list.dart -> FilterImage(70.w, 70.h)
        expectSameUrl(
          kind: 'category icon',
          prefetchWidth: () => ImageFetch.categoryIcon.w,
          prefetchHeight: () => ImageFetch.categoryIcon.h,
          displayWidth: () => 70.w,
          displayHeight: () => 70.h,
        );

        // ── sub category icon ─────────────────────────────────────────────
        expectSameUrl(
          kind: 'sub category icon',
          prefetchWidth: () => ImageFetch.subCategoryIcon.w,
          prefetchHeight: () => ImageFetch.subCategoryIcon.h,
          displayWidth: () => 50.w,
          displayHeight: () => 50.h,
        );

        // ── brand icon on the product card ────────────────────────────────
        // prefetch: boutique_bloc, type "brandListingImages"
        // display : product_listing_3d_slider_optimized.dart (30.w x 15.h)
        expectSameUrl(
          kind: 'brand icon',
          prefetchWidth: () => ImageFetch.brandIconW.w,
          prefetchHeight: () => ImageFetch.brandIconH.h,
          displayWidth: () => 30.w,
          displayHeight: () => 15.h,
        );

        // ── boutique banner ───────────────────────────────────────────────
        // prefetch: category_bloc, type "home_page_boutique_card"
        // display : home_page_boutique_card.dart
        //
        // `fromBoutique` changes the transform itself, not only the numbers:
        // it drops the height and the padding. Warming without it would warm
        // a different file even with the same size.
        expectSameUrl(
          kind: 'boutique banner',
          prefetchWidth: () => 1.sw,
          prefetchHeight: () => ImageFetch.boutiqueBannerH.h,
          displayWidth: () => 1.sw,
          displayHeight: () => ImageFetch.boutiqueBannerH.h,
          fromBoutique: true,
        );
      }),
    );
  });

  testWidgets('the home card is a second size, and is known not to be warmed', (
    WidgetTester tester,
  ) async {
    // product_item builds a different slider when fromHomePage, and it shows
    // 200x250 where the listing shows 200x290. One prefetch cannot serve both,
    // so this records which one is warmed rather than pretending they agree.
    await tester.pumpWidget(
      harness((BuildContext context) {
        final String listing = addSuitableWidthAndHeightToImage(
          imageUrl: stored,
          width: ImageFetch.listingCardW.w,
          height: ImageFetch.listingCardH.h,
        );
        final String home = addSuitableWidthAndHeightToImage(
          imageUrl: stored,
          width: ImageFetch.homeCardW.w,
          height: ImageFetch.homeCardH.h,
        );
        expect(
          listing,
          isNot(home),
          reason:
              'if these ever become equal the two constants have been '
              'collapsed by mistake',
        );
      }),
    );
  });

  testWidgets('the transform keeps the whole path when "upload" repeats', (
    WidgetTester tester,
  ) async {
    // The split used to drop everything after the second marker, so a url
    // built on a base that already ends in /image/upload came back cut.
    await tester.pumpWidget(
      harness((BuildContext context) {
        const String doubled =
            'https://media.test/image/upload/v1/image/upload/product/abc.jpg';
        final String out = addSuitableWidthAndHeightToImage(
          imageUrl: doubled,
          width: 200.w,
          height: 290.h,
        );
        expect(out, endsWith('/product/abc.jpg'));
      }),
    );
  });
}
