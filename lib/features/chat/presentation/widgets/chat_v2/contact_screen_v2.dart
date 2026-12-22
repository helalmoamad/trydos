/// شاشة جهة الاتصال — لوح XD `Home Page – 45`.
///
/// نقلٌ لـ`web_design/components/DemoApp1/screens/ContactScreen.tsx` على فرع
/// `development`:
///
/// > صفحة بيضاء بلا شريط ترويسة:
/// >
/// >   * الشيفرون الأزرق (خطّ 3، مقاس 8×20 عند (20، 65)) يمرّ مع الصفحة؛
/// >   * الصورة 131×150 بزاوية 30 وخطّ بنفسجيّ 1، موسَّطةً عند y=102؛
/// >   * الاسم 16 Medium على خطّ الأساس 280، والرقم 16 Regular على 304،
/// >     كلاهما موسَّط؛
/// >   * «Call» و«Video» و«Search»: أيقوناتٌ 26 عند y=358 في ثلاثة أعمدةٍ
/// >     عرضُ كلٍّ 133 من x=16.5، وكلماتُها 13 Medium على خطّ الأساس 405؛
/// >   * ثلاثةُ صفوفٍ 406×60 (`#FCFCFC`، زاوية 15) من y=458، بينها 2:
/// >     أيقونةٌ 18 عند x=24، والكلماتُ 14 Regular عند x=54 على خطّ الأساس
/// >     35، و«ALWAYS» تنتهي قبل حافّة الصفّ اليمنى بـ6؛
/// >   * «Enable Call» و«Desible Call» (إملاءُ الملفّ)، SF Pro Rounded 12 على
/// >     خطّي الأساس 670 و686، تنتهيان عند x=408؛
/// >   * «Delete Chat» (x=79) و«Block» (x=240) و«Share»، SF Pro Rounded 12
/// >     على خطّ الأساس 814، وأيقوناتٌ 25 عند y=768؛ و«UnBlock» تحت «Block»،
/// >     أيقونتُها الرماديّة عند y=829 وكلمتُها على خطّ الأساس 875.
///
/// **والملفّ يرصّ الحالتين** — مفتاحَ المكالمة، والحظرَ وفكَّه — ليُظهرهما
/// معاً. والشاشة تعرض واحدةً من كلٍّ في موضع الأولى: المفتاحُ «Desible Call»
/// ما دامت المكالماتُ مسموحة، و«Enable Call» بعد منعها؛ و«Block» بالعلامة
/// الحمراء حتى يُحظَر، ثمّ العلامةُ الرماديّةُ و«UnBlock». واللمسُ يقلب كلاً.
///
/// وحركةُ القلب من الملفّ: تلاشٍ وارتفاعُ 4 في 160ms بمنحنى `easeOut`.
///
/// شكلٌ خالص: لا يعرف بلوكاً ولا نموذجَ محادثة — الحاضنةُ تقرأ وتمرّر، كما
/// تفعل مع بقيّة ودجات `chat_v2`.
library;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:trydos/common/constant/design/xd_design.dart';
import 'package:trydos/features/chat/presentation/pages/profile_page_design.dart';

/// صفٌّ من صفوف الإعدادات الثلاثة.
typedef ContactRowV2 = ({String icon, String label, String? value});

class ContactScreenV2 extends StatelessWidget {
  const ContactScreenV2({
    super.key,
    required this.name,
    required this.phone,
    required this.initials,
    required this.photo,
    required this.callsDisabled,
    required this.blocked,
    required this.onBack,
    required this.onCall,
    required this.onVideo,
    required this.onSearch,
    required this.onToggleCalls,
    required this.onToggleBlock,
    this.onRow,
    this.onDeleteChat,
    this.onShare,
    this.rows = _defaultRows,
  });

  final String name;
  final String phone;

  /// حرفان يُرسمان في مربّع `#F8F8F8` حين لا صورة.
  final String initials;

  /// صورة المحادث — تُبنى خارجاً، أو `null` فيُرسم المربّع.
  final Widget? photo;

  /// المكالماتُ ممنوعةٌ مع هذا المحادث: يصير المفتاحُ «Enable Call».
  final bool callsDisabled;

  final bool blocked;

  final VoidCallback onBack;
  final VoidCallback onCall;
  final VoidCallback onVideo;

  /// الملفّ يفتح المحادثةَ وبحثُ رسائلها مرفوع.
  final VoidCallback onSearch;

  final VoidCallback onToggleCalls;
  final VoidCallback onToggleBlock;

  final void Function(int index)? onRow;
  final VoidCallback? onDeleteChat;
  final VoidCallback? onShare;

  /// صفوفُ الملفّ الثلاثة.
  final List<ContactRowV2> rows;

  static const List<ContactRowV2> _defaultRows = <ContactRowV2>[
    (icon: 'rowMedia', label: 'Media & Files', value: null),
    (icon: 'rowGallery', label: 'Save To Gallery', value: 'ALWAYS'),
    (icon: 'rowGallery', label: 'Notification', value: 'ALWAYS'),
  ];

  /// حركةُ الملفّ حين تُبدَّل كلمةٌ أو علامةٌ بأختها.
  static const Duration _flip = Duration(milliseconds: 160);

  /// خطُّ أساس كلمات الأفعال الثلاثة، وأعلى صفّها.
  static const double _actionsTop = 358;
  static double get _labelTop => ContactDesign.textTop(405, 13);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // الشيفرون 8×20 عند (20، 65) — ويمرّ مع الصفحة لا يثبت فوقها.
              Padding(
                padding: EdgeInsets.only(left: 18.5.w, top: (63.5 - 50).h),
                child: GestureDetector(
                  onTap: onBack,
                  behavior: HitTestBehavior.opaque,
                  child: const XdIcon('contactBackBlue', width: 8, height: 20),
                ),
              ),

              _photo(),
              SizedBox(height: (ContactDesign.textTop(280, 16) - 252).h),
              _centered(name, 16, 'Quicksand-Medium'),
              SizedBox(
                height:
                    (ContactDesign.textTop(304, 16) -
                            ContactDesign.textBottom(280, 16))
                        .h,
              ),
              _centered(phone, 16, 'Quicksand-Regular'),

              SizedBox(
                height: (_actionsTop - ContactDesign.textBottom(304, 16)).h,
              ),
              _actions(),

              SizedBox(
                height: (458 - (_labelTop + ContactDesign.lineBox(13))).h,
              ),
              for (int i = 0; i < rows.length; i++) ...<Widget>[
                if (i > 0) SizedBox(height: 2.h),
                _row(rows[i], i),
              ],

              _callSwitch(),
              _bottomActions(),
              SizedBox(height: 60.h),
            ],
          ),
        ),
      ),
    );
  }

  /// الصورة 131×150 بزاوية 30 وخطٍّ بنفسجيٍّ فوقها.
  ///
  /// والخطُّ `foregroundDecoration` لا `decoration`: تحت الصورة يُقَصّ عند
  /// الزوايا.
  Widget _photo() {
    return Align(
      child: Container(
        width: 131.w,
        height: 150.h,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: photo == null ? XdColors.field : null,
          borderRadius: BorderRadius.circular(30.r),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30.r),
          border: Border.all(color: XdColors.purple),
        ),
        child:
            photo ??
            Padding(
              padding: EdgeInsets.only(top: ContactDesign.textTop(85, 28).h),
              child: SizedBox(
                width: double.infinity,
                child: DesignText(
                  initials,
                  size: 28,
                  family: 'Quicksand-Medium',
                  center: true,
                ),
              ),
            ),
      ),
    );
  }

  Widget _centered(String text, double size, String family) => SizedBox(
    width: double.infinity,
    child: DesignText(text, size: size, family: family, center: true),
  );

  /// الأعمدةُ الثلاثة من x=16.5 إلى 14.5 عن اليمين.
  Widget _actions() {
    return Padding(
      padding: EdgeInsets.only(left: 16.5.w, right: 14.5.w),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _action('chatHeaderCall', 'Call', onCall),
          _action('chatHeaderVideo', 'Video', onVideo),
          _action('contactSearch', 'Search', onSearch),
        ],
      ),
    );
  }

  Widget _action(String icon, String label, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: <Widget>[
            XdIcon(icon, width: 26),
            SizedBox(height: (_labelTop - _actionsTop - 26).h),
            DesignText(
              label,
              size: 13,
              family: 'Quicksand-Medium',
              letterSpacing: 0.13,
            ),
          ],
        ),
      ),
    );
  }

  /// صفٌّ 406×60 بزاوية 15 ولون `#FCFCFC`.
  Widget _row(ContactRowV2 row, int index) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: ContactDesign.rowX.w),
      child: GestureDetector(
        onTap: onRow == null ? null : () => onRow!(index),
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: ContactDesign.rowHeight.h,
          decoration: BoxDecoration(
            color: XdColors.card,
            borderRadius: BorderRadius.circular(ContactDesign.rowRadius.r),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: EdgeInsets.only(left: 12.w, top: 21.h),
                child: XdIcon(row.icon, width: 18),
              ),
              Padding(
                padding: EdgeInsets.only(
                  left: (54 - 24 - 18).w,
                  top: ContactDesign.textTop(35, 14).h,
                ),
                child: DesignText(
                  row.label,
                  size: 14,
                  family: 'Quicksand-Regular',
                ),
              ),
              const Spacer(),
              if (row.value != null)
                Padding(
                  padding: EdgeInsets.only(
                    right: 6.w,
                    top: ContactDesign.textTop(35, 14).h,
                  ),
                  child: DesignText(
                    row.value!,
                    size: 14,
                    family: 'Quicksand-Regular',
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// سطرا الملفّ بـSF Pro Rounded، والمفتاحُ يأخذ أوّلَهما.
  ///
  /// والثاني يبقى فارغاً كي تحتفظ الكتلةُ تحته بموضعها — كما يفعل الملفّ.
  Widget _callSwitch() {
    return Padding(
      padding: EdgeInsets.only(
        top: (ContactDesign.sfTop(670, 12, 17) - 642).h,
        right: (430 - 408).w,
      ),
      child: SizedBox(
        height: 34.h,
        width: double.infinity,
        child: Align(
          alignment: Alignment.topRight,
          child: _Flip(
            flipKey: callsDisabled,
            child: GestureDetector(
              onTap: onToggleCalls,
              behavior: HitTestBehavior.opaque,
              child: _sf(
                callsDisabled ? 'Enable Call' : 'Desible Call',
                XdColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// «Delete Chat» و«Block» و«Share» على خطّ الأساس 814.
  Widget _bottomActions() {
    return Padding(
      padding: EdgeInsets.only(
        top: (768 - (ContactDesign.sfTop(670, 12, 17) + 34)).h,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _bottom(
            icon: 'deleteChat',
            label: 'Delete Chat',
            color: ContactDesign.greyText,
            left: 61,
            width: 125 - 61,
            iconLeft: 79 - 61,
            onTap: onDeleteChat,
          ),
          // «UnBlock» تأخذ موضعَ «Block» نفسَه؛ والملفّ يرسمها أخفضَ ليُظهر
          // الحالتين معاً لا غير.
          Padding(
            padding: EdgeInsets.only(left: (238 - 125).w),
            child: SizedBox(
              width: (268 - 238).w,
              child: _Flip(
                flipKey: blocked,
                child: _bottom(
                  icon: blocked ? 'blockGrey' : 'blockRed',
                  label: blocked ? 'UnBlock' : 'Block',
                  color: XdColors.red,
                  left: 0,
                  width: 30,
                  iconLeft: 2,
                  onTap: onToggleBlock,
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(
              left: (339 - 268).w,
              top: (ContactDesign.sfTop(814, 12, 17) - 768).h,
            ),
            child: GestureDetector(
              onTap: onShare,
              behavior: HitTestBehavior.opaque,
              child: _sf('Share', XdColors.ink),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottom({
    required String icon,
    required String label,
    required Color color,
    required double left,
    required double width,
    required double iconLeft,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsets.only(left: left.w),
        child: SizedBox(
          width: width.w,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: EdgeInsets.only(left: iconLeft.w),
                child: XdIcon(icon, width: 25),
              ),
              SizedBox(
                height: (ContactDesign.sfTop(814, 12, 17) - (768 + 25)).h,
              ),
              SizedBox(
                width: double.infinity,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: _sfStyle(color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sf(String text, Color color) =>
      Text(text, maxLines: 1, style: _sfStyle(color));

  /// سطرُ SF Pro Rounded 12 بارتفاع 17 وتباعدِ الملفّ `0.01em`.
  static TextStyle _sfStyle(Color color) => TextStyle(
    fontFamily: 'SF-Pro-Rounded-Regular',
    fontSize: 12.sp,
    height: 17 / 12,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: 0.12,
    color: color,
  );
}

/// تبديلٌ قصيرٌ بين حالتين: تلاشٍ وارتفاعُ 4 — حركةُ الملفّ نفسُها.
class _Flip extends StatelessWidget {
  const _Flip({required this.flipKey, required this.child});

  final Object flipKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: ContactScreenV2._flip,
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeOut,
      transitionBuilder: (Widget c, Animation<double> a) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.25),
            end: Offset.zero,
          ).animate(a),
          child: c,
        ),
      ),
      child: KeyedSubtree(key: ValueKey<Object>(flipKey), child: child),
    );
  }
}
