/// تسجيلُ الدخول بالديمو — شاشاتُ `auth_v2` بتسلسلها.
///
/// اثنتان وعشرون شاشةً من ثلاثٍ وعشرين في `auth_v2` نقيّة؛ والمربوطةُ
/// الوحيدةُ هي `RegistrationPageV2` — المُنسِّقُ الذي يقود التسلسلَ ويكلّم
/// `AuthBloc`. فهذا بديلُه: **المنسِّقُ نفسُه بلا بلوك**.
///
/// والتسلسلُ تسلسلُه: معاينةٌ سريعة ← منتقي الدولة ← ابدأ ← الشروط ← الهاتف ←
/// طريقةُ الرمز ← الرمز ← (نتيجةٌ) ← الاسم ← نجاح. وكلُّ خطوةٍ تمرّ عبر
/// [AuthStageV2] كما في التطبيق، فحركاتُ الشعار وانتقالاتُه هي هي.
///
/// ولا تحقّقَ من شيء: أيُّ رقمٍ يمضي، وأيُّ رمزٍ يُقبَل. فالمعروضُ تصميمٌ لا
/// منطقُ حساب.
library;

import 'package:flutter/material.dart';
import 'package:trydos/features/authentication/presentation/pages/auth_v2/auth_stage_v2.dart';
import 'package:trydos/features/authentication/presentation/pages/auth_v2/country_picker_v2.dart';
import 'package:trydos/features/authentication/presentation/pages/auth_v2/enter_phone_screen_v2.dart';
import 'package:trydos/features/authentication/presentation/pages/auth_v2/enter_pin_screen_v2.dart';
import 'package:trydos/features/authentication/presentation/pages/auth_v2/get_started_screen_v2.dart';
import 'package:trydos/features/authentication/presentation/pages/auth_v2/input_name_screen_v2.dart';
import 'package:trydos/features/authentication/presentation/pages/auth_v2/outcome_screen_v2.dart';
import 'package:trydos/features/authentication/presentation/pages/auth_v2/quick_preview_v2.dart';
import 'package:trydos/features/authentication/presentation/pages/auth_v2/select_method_screen_v2.dart';
import 'package:trydos/features/authentication/presentation/pages/auth_v2/success_screen_v2.dart';
import 'package:trydos/features/authentication/presentation/pages/auth_v2/terms_screen_v2.dart';

class DemoAuthScreen extends StatefulWidget {
  const DemoAuthScreen({super.key, required this.onFinished});

  /// يُنادى حين ينتهي التسلسل — فتعود القشرةُ إلى التطبيق.
  final VoidCallback onFinished;

  @override
  State<DemoAuthScreen> createState() => _DemoAuthScreenState();
}

class _DemoAuthScreenState extends State<DemoAuthScreen> {
  AuthStep _step = AuthStep.quickPreview;

  /// إلى الأمام أم إلى الخلف — تقرؤها [AuthStageV2] لتعكس اتّجاه الانتقال.
  bool _forward = true;

  /// مسارُ الدخول: «حسابٌ قائم» أم «عميلٌ جديد» من شاشة «ابدأ».
  AuthFlow _flow = AuthFlow.signIn;

  AuthMethod? _method;
  String _phone = '';
  String _name = '';

  /// عدّادُ إعادة الإرسال — يبدأ من ٦٠ كما في التطبيق ولا يتناقص هنا.
  static const int _secondsLeft = 60;

  void _go(AuthStep next, {bool forward = true}) {
    setState(() {
      _forward = forward;
      _step = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    // `Scaffold` **لازم**: شاشاتُ `auth_v2` لا تحمل واحداً، والمُنسِّقُ
    // الحقيقيُّ `RegistrationPageV2` هو من يضعه حولها. وبلا سلفٍ من
    // `Material` يرسم فلاترُ كلَّ نصٍّ بخطّين أصفرين تحته، وتفشل الودجات
    // التي تطلب `Material` — وهو ما ظهر في أوّل نسخةٍ من الديمو.
    //
    // و`StackFit.expand` كما هناك: الصندوقُ يأخذ حجمَه من أطفاله، وشاشةٌ
    // تُعيد `SizedBox.shrink()` لحظةَ انتقالٍ تجعله صفراً فتبيضّ الشاشة.
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Positioned.fill(
            child: AuthStageV2(
              step: _step,
              forward: _forward,
              child: _screen(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _screen() {
    switch (_step) {
      case AuthStep.quickPreview:
        return QuickPreviewV2(onComplete: () => _go(AuthStep.countryPicker));

      case AuthStep.countryPicker:
        // يُسلّم رمزَ الدولة المختارة؛ ولا يُستعمل هنا — رمزُ الهاتف أدناه
        // ثابتٌ بما ترسمه الألواح.
        return CountryPickerV2(onDone: (String _) => _go(AuthStep.getStarted));

      case AuthStep.getStarted:
        return GetStartedScreenV2(
          onExistingAccount: () {
            _flow = AuthFlow.signIn;
            _go(AuthStep.terms);
          },
          onNewCustomer: () {
            _flow = AuthFlow.signUp;
            _go(AuthStep.terms);
          },
          onLater: widget.onFinished,
          onScanQr: () {},
        );

      case AuthStep.terms:
        return TermsScreenV2(
          onAgree: () => _go(AuthStep.enterPhone),
          onLater: () => _go(AuthStep.getStarted, forward: false),
        );

      case AuthStep.enterPhone:
        return EnterPhoneScreenV2(
          flow: _flow,
          phone: _phone,
          dialCode: '+90',
          flag: '🇹🇷',
          // أيُّ رقمٍ صالحٌ هنا: التصميمُ هو المعروض لا التحقّق.
          valid: _phone.isNotEmpty,
          onPhone: (String value) => setState(() => _phone = value),
          onSubmit: () => _go(AuthStep.selectMethod),
          onClose: () => _go(AuthStep.getStarted, forward: false),
        );

      case AuthStep.selectMethod:
        return SelectMethodScreenV2(
          flow: _flow,
          phone: _phone,
          method: _method,
          onMethod: (AuthMethod picked) {
            _method = picked;
            _go(AuthStep.enterPin);
          },
          onChangeNumber: () => _go(AuthStep.enterPhone, forward: false),
          onClose: () => _go(AuthStep.enterPhone, forward: false),
        );

      case AuthStep.enterPin:
        return EnterPinScreenV2(
          flow: _flow,
          phone: _phone,
          method: _method ?? AuthMethod.whatsapp,
          secondsLeft: _secondsLeft,
          // أيُّ رمزٍ يمضي — ثمّ تُعرَض نتيجةُ المسار الذي اختاره.
          onComplete: (String _) => _go(
            _flow == AuthFlow.signUp
                ? AuthStep.notRegistered
                : AuthStep.alreadyRegistered,
          ),
          onResend: () {},
          onChangeNumber: () => _go(AuthStep.enterPhone, forward: false),
          onChangeMethod: () => _go(AuthStep.selectMethod, forward: false),
          onClose: () => _go(AuthStep.selectMethod, forward: false),
        );

      case AuthStep.notRegistered:
        return OutcomeScreenV2(
          outcome: AuthOutcome.notRegistered,
          phone: _phone,
          onPrimary: () => _go(AuthStep.inputName),
          onCancel: () => _go(AuthStep.getStarted, forward: false),
        );

      case AuthStep.alreadyRegistered:
        return OutcomeScreenV2(
          outcome: AuthOutcome.alreadyRegistered,
          phone: _phone,
          onPrimary: () => _go(AuthStep.loginSuccess),
          onCancel: () => _go(AuthStep.getStarted, forward: false),
        );

      case AuthStep.inputName:
        return InputNameScreenV2(
          name: _name,
          onName: (String value) => setState(() => _name = value),
          onSubmit: () => _go(AuthStep.signupSuccess),
          onClose: () => _go(AuthStep.getStarted, forward: false),
        );

      case AuthStep.loginSuccess:
        return SuccessScreenV2(
          variant: AuthSuccess.login,
          onDone: widget.onFinished,
        );

      case AuthStep.signupSuccess:
        return SuccessScreenV2(
          variant: AuthSuccess.signup,
          name: _name,
          onDone: widget.onFinished,
        );

      case AuthStep.qrLogin:
        // ورقةُ QR تُفتح فوق «ابدأ» في التطبيق، لا خطوةً مستقلّة.
        return GetStartedScreenV2(onLater: widget.onFinished);
    }
  }
}
