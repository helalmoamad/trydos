/// قشرةُ نسخة الديمو — تصميمٌ بلا باك.
///
/// ## ما هي
///
/// نسخةٌ يراها الأدمنُ ليعتمد التصميم: ألواحُ XD نفسُها بصورها وأيقوناتها
/// ونصوصها وحركاتها، والمحتوى عيّنةٌ ثابتةٌ منقولةٌ من ديمو الويب
/// (`web_design/components/DemoApp/`).
///
/// ## لماذا مدخلٌ منفصل
///
/// تُشغَّل من `lib/main_demo.dart` لا من `lib/main.dart`. فلا تمرّ بـ
/// `configureDependencies()` ولا بـ`dotenv` ولا بـ`HydratedStorage`: **لا
/// `Dio` يُبنى، ولا بلوك، ولا رمزَ دخولٍ يُقرأ**. فالطلبُ إلى الخادم ممتنعٌ
/// بالبناء لا بالاتّفاق — ولا يحتاج الأمرُ رايةً يسهو عنها أحد.
///
/// ## ولماذا لا تُعاد كتابةُ شاشة
///
/// الشاشاتُ هنا تُركّب **ودجاتِ التصميم نفسَها** التي يستعملها التطبيق
/// الحقيقيّ — `ChatRowFaceV2` و`ConversationHeader` وأخواتُها، وهي ٧١ من ٧٤
/// ملفّاً لا تعرف بلوكاً. فالفرقُ بين النسختين حاوٍ رفيعٌ فوق الودجت: هنا
/// ثابتٌ، وهناك حالةُ بلوك.
///
/// ولهذا يومَ يُعتمد التصميمُ ويُربط قسمٌ بالخادم لا يُرمى سطرُ تصميمٍ واحد:
/// يُكتب فوقه حاوٍ ثانٍ، كما كُتب `chat_card.dart` فوق `ChatRowFaceV2`.
library;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:trydos/common/constant/design/constant_design.dart';
import 'package:trydos/config/theme/app_theme.dart';
import 'package:trydos/demo/demo_screens/demo_auth_screen.dart';
import 'package:trydos/demo/demo_screens/demo_chat_list_screen.dart';
import 'package:trydos/demo/demo_screens/demo_contact_screens.dart';
import 'package:trydos/demo/demo_screens/demo_conversation_screen.dart';
import 'package:trydos/demo/demo_screens/demo_profile_screens.dart';
import 'package:trydos/features/app/app_widgets/nav_v2/app_bottom_nav_v2.dart';

/// شاشاتُ الديمو وعناوينُها — مرآةُ `DEMO_SCREENS` في `demoRoutes.ts`.
///
/// والجدولُ هو مصدرُ التنقّل كما في الويب: القشرةُ ترسم الشاشةَ من هنا، لا
/// من ملفّ مسارٍ لكلٍّ منها.
enum DemoScreen {
  chat('chat'),
  chatConversation('chat/conversation'),
  chatContact('chat/contact'),
  chatCall('chat/call'),
  settings('settings'),
  settingsPhoto('settings/photo'),
  settingsClientId('settings/client-id'),
  settingsProfile('settings/profile'),
  settingsProfileClientInfo('settings/profile/client-info'),
  settingsProfilePersonalInfo('settings/profile/personal-info'),
  settingsProfileBody('settings/profile/body'),
  settingsProfileAddress('settings/profile/address'),
  settingsProfileAddressNew('settings/profile/address/new');

  const DemoScreen(this.path);

  /// العنوانُ كما يكتبه `demoRoutes.ts` — كي تُقارَن الشاشتان باسمٍ واحد.
  final String path;
}

class DemoApp extends StatelessWidget {
  const DemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      // مقاسُ التطبيق الحقيقيّ نفسُه، فما يُضبط هنا يُضبط هناك.
      designSize: kDesignSize,
      minTextAdapt: true,
      builder: (BuildContext context, Widget? child) => MaterialApp(
        title: 'Trydos — Design Demo',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        // الترجمةُ من `EasyLocalization` في `main_demo.dart`.
        //
        // وبدونها تنادي ودجاتُ التصميم `tr()` فتُعيد **المفتاحَ نفسَه**،
        // فتمتلئ الشاشةُ بـ`send_photo` و`media_files`. انظر وثيقةَ المدخل.
        locale: context.locale,
        supportedLocales: context.supportedLocales,
        localizationsDelegates: context.localizationDelegates,
        home: const DemoHome(),
      ),
    );
  }
}

/// القشرةُ التي تُبدّل الشاشات.
class DemoHome extends StatefulWidget {
  const DemoHome({super.key});

  @override
  State<DemoHome> createState() => _DemoHomeState();
}

class _DemoHomeState extends State<DemoHome> {
  DemoScreen _screen = DemoScreen.chat;

  /// يبدأ الديمو بتسجيل الدخول ثمّ يدخل التطبيق — كما يفعل ديمو الويب
  /// (`feat(demo): open on the login, then the country picker, then the page`).
  ///
  /// فيرى الأدمنُ التسلسلَ من أوّله: المعاينةُ السريعة، ومنتقي الدولة،
  /// و«ابدأ»، والشروط، والهاتف، والرمز، والنجاح — ثمّ التطبيق.
  bool _inAuth = true;

  void _go(DemoScreen next) => setState(() => _screen = next);

  /// جذرٌ: شاشةٌ يخرج منها زرُّ الرجوع من التطبيق.
  bool get _isRoot =>
      _screen == DemoScreen.chat || _screen == DemoScreen.settings;

  /// إلى أين يرجع زرُّ الرجوع من كلّ شاشة.
  ///
  /// وكان الرجوعُ يُغلق التطبيقَ من أيّ موضع: لا `PopScope` في القشرة،
  /// فالضغطُ يصل إلى المُوجِّه ولا شيءَ فوقه ليُسحب.
  static DemoScreen _parentOf(DemoScreen screen) => switch (screen) {
    DemoScreen.chatConversation => DemoScreen.chat,
    DemoScreen.chatContact => DemoScreen.chatConversation,
    DemoScreen.chatCall => DemoScreen.chatConversation,
    DemoScreen.settingsProfile => DemoScreen.settings,
    DemoScreen.settingsPhoto => DemoScreen.settings,
    DemoScreen.settingsClientId => DemoScreen.settings,
    DemoScreen.settingsProfileClientInfo => DemoScreen.settingsProfile,
    DemoScreen.settingsProfilePersonalInfo => DemoScreen.settingsProfile,
    DemoScreen.settingsProfileBody => DemoScreen.settingsProfile,
    DemoScreen.settingsProfileAddress => DemoScreen.settingsProfile,
    DemoScreen.settingsProfileAddressNew => DemoScreen.settingsProfileAddress,
    DemoScreen.chat || DemoScreen.settings => screen,
  };

  /// خانةُ الشريط السفليّ التي تخصّ الشاشةَ الحاليّة، أو `null` لشاشةٍ تحته.
  ///
  /// والترتيبُ ترتيبُ التطبيق: الرئيسيّة · البحث · السلّة · الدردشة · الملفّ.
  int? get _navIndex => switch (_screen) {
    DemoScreen.chat => 3,
    DemoScreen.settings => 4,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    // تسجيلُ الدخول يملأ الشاشة: لا شريطَ سفليَّ تحته، كما في التطبيق.
    if (_inAuth) {
      return DemoAuthScreen(onFinished: () => setState(() => _inAuth = false));
    }
    return PopScope(
      // جذرٌ وحدَه يُغلق التطبيق — وما سواه يرجع إلى ما فوقه.
      canPop: _isRoot,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) _go(_parentOf(_screen));
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        extendBody: true,
        body: _body(),
        // الشريطُ السفليُّ **للجذرين وحدَهما**.
        //
        // فشاشةُ المحادثة يُغطّي أسفلَها حقلُ الكتابة، وصفحاتُ البروفايل
        // الداخليّةُ تُفتح مساراتٍ فوق التبويب فلا شريطَ تحتها — كما في
        // التطبيق. وكان يظهر في كلّ شاشة.
        bottomNavigationBar: !_isRoot
            ? null
            : AppBottomNavV2(
                active: _navIndex,
                labels: const <String>[
                  'Home',
                  'Search',
                  'Cart',
                  'Chat',
                  'Profile',
                ],
                resetKey: _screen,
                chatCount: 2,
                onSelect: (int index) => _go(switch (index) {
                  4 => DemoScreen.settings,
                  _ => DemoScreen.chat,
                }),
              ),
      ),
    );
  }

  Widget _body() {
    return switch (_screen) {
      DemoScreen.chat => DemoChatListScreen(onOpenConversation: _go),
      DemoScreen.chatConversation => DemoConversationScreen(
        onBack: () => _go(DemoScreen.chat),
        onOpenContact: () => _go(DemoScreen.chatContact),
        onCall: () => _go(DemoScreen.chatCall),
      ),
      DemoScreen.chatContact => DemoContactScreen(
        onBack: () => _go(DemoScreen.chatConversation),
        onCall: () => _go(DemoScreen.chatCall),
      ),
      DemoScreen.chatCall => DemoCallScreen(
        onEnd: () => _go(DemoScreen.chatConversation),
      ),

      // الملفّ الشخصيّ — صفحاتُ `profile_v2` كما هي.
      DemoScreen.settings => DemoProfileTabScreen(go: _go),
      DemoScreen.settingsProfile => DemoProfileMenuScreen(go: _go),
      DemoScreen.settingsPhoto => const DemoPhotoScreen(),
      DemoScreen.settingsClientId => const DemoClientIdScreen(),
      DemoScreen.settingsProfileClientInfo => DemoClientInfoScreen(go: _go),
      DemoScreen.settingsProfilePersonalInfo => const DemoPersonalInfoScreen(),
      DemoScreen.settingsProfileBody => const DemoBodyScreen(),
      DemoScreen.settingsProfileAddress => DemoAddressListScreen(go: _go),

      // الشاشاتُ التاليةُ تُضاف واحدةً واحدةً بترتيب `DEMO_SCREENS`.
      _ => _DemoNotYet(screen: _screen, onBack: () => _go(DemoScreen.chat)),
    };
  }
}

/// شاشةٌ لم تُنقل بعد — تقول أيَّ لوحٍ تنتظر، ولا تدّعي أنّها التصميم.
class _DemoNotYet extends StatelessWidget {
  const _DemoNotYet({required this.screen, required this.onBack});

  final DemoScreen screen;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              screen.path,
              style: TextStyle(fontSize: 16.sp, color: Colors.black54),
            ),
            SizedBox(height: 12.h),
            TextButton(onPressed: onBack, child: const Text('back')),
          ],
        ),
      ),
    );
  }
}
