/// مُضيفُ صفحة الدخول: يختار نسختَها بحسب [kNewLoginReady].
///
/// > **مؤقّتٌ، وبابُ التصميم القديم الوحيد في هذا الفرع.**
/// >
/// > `new_design` فرعٌ بلا تصميمٍ قديم — إلّا الدخول: أُعيدت
/// > [RegistrationPage] وحدَها كي تُرفع نسخةُ تجربةٍ للدردشة والملفّ
/// > الشخصيّ والمحفظة بتصميمها الجديد، بينما يُستكمل الدخولُ الجديد.
/// >
/// > وحين يستقرّ: يُبدَّل المفتاحُ إلى `true` ويُجرَّب، ثمّ **يُحذف هذا
/// > الملفُّ ومعه المفتاحُ وصفحةُ الدخول القديمة**، ويُنادي الطريقُ
/// > [RegistrationPageV2] مباشرةً كما كان.
///
/// وما بقي على الجديد قبل تشغيله: `QuickPreviewV2` و`CountryPickerV2`
/// مبنيّان ولم يُوصَلا بالمسار، ولم يُفتح شيءٌ منه على جهاز.
library;

import 'package:flutter/material.dart';

import 'package:trydos/features/authentication/presentation/pages/auth_v2/registration_page_v2.dart';
import 'package:trydos/features/authentication/presentation/pages/first_registeration_page.dart';
import 'package:trydos/main.dart' show kNewLoginReady;

/// صفحةُ الدخول بالتصميم المُشغَّل.
Widget registrationPage({Key? key, bool? fromLogOut = false}) => kNewLoginReady
    ? RegistrationPageV2(key: key, fromLogOut: fromLogOut)
    : RegistrationPage(key: key, fromLogOut: fromLogOut);
