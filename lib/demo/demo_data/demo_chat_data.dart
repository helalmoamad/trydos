/// عيّنةُ الدردشة كما يرسمها ملفّ XD — منقولةً من ديمو الويب حرفاً بحرف.
///
/// المصدر: `web_design/components/DemoApp/demoChat.ts`، وفي رأسه:
///
/// > *Nothing here talks to a backend: the design is a sample conversation
/// > with one contact, and the demo shows exactly what the file draws.*
///
/// فلا يُترجَم شيءٌ ولا يُستبدَل: الأسماءُ والنصوصُ والأوقاتُ والعدّاداتُ كما
/// كتبها الملفّ، بأخطائها الإملائيّة إن وُجدت — فالأدمن يقارن بالشاشة لا
/// بالمعنى.
library;

import 'package:flutter/material.dart';

/// ألوانُ ألواح الدردشة بوظائفها — `CHAT` في ملفّ الويب.
abstract class DemoChatColors {
  /// فقاعةُ رسالةٍ أرسلتُها (`– 44`) والنقطةُ بجانبها.
  static const Color sent = Color(0xFF8D00E5);
  static const Color sentDot = Color(0xFF883BF2);

  /// عدّادُ غير المقروء على صفّ المحادثة (`– 41`).
  static const Color unreadCount = Color(0xFF7756E9);

  /// «‏||‏» الزرقاء لرسالةٍ قُرئت.
  static const Color read = Color(0xFF007CFF);

  /// «Typing…».
  static const Color typing = Color(0xFF388CFF);

  /// مكالمةٌ فائتة.
  static const Color red = Color(0xFFFF0508);
  static const Color missedCard = Color(0xFFFFF6F5);
  static const Color missedIconBox = Color(0xFFFFE6E5);

  static const Color callCard = Color(0xFFF4F4F4);
  static const Color incomingIconBox = Color(0xFFEFEBFF);
  static const Color outgoingIconBox = Color(0xFFF8EDFF);

  /// الرسالةُ المقتبسةُ داخل ردّ.
  static const Color quote = Color(0xFFEFEBFF);

  /// صناديقُ قائمة الضغط المطوّل، والتلميحُ تحتها.
  static const Color menu = Color(0xFFFAFAFA);
  static const Color tooltip = Color(0xFF404040);

  /// شاشةُ المكالمة.
  static const Color callPage = Color(0xFF000000);
  static const Color callName = Color(0xFFD3D3D3);
  static const Color callBlue = Color(0xFF388CFF);
  static const Color callGreen = Color(0xFF38FF9C);

  /// «Delete Chat» الرماديّة وعلامةُ فكّ الحظر.
  static const Color greyText = Color(0xFF5D5C5D);
}

/// صورُ الملفّ، منقولةً كما هي — `CHAT_PHOTOS`.
abstract class DemoChatPhotos {
  static const String contact = 'assets/demo/chat/contact-marie.jpg';
  static const String me = 'assets/demo/chat/me.jpg';
  static const String photoMessage = 'assets/demo/chat/photo-message.jpg';
  static const String caller = 'assets/demo/chat/caller-grant.png';
  static const String secondCaller = 'assets/demo/chat/caller-second.jpg';
}

/// الطرفُ الآخر في المحادثة — `CONTACT`.
abstract class DemoContact {
  static const String name = 'Marie Winter';
  static const String initials = 'MW';
  static const String phone = '+90 552 800 20 00';
}

/// المتّصل في شاشة المكالمة — `CALLER`.
///
/// والملفُّ يكتب الاسمَ نفسَه تحت المتّصلين كليهما في `Call – 3`.
abstract class DemoCaller {
  static const String name = 'Grant Marshall';
  static const String phone = '+90 552 800 2000';
}

/// الأوقاتُ والعدّاداتُ الثابتةُ في الملفّ.
abstract class DemoChatNumbers {
  /// وقتُ صفّ المحادثة في القائمة.
  static const String rowTime = '01:58';

  /// وقتُ الرسالة داخل المحادثة.
  static const String messageTime = '12:56';

  static const String voiceLength = '01:20';

  /// صوتٌ مدّتُه ثمانون ثانيةً كي تمتلئ الموجةُ أثناء التشغيل.
  static const String voiceSrc = 'assets/demo/chat/voice-message.wav';

  /// عدّادا شريط «Chats | Calls»، وعدّادُ غير المقروء في ترويسة المحادثة.
  static const String chatsCount = '9';
  static const String callsCount = '9';
  static const String unreadCount = '2';

  /// مؤقّتُ المكالمة حين تصير حيّةً (`Call – 1`)، بالثواني.
  static const int callTimerStart = 3 * 60 + 44;
}

/// معاينةُ صفّ المحادثة — `PREVIEW`.
const String kDemoPreview =
    'When I let go of what I am, I become what I might be.'
    'When I let go of what I am, I become what I might be.';

/// معاينةُ الصفّ الثاني: الملفُّ يكتبها أقصرَ، تنتهي عند «what I».
const String kDemoPreviewShort =
    'When I let go of what I am, I become what I might be.'
    'When I let go of what I am, I become what I';

/// علامةُ التسليم قبل المعاينة: `|` أُرسلت، `||` وصلت، `||` زرقاء قُرئت.
enum DemoDeliveryMark { sent, delivered, read }

/// صفٌّ من صفوف `Home Page – 41`.
class DemoChatRow {
  const DemoChatRow({
    required this.id,
    this.initials = false,
    this.selected = false,
    this.unread,
    this.typing = false,
    this.attachments = false,
    this.mark,
  });

  final String id;

  /// صندوقُ الأحرف الرماديّ بدل الصورة (الصفّ الثاني).
  final bool initials;

  /// الصفُّ الأوّل: الخطُّ البنفسجيُّ والشريط، ومعه عدّادُ غير المقروء.
  final bool selected;
  final String? unread;

  final bool typing;

  /// الصفُّ الرابع: أسطرُ «Send …» بدل المعاينة.
  final bool attachments;

  final DemoDeliveryMark? mark;
}

/// صفوفُ `Home Page – 41` السبعة، من أعلى إلى أسفل.
const List<DemoChatRow> kDemoChatRows = <DemoChatRow>[
  DemoChatRow(id: 'unread', selected: true, unread: '1'),
  DemoChatRow(id: 'initials', initials: true),
  DemoChatRow(id: 'typing', typing: true),
  DemoChatRow(id: 'attachments', attachments: true),
  DemoChatRow(id: 'sent', mark: DemoDeliveryMark.sent),
  DemoChatRow(id: 'delivered', mark: DemoDeliveryMark.delivered),
  DemoChatRow(id: 'read', mark: DemoDeliveryMark.read),
];

/// نوعُ صفّ المكالمة.
enum DemoCallKind { missed, incoming, noAnswer }

/// صفٌّ من صفوف `Home Page – 43`.
class DemoCallRow {
  const DemoCallRow({required this.id, required this.kind, this.minutes});

  final String id;
  final DemoCallKind kind;
  final String? minutes;
}

/// صفوفُ `Home Page – 43` الأربعة.
const List<DemoCallRow> kDemoCallRows = <DemoCallRow>[
  DemoCallRow(id: 'missed-1', kind: DemoCallKind.missed),
  DemoCallRow(id: 'incoming', kind: DemoCallKind.incoming, minutes: '16'),
  DemoCallRow(id: 'no-answer', kind: DemoCallKind.noAnswer),
  DemoCallRow(id: 'missed-2', kind: DemoCallKind.missed),
];

/// «Hello World !» مكرّرةً [times] مرّة — `hello(n)` في ملفّ الويب.
String demoHello(int times) => 'Hello World !' * times;

/// نصوصُ `Home Page – 44` بترتيب الملفّ — `MESSAGES`.
abstract class DemoMessages {
  static String get in1 => demoHello(1);
  static String get in2 => demoHello(3);
  static String get in3 =>
      '${demoHello(3)} ewckj ads\ndskksdlkjklkdc\n\n\nsdklkdclskj\nSdjkkjj';
  static String get out1 => demoHello(1);
  static String get out2 => demoHello(3);
  static String get out3 => '${demoHello(3)} ${demoHello(15)}';

  /// الملاحظةُ تحت بطاقة المكالمة الفائتة الثانية — الملفُّ يكتبها هكذا.
  static const String note = 'We Need Spoke About Project';

  static String get quoted => demoHello(3);
  static String get reply => demoHello(1);
  static String get last => demoHello(1);

  static const String rings = '3';
  static const String minutes = '16';
}

/// أسماءُ قائمة الضغط المطوّل بترتيب الملفّ (`– 44` أسفلها).
const List<String> kDemoMenuActions = <String>[
  'Replay',
  'copy',
  'Category',
  'Delete',
  'Edit',
  're-remind',
];
