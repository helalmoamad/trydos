/// جهةُ الاتصال والمكالمة بالديمو — `chat/contact` و`chat/call`.
///
/// الودجتان جديدتان (`ContactScreenV2` و`CallScreenV2`): لم يكن لهاتين
/// الشاشتين تصميمٌ جديدٌ في التطبيق أصلاً — شاشةُ جهة الاتصال عندنا
/// `profile_page.dart` بالتصميم **القديم**، ١١٨٠ سطراً ترتبط بـ`CallsBloc`
/// و`ChatBloc` و`PrefsRepository` في ثمانية عشر موضعاً.
///
/// فما كُتب هنا ليس للديمو وحدَه: هو سدُّ ثغرةٍ في التصميم الجديد نفسِه.
/// ويومَ يُربط القسم، يُكتب فوق الودجتين حاوٍ يقرأ من `CallsBloc` كما كُتب
/// `chat_card.dart` فوق `ChatRowFaceV2`.
library;

import 'package:flutter/material.dart';
import 'package:trydos/demo/demo_data/demo_chat_data.dart';
import 'package:trydos/features/chat/presentation/widgets/chat_v2/call_screen_v2.dart';
import 'package:trydos/features/chat/presentation/widgets/chat_v2/contact_screen_v2.dart';

/// `chat/contact` — لوح `Home Page – 45`.
class DemoContactScreen extends StatefulWidget {
  const DemoContactScreen({
    super.key,
    required this.onBack,
    required this.onCall,
  });

  final VoidCallback onBack;
  final VoidCallback onCall;

  @override
  State<DemoContactScreen> createState() => _DemoContactScreenState();
}

class _DemoContactScreenState extends State<DemoContactScreen> {
  /// حالتا المفتاحين — في الويب تُقرآن من المحادثة، وهنا محلّيّتان.
  bool _callsDisabled = false;
  bool _blocked = false;

  @override
  Widget build(BuildContext context) {
    return ContactScreenV2(
      name: DemoContact.name,
      phone: DemoContact.phone,
      initials: DemoContact.initials,
      photo: Image.asset(DemoChatPhotos.contact, fit: BoxFit.cover),
      callsDisabled: _callsDisabled,
      blocked: _blocked,
      onBack: widget.onBack,
      onCall: widget.onCall,
      onVideo: widget.onCall,
      // الملفُّ يعود إلى المحادثة وبحثُ رسائلها مرفوع.
      onSearch: widget.onBack,
      onToggleCalls: () => setState(() => _callsDisabled = !_callsDisabled),
      onToggleBlock: () => setState(() => _blocked = !_blocked),
    );
  }
}

/// `chat/call` — لوحا `Chat home / Call – 1` و`– 3`.
class DemoCallScreen extends StatelessWidget {
  const DemoCallScreen({super.key, required this.onEnd});

  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) => CallScreenV2(
    name: DemoCaller.name,
    phone: DemoCaller.phone,
    photo: Image.asset(DemoChatPhotos.caller, fit: BoxFit.cover),
    secondPhoto: Image.asset(DemoChatPhotos.secondCaller, fit: BoxFit.cover),
    onEnd: onEnd,
  );
}
