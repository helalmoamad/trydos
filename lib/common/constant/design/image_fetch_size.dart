/// قياسُ طلب الصورة من خادم الوسائط — **مصدرٌ واحدٌ يقرأ منه العرضُ
/// والتحميلُ المسبق**.
///
/// القياسُ جزءٌ من الرابط لا زينةٌ في الويدجت:
/// [addSuitableWidthAndHeightToImage] يكتب في المسار
/// `w_<العرض×1.5>,h_<الطول×1.5>`. فرقمان مختلفان في موضعَي العرض والتسخين
/// يُنتجان **رابطَين مختلفَين**، أي ملفَّين في الكاش: يُنزَّل أحدُهما ويُطلب
/// الآخر، فيُهدر الطلبُ ويُعرض كلُّ شيءٍ بارداً.
///
/// وبطاقةُ المنتج مثالٌ على ما يُخطئ فيه النظر: قياسان لها لا واحد —
/// `200×290` في قائمة المنتجات و`200×250` في الصفحة الرئيسة — لأنّ
/// `product_item.dart` يبني منزلقين مختلفين على شرط `fromHomePage`. فمن قابل
/// التسخينَ بالمنزلق الخطأ ظنَّ بينهما فرقاً وليس. ومن هنا يُقرأ كلُّ قياسٍ
/// باسم شاشته، فلا يُقابَل بغيرها.
///
/// فمن هنا يُقرأ الرقمُ في الموضعين، ومع كلّ قياسٍ **موضعُ عرضه** كي يُراجَع
/// إن تبدّل التصميم.
///
/// والأرقامُ بمقياس اللوح (430 عرضاً)، فيُطبَّق عليها `.w` و`.h` عند
/// الاستعمال — كما في مواضع العرض نفسِها.
library;

abstract class ImageFetch {
  /// بطاقةُ المنتج في **قائمة المنتجات** (البوتيك والتصنيف والبحث).
  ///
  /// العرضُ في `product_listing_with_silder.dart` (موضعان) →
  /// `ProductListingImageWidget(width: 200.w, height: 290.h)`.
  /// وهو ما يُسخّنه `boutique_bloc` بنوع `productListingImages`.
  static const double listingCardW = 200;
  static const double listingCardH = 290;

  /// بطاقةُ المنتج في **الصفحة الرئيسة**.
  ///
  /// العرضُ في `product_listing_3d_slider_optimized.dart` →
  /// `ProductListingImageWidget(width: 200.w, height: 250.h)`. يبنيه
  /// `product_item.dart` حين `fromHomePage`، فهو شاشةٌ أخرى بقياسٍ آخر.
  ///
  /// > ولا تُسخَّن اليوم: تسخينُ الرئيسة يقتصر على لافتة البوتيك. فبطاقاتُ
  /// > منتجات الرئيسة تُطلب باردةً — وهذه فرصةٌ لا عطب.
  static const double homeCardW = 200;
  static const double homeCardH = 250;

  /// صورةُ تفاصيل المنتج.
  ///
  /// العرضُ في `product_details_page_new.dart` →
  /// `ProductDetailsImageWidget(width: 320.w, height: 464.h)`.
  ///
  /// > وصفحةُ التفاصيل القديمة (`product_details_page.dart`) تكتب `320` و
  /// > `464` **بلا** `.w`/`.h`، فرابطُها يخالف هذا على كلّ شاشةٍ لا يساوي
  /// > مقياسُها واحداً. وهي الصفحةُ القديمة، فلم تُمسّ.
  static const double detailsImageW = 320;
  static const double detailsImageH = 464;

  /// أيقونةُ التصنيف الرئيس في شريط المرشّحات.
  ///
  /// العرضُ في `categories_filter_list.dart` → `FilterImage(70.w × 70.h)`.
  static const double categoryIcon = 70;

  /// أيقونةُ التصنيف الفرعيّ.
  ///
  /// العرضُ في `categories_filter_list.dart` → `FilterImage(50.w × 50.h)`.
  /// وأمّا تصنيفُ التصنيفِ الفرعيّ فيُعرض بـ35، فلا يُسخَّن: حزمةٌ واحدةٌ
  /// لا تخدم قياسين.
  static const double subCategoryIcon = 50;

  /// أيقونةُ العلامة التجاريّة في بطاقة المنتج.
  ///
  /// العرضُ في `product_listing_3d_slider_optimized.dart` و
  /// `product_listing_with_silder.dart` → `30.w × 15.h`.
  ///
  /// > وفي ورقة المرشّحات تُعرض `20×20` (`product_listing_filter_list.dart`)
  /// > — قياسٌ ثانٍ لا يخدمه هذا، فتُطلب هناك باردة.
  static const double brandIconW = 30;
  static const double brandIconH = 15;

  /// لافتةُ البوتيك في الصفحة الرئيسة.
  ///
  /// العرضُ في `home_page_boutique_card.dart` → `1.sw × 400.h`. والعرضُ
  /// عرضُ الشاشة في الموضعين، فلا يُثبَّت هنا.
  static const double boutiqueBannerH = 400;
}
