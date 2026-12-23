/// شاشاتُ الملفّ الشخصيّ بالديمو — `settings` وما تحته في `DEMO_SCREENS`.
///
/// صفحاتُ `profile_v2` **صفحاتٌ كاملةٌ نقيّة** تأخذ وسائطَ وردودَ نقر، فلا
/// تحتاج هنا إلّا قيمَ [DemoProfile] وتوصيلَ الانتقالات. ولا يُعاد رسمُ شيء:
/// ما يراه الأدمنُ هو ما يراه المستخدمُ في التطبيق المربوط.
///
/// وشاشةُ الصورة كانت الوحيدةَ من الاثنتَي عشرةَ التي تقرأ `PrefsRepository`
/// في إنشائها، فتَرمي حيث لا حاويةَ حقن. وصار لها وسيطُ `photoUrl`: غيابُه
/// يعني «اقرأها من الإعدادات» — سلوكُ التطبيق كما كان — ويمرّره الديمو
/// فارغاً، فيُرسم اللوحُ بلا صورة.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:trydos/demo/demo_app.dart';
import 'package:trydos/demo/demo_data/demo_profile_data.dart';
import 'package:trydos/features/home/presentation/pages/profile_v2/address_list_page_v2.dart';
import 'package:trydos/features/home/presentation/pages/profile_v2/body_page_v2.dart';
import 'package:trydos/features/home/presentation/pages/profile_v2/client_id_page_v2.dart';
import 'package:trydos/features/home/presentation/pages/profile_v2/client_info_page_v2.dart';
import 'package:trydos/features/home/presentation/pages/profile_v2/personal_info_page_v2.dart';
import 'package:trydos/features/home/presentation/pages/profile_v2/photo_page_v2.dart';
import 'package:trydos/features/home/presentation/pages/profile_v2/profile_menu_page_v2.dart';
import 'package:trydos/features/home/presentation/pages/profile_v2/profile_tab_v2.dart';

/// تبويبُ الملفّ الشخصيّ — `settings`.
class DemoProfileTabScreen extends StatelessWidget {
  const DemoProfileTabScreen({super.key, required this.go});

  final void Function(DemoScreen) go;

  @override
  Widget build(BuildContext context) {
    // [ProfileTabV2] تُعيد `ConstrainedBox` و`Column` عاريين — لا `Scaffold`
    // ولا `SafeArea` ولا تمرير؛ وحاضنتُها في التطبيق هي من توفّرها. وبدونها:
    //
    //   * يرتفع أعلى الصفحة تحت شريط الحالة فيتداخل مع الساعة والبطّاريّة؛
    //   * ولا تمرّ الصفحة، فيفيض ما لا يتّسع له الطول — وهو ما أبلغَ عنه
    //     الجهاز: صندوقٌ ارتفاعُه 114.5 يبدأ عند 844.3 على لوحٍ طولُه 923.
    //
    // وبقيّةُ صفحات الملفّ تأخذهما من `XdScreenPage`، وهي وحدَها الشاذّة.
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(child: _tab(context)),
    );
  }

  Widget _tab(BuildContext context) {
    return ProfileTabV2(
      clientId: DemoProfile.clientId,
      // فارغان في الملفّ، فيُرسم نائباهما: «أدخل اسمك !» و«أضف عنواناً !».
      name: DemoProfile.name,
      phone: DemoProfile.phone,
      address: '',
      photo: '',
      ordersValue: '${DemoProfile.orderActions} action',
      walletValue: '${DemoProfile.walletUsd} USD',
      languageName: 'English',
      verified: DemoProfile.emailVerified,
      onOpenCard: () => go(DemoScreen.settingsProfile),
      onOpenQr: () => go(DemoScreen.settingsClientId),
      onOpenPhoto: () => go(DemoScreen.settingsPhoto),
      onOpenOrders: () {},
      onOpenWallet: () {},
      onOpenPromo: (int _) {},
      onRow: (int _) {},
      onOpenAddress: () => go(DemoScreen.settingsProfileAddress),
      onOpenName: () => go(DemoScreen.settingsProfilePersonalInfo),
    );
  }
}

/// قائمةُ الملفّ — `settings/profile`.
class DemoProfileMenuScreen extends StatelessWidget {
  const DemoProfileMenuScreen({super.key, required this.go});

  final void Function(DemoScreen) go;

  @override
  Widget build(BuildContext context) {
    return ProfileMenuPageV2(
      onClientInfo: () => go(DemoScreen.settingsProfileClientInfo),
      onPersonalInfo: () => go(DemoScreen.settingsProfilePersonalInfo),
      onBody: () => go(DemoScreen.settingsProfileBody),
      onAddress: () => go(DemoScreen.settingsProfileAddress),
    );
  }
}

/// بطاقةُ العميل — `settings/client-id`.
class DemoClientIdScreen extends StatelessWidget {
  const DemoClientIdScreen({super.key});

  @override
  Widget build(BuildContext context) => const ClientIdPageV2(
    clientId: DemoProfile.clientId,
    name: DemoProfile.name,
    phone: DemoProfile.phone,
    verified: DemoProfile.emailVerified,
  );
}

/// معلوماتُ العميل — `settings/profile/client-info`.
class DemoClientInfoScreen extends StatelessWidget {
  const DemoClientInfoScreen({super.key, required this.go});

  final void Function(DemoScreen) go;

  @override
  Widget build(BuildContext context) => ClientInfoPageV2(
    clientId: DemoProfile.clientId,
    phone: DemoProfile.phone,
    verified: DemoProfile.emailVerified,
    sinceDays: DemoProfile.clientSince,
    onOpenQr: () => go(DemoScreen.settingsClientId),
  );
}

/// المعلوماتُ الشخصيّة — `settings/profile/personal-info`.
class DemoPersonalInfoScreen extends StatelessWidget {
  const DemoPersonalInfoScreen({super.key});

  @override
  Widget build(BuildContext context) => PersonalInfoPageV2(
    name: DemoProfile.name,
    email: DemoProfile.email,
    gender: switch (DemoProfile.gender) {
      DemoGender.man => PersonalGenderV2.man,
      DemoGender.women => PersonalGenderV2.women,
      DemoGender.other => PersonalGenderV2.other,
    },
    emailVerified: DemoProfile.emailVerified,
    // الديمو لا يحفظ — الحقولُ تعمل والزرُّ يُغلق لوحةَ المفاتيح لا غير.
    onSave: ({String? name, String? email, PersonalGenderV2? gender}) {},
  );
}

/// القياسات — `settings/profile/body`.
class DemoBodyScreen extends StatelessWidget {
  const DemoBodyScreen({super.key});

  @override
  Widget build(BuildContext context) => BodyPageV2(
    height: DemoProfile.height,
    weight: DemoProfile.weight,
    foot: DemoProfile.foot,
    onSave: ({required String height, required String weight}) {},
  );
}

/// العناوين — `settings/profile/address`.
///
/// والقائمةُ فارغةٌ كما في `DEMO_PROFILE`، فيُرسم لوحُ «لا عنوانَ بعد».
class DemoAddressListScreen extends StatelessWidget {
  const DemoAddressListScreen({super.key, required this.go});

  final void Function(DemoScreen) go;

  @override
  Widget build(BuildContext context) => AddressListPageV2(
    addresses: const <AddressRowV2>[],
    onAdd: () => go(DemoScreen.settingsProfileAddressNew),
    onEdit: (AddressRowV2 _) => go(DemoScreen.settingsProfileAddressNew),
    onDelete: (AddressRowV2 _) {},
  );
}

/// صورةُ الملفّ — `settings/photo`.
class DemoPhotoScreen extends StatelessWidget {
  const DemoPhotoScreen({super.key});

  /// فارغٌ لا `null`: الفارغُ يرسم اللوحَ بلا صورة، و`null` يعني «اقرأ من
  /// الإعدادات» — وهي لا توجد هنا.
  ///
  /// و[PhotoPageV2.onUpload] و[PhotoPageV2.onRemove] موضوعتان وإن لم تفعلا
  /// شيئاً: وجودُهما هو ما يقول للصفحة «الحاضنةُ تحفظ»، فلا تقرأ `HomeBloc`
  /// ولا تضع له مستمعاً — وقراءتُه هنا ترمي، إذ لا بلوك في نسخة الديمو.
  @override
  Widget build(BuildContext context) =>
      PhotoPageV2(photoUrl: '', onUpload: (File _) {}, onRemove: () {});
}
