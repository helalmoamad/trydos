/// شاشة المكالمة — لوحا XD `Chat home / Call – 1` (شخصٌ واحد) و`– 3` (اثنان).
///
/// نقلٌ لـ`web_design/components/DemoApp1/screens/CallScreen.tsx` على فرع
/// `development`:
///
/// > صفحةٌ سوداء:
/// >
/// >   * الشيفرون الرماديّ (خطّ 3، مقاس 8×20 عند (20، 65))، وعلامةُ إضافة
/// >     شخصٍ 25×25 عند (385، 63) — رماديّةٌ، وزرقاءُ بعد إضافة شخص (`– 3`)؛
/// >   * الصورة 200×200 بزاوية 12 وخطّ `#388CFF` 1، وظلّ 0 10 15 (أبيضُ
/// >     بـ20%)، موسَّطةً عند y=190. ومع شخصين: 150×150 لكلٍّ عند x=55 و225،
/// >     والثانيةُ بظلّ ‎-3 3 10‎ (أسودُ بـ20%)؛
/// >   * الاسم SF Pro Rounded 20 `#D3D3D3` على خطّ الأساس 427، والرقم
/// >     SF Pro Rounded Light 14 `#8D8D8D` على 450، موسَّطين تحت الصورة؛
/// >   * حالةُ المكالمة: هاتفٌ 25 عند y=511 وكلماتُها على خطّ الأساس 559 —
/// >     رماديّةٌ «Calling …»، ثمّ زرقاءُ «Rining …» (إملاءُ الملفّ)، ثمّ
/// >     خضراءُ بالمؤقّت «03:44». الملفُّ يرصّ الثلاثةَ، والشاشةُ تعرضها
/// >     واحدةً بعد أخرى؛
/// >   * وفي الأسفل (y=825): الميكروفون عند x=50، والهاتفُ الأحمر عند 203
/// >     ومعه «End Call» على خطّ الأساس 873، والكاميرا عند 355. والملفُّ يرصّ
/// >     حالتَي كلّ مفتاح، والشاشةُ ترسم العاملة.
///
/// والحالاتُ تتعاقب وحدَها: ثانيتان «Calling …» ثمّ ثانيتان «Rining …» ثمّ
/// يبدأ المؤقّتُ من [DemoCallTimings.start] ويتقدّم كلَّ ثانية — كما في
/// الويب.
///
/// شكلٌ خالص: لا يعرف بلوكاً ولا مكالمةً حقيقيّة. والحاضنةُ تمرّر الصورتين
/// والاسمَ والرقم، وتتلقّى «أنهِ المكالمة».
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:trydos/common/constant/design/xd_design.dart';
import 'package:trydos/features/chat/presentation/pages/conversation_design.dart';
import 'package:trydos/features/chat/presentation/pages/profile_page_design.dart';

/// أزمنةُ تعاقب الحالات، كما يكتبها الويب.
abstract class DemoCallTimings {
  /// كم تبقى كلُّ حالةٍ قبل التالية.
  static const Duration step = Duration(seconds: 2);

  /// المؤقّتُ حين تصير المكالمةُ حيّة — `CALL_TIMER_START` = 03:44.
  static const int start = 3 * 60 + 44;
}

/// أين وصلت المكالمة.
enum CallStateV2 { calling, ringing, live }

class CallScreenV2 extends StatefulWidget {
  const CallScreenV2({
    super.key,
    required this.name,
    required this.phone,
    required this.photo,
    required this.secondPhoto,
    required this.onEnd,
    this.onBack,
  });

  final String name;
  final String phone;

  /// صورةُ المتّصل — تُبنى خارجاً.
  final Widget photo;

  /// صورةُ الثاني، تظهر بعد لمس علامة «أضف شخصاً».
  final Widget secondPhoto;

  final VoidCallback onEnd;
  final VoidCallback? onBack;

  @override
  State<CallScreenV2> createState() => _CallScreenV2State();
}

class _CallScreenV2State extends State<CallScreenV2> {
  bool _second = false;
  bool _mic = true;
  bool _camera = true;

  CallStateV2 _state = CallStateV2.calling;
  int _seconds = DemoCallTimings.start;

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _advance();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// «تتّصل» ← «يرنّ» ← حيّة، ثمّ المؤقّتُ يتقدّم.
  void _advance() {
    _timer?.cancel();
    if (_state == CallStateV2.live) {
      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (Timer _) => setState(() => _seconds++),
      );
      return;
    }
    _timer = Timer(DemoCallTimings.step, () {
      if (!mounted) return;
      setState(() {
        _state = _state == CallStateV2.calling
            ? CallStateV2.ringing
            : CallStateV2.live;
      });
      _advance();
    });
  }

  /// الثواني بصيغة «03:44».
  static String _clock(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:'
      '${(s % 60).toString().padLeft(2, '0')}';

  /// خطوطُ الأساس التي يبني عليها الملفّ.
  static double get _nameTop => ContactDesign.sfTop(427, 20, 24);
  static double get _phoneTop => ContactDesign.sfTop(450, 14, 17);
  static double get _stateTop => ContactDesign.sfTop(559, 14, 17);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ChatDesign.callPage,
      body: SafeArea(
        child: Stack(
          children: <Widget>[
            SingleChildScrollView(
              child: Column(
                children: <Widget>[
                  _topBar(),
                  SizedBox(height: (190 - 86.5).h),
                  _people(),
                  SizedBox(height: (511 - (_phoneTop + 17)).h),
                  _stateLine(),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: (Xd.designH - (ContactDesign.sfTop(873, 14, 17) + 17)).h,
              child: _controls(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.only(left: 18.5.w, top: (63.5 - 50).h),
          child: GestureDetector(
            onTap: widget.onBack ?? widget.onEnd,
            behavior: HitTestBehavior.opaque,
            child: const XdIcon('callBackGrey', width: 11, height: 23),
          ),
        ),
        const Spacer(),
        Padding(
          padding: EdgeInsets.only(right: (430 - 410).w, top: (63 - 50).h),
          child: GestureDetector(
            onTap: () => setState(() => _second = !_second),
            behavior: HitTestBehavior.opaque,
            child: XdIcon(
              _second ? 'addPersonBlue' : 'addPersonGrey',
              width: 25,
            ),
          ),
        ),
      ],
    );
  }

  /// شخصٌ واحدٌ بصورةٍ 200، أو اثنان بصورتين 150 بينهما 20.
  Widget _people() {
    if (!_second) {
      return _person(
        photo: widget.photo,
        size: 200,
        shadow: const BoxShadow(
          color: Color(0x33FFFFFF),
          offset: Offset(0, 10),
          blurRadius: 15,
        ),
        nameGap: _nameTop - 390,
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _person(
          photo: widget.photo,
          size: 150,
          shadow: const BoxShadow(
            color: Color(0x33FFFFFF),
            offset: Offset(0, 10),
            blurRadius: 15,
          ),
          nameGap: _nameTop - 340,
        ),
        SizedBox(width: 20.w),
        _person(
          photo: widget.secondPhoto,
          size: 150,
          shadow: const BoxShadow(
            color: Color(0x33000000),
            offset: Offset(-3, 3),
            blurRadius: 10,
          ),
          nameGap: _nameTop - 340,
        ),
      ],
    );
  }

  Widget _person({
    required Widget photo,
    required double size,
    required BoxShadow shadow,
    required double nameGap,
  }) {
    return SizedBox(
      width: size.w,
      child: Column(
        children: <Widget>[
          Container(
            width: size.w,
            height: size.w,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12.r),
              boxShadow: <BoxShadow>[shadow],
            ),
            // الخطُّ فوق الصورة لا تحتها، وإلّا قُصّ عند الزوايا.
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: ChatDesign.callBlue),
            ),
            child: photo,
          ),
          SizedBox(height: nameGap.h),
          _sf(widget.name, 20, FontWeight.w400, ChatDesign.callName, 24),
          SizedBox(height: (_phoneTop - (_nameTop + 24)).h),
          _sf(widget.phone, 14, FontWeight.w300, XdColors.grey, 17),
        ],
      ),
    );
  }

  Widget _stateLine() {
    final ({String icon, String text}) now = switch (_state) {
      CallStateV2.calling => (icon: 'callPhoneGrey', text: 'Calling …'),
      CallStateV2.ringing => (icon: 'callPhoneBlue', text: 'Rining …'),
      CallStateV2.live => (icon: 'callPhoneGreen', text: _clock(_seconds)),
    };

    return Column(
      children: <Widget>[
        XdIcon(now.icon, width: 25),
        SizedBox(height: (_stateTop - 536).h),
        _sf(now.text, 14, FontWeight.w300, XdColors.grey, 17),
      ],
    );
  }

  Widget _controls() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.only(left: 50.w),
          child: _switch(
            on: _mic,
            onIcon: 'micOn',
            offIcon: 'micOff',
            width: 25,
            onTap: () => setState(() => _mic = !_mic),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(left: (203 - 75).w),
          child: GestureDetector(
            onTap: widget.onEnd,
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              width: 25.w,
              child: Column(
                children: <Widget>[
                  const XdIcon('endCall', width: 25),
                  SizedBox(height: (ContactDesign.sfTop(873, 14, 17) - 850).h),
                  _sf('End Call', 14, FontWeight.w300, XdColors.red, 17),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(left: (355 - 228).w),
          child: _switch(
            on: _camera,
            onIcon: 'camOn',
            offIcon: 'camOff',
            width: 34,
            onTap: () => setState(() => _camera = !_camera),
          ),
        ),
      ],
    );
  }

  Widget _switch({
    required bool on,
    required String onIcon,
    required String offIcon,
    required double width,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: XdIcon(on ? onIcon : offIcon, width: width, height: 25),
    );
  }

  /// سطرُ SF Pro Rounded بتباعدِ الملفّ `0.01em`.
  Widget _sf(
    String text,
    double size,
    FontWeight weight,
    Color color,
    double lineHeight,
  ) {
    return Text(
      text,
      textAlign: TextAlign.center,
      maxLines: 1,
      softWrap: false,
      style: TextStyle(
        fontFamily: weight == FontWeight.w300
            ? 'SF-Pro-Rounded-Light'
            : 'SF-Pro-Rounded-Regular',
        fontSize: size.sp,
        height: lineHeight / size,
        leadingDistribution: TextLeadingDistribution.even,
        letterSpacing: size * 0.01,
        color: color,
      ),
    );
  }
}
