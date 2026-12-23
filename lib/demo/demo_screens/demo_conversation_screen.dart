/// شاشةُ المحادثة بالديمو — لوح XD `Home Page – 44`.
///
/// حاوٍ رفيعٌ فوق ودجات `chat_v2` نفسِها: [ConversationHeader] و[ChatBubbleV2]
/// و[PhotoMessageV2] و[QuotedMessageV2] و[CallCardV2] و[VoiceMessageV2].
/// وترتيبُ الرسائل وترتيبُ نصوصها من `MESSAGES` في `demoChat.ts` كما كتبها
/// الملفّ — بما فيها أخطاؤه الإملائيّة وأسطرُه الفارغة.
library;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:trydos/demo/demo_data/demo_chat_data.dart';
import 'package:trydos/features/chat/presentation/pages/conversation_design.dart';
import 'package:trydos/features/chat/presentation/widgets/chat_v2/chat_bubble_v2.dart';
import 'package:trydos/features/chat/presentation/widgets/chat_v2/composer_v2.dart';
import 'package:trydos/features/chat/presentation/widgets/chat_v2/chat_messages_v2.dart';
import 'package:trydos/features/chat/presentation/widgets/chat_v2/conversation_header.dart';
import 'package:trydos/features/chat/presentation/widgets/chat_v2/message_menu_v2.dart';
import 'package:trydos/features/chat/presentation/widgets/chat_v2/message_row_v2.dart';
import 'package:trydos/features/chat/presentation/widgets/chat_v2/voice_message_v2.dart';

class DemoConversationScreen extends StatefulWidget {
  const DemoConversationScreen({
    super.key,
    required this.onBack,
    required this.onOpenContact,
    required this.onCall,
  });

  final VoidCallback onBack;

  /// لمسُ الصورة أو الاسم في الترويسة يفتح جهةَ الاتصال — كما في الويب.
  final VoidCallback onOpenContact;

  final VoidCallback onCall;

  @override
  State<DemoConversationScreen> createState() => _DemoConversationScreenState();
}

class _DemoConversationScreenState extends State<DemoConversationScreen> {
  final TextEditingController _composer = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _attachOpen = false;

  /// الصفُّ الذي فُتحت قائمتُه بالضغط المطوّل، أو `null`.
  int? _menuAt;

  /// الرسالةُ المُقتبَسةُ فوق حقل الكتابة بعد «ردّ» — أو `null`.
  ComposerContext? _replyTo;

  @override
  void initState() {
    super.initState();
    // يُعاد البناءُ مع أوّل حرفٍ وآخره: زرُّ الإرسال يحلّ محلّ الميكروفون.
    _composer.addListener(() => setState(() {}));
    // **آخرُ رسالةٍ فوق حقل الكتابة مباشرةً.**
    //
    // القائمةُ تبدأ من الأعلى، فكانت آخرُ الرسائل تقع خلف الحقل. والمحادثةُ
    // تُفتح عند آخرها كما في كلّ تطبيق.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  @override
  void dispose() {
    _composer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// صورةُ الطرف الآخر، كما يرسمها الملفّ.
  Widget get _contactPhoto =>
      Image.asset(DemoChatPhotos.contact, fit: BoxFit.cover);

  /// صورتي.
  Widget get _myPhoto => Image.asset(DemoChatPhotos.me, fit: BoxFit.cover);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ChatDesign.page,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            SizedBox(
              height: kHeaderHeight,
              child: ConversationHeader(
                name: DemoContact.name,
                photo: _contactPhoto,
                // الملفُّ يكتب «2» في ترويسة المحادثة.
                unreadCount: int.parse(DemoChatNumbers.unreadCount),
                statusLine: const _DemoStatusLine(),
                onBack: widget.onBack,
                onOpenProfile: widget.onOpenContact,
                onVideoCall: widget.onCall,
                onVoiceCall: widget.onCall,
              ),
            ),
            Expanded(child: _messages()),
            // حقلُ الكتابة — وهو ما يظهر أسفلَ المحادثة، لا شريطُ التنقّل.
            ComposerV2(
              controller: _composer,
              hintText: 'Message',
              // الاقتباسُ فوق الحقل بعد «ردّ» — كما يرسمه اللوح.
              context: _replyTo,
              onCloseContext: () => setState(() => _replyTo = null),
              hasText: _composer.text.trim().isNotEmpty,
              isAttachOpen: _attachOpen,
              onToggleAttach: () => setState(() => _attachOpen = !_attachOpen),
              onSend: () => _composer.clear(),
              onMicHold: () {},
              onCamera: () {},
              onPickAttachment: (ComposerAttachment _) =>
                  setState(() => _attachOpen = false),
              attachmentLabelOf: (ComposerAttachment a) => switch (a) {
                ComposerAttachment.photo => 'Photo',
                ComposerAttachment.voice => 'Voice',
                ComposerAttachment.video => 'Video',
                ComposerAttachment.file => 'File',
                ComposerAttachment.location => 'Location',
              },
            ),
          ],
        ),
      ),
    );
  }

  /// صفٌّ برقمه: الرقمُ هو ما يُميّز صاحبَ القائمة المفتوحة.
  Widget _row(int index, bool isMine, Widget child, {bool isWide = false}) {
    return _Row(
      index: index,
      isMine: isMine,
      isWide: isWide,
      menuOpen: _menuAt == index,
      onHold: () => setState(() => _menuAt = index),
      onCloseMenu: () => setState(() => _menuAt = null),
      onReply: () => setState(
        () => _replyTo = ComposerReply(
          name: isMine ? 'You' : DemoContact.name,
          text: DemoMessages.quoted,
        ),
      ),
      child: child,
    );
  }

  /// رسائلُ اللوح بترتيبه: واردةٌ ثمّ صادرةٌ ثمّ صورةٌ ثمّ بطاقتا مكالمةٍ
  /// ثمّ اقتباسٌ وردٌّ ثمّ رسالةٌ صوتيّة.
  Widget _messages() {
    return ListView(
      controller: _scroll,
      padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 24.h),
      children: <Widget>[
        ChatSidePhotosRow(contactPhoto: _contactPhoto, myPhoto: _myPhoto),
        SizedBox(height: 10.h),

        _row(
          4,
          false,
          ChatBubbleV2(
            text: DemoMessages.in1,
            time: DemoChatNumbers.messageTime,
            isMine: false,
          ),
        ),
        _row(
          5,
          false,
          ChatBubbleV2(
            text: DemoMessages.in2,
            time: DemoChatNumbers.messageTime,
            isMine: false,
          ),
        ),
        _row(
          6,
          false,
          ChatBubbleV2(
            text: DemoMessages.in3,
            time: DemoChatNumbers.messageTime,
            isMine: false,
          ),
        ),

        _row(
          7,
          true,
          ChatBubbleV2(
            text: DemoMessages.out1,
            time: DemoChatNumbers.messageTime,
            isMine: true,
            status: BubbleStatus.sent,
          ),
        ),
        _row(
          8,
          true,
          ChatBubbleV2(
            text: DemoMessages.out2,
            time: DemoChatNumbers.messageTime,
            isMine: true,
            status: BubbleStatus.delivered,
          ),
        ),
        _row(
          9,
          true,
          ChatBubbleV2(
            text: DemoMessages.out3,
            time: DemoChatNumbers.messageTime,
            isMine: true,
            status: BubbleStatus.read,
          ),
        ),

        // الصورةُ داخل المحادثة — `photo-message.jpg` من الملفّ نفسِه.
        _row(
          10,
          false,
          PhotoMessageV2(
            image: Image.asset(DemoChatPhotos.photoMessage, fit: BoxFit.cover),
            time: DemoChatNumbers.messageTime,
            isMine: false,
          ),
        ),

        // بطاقةُ مكالمةٍ فائتة، ثمّ أخرى تحتها ملاحظةُ الملفّ.
        _row(
          1,
          false,
          const CallCardV2(
            tone: CallCardTone.missed,
            title: 'Missed Call',
            subtitle: '${DemoMessages.rings} Rings',
            time: DemoChatNumbers.messageTime,
            isMine: false,
          ),
        ),
        _row(
          2,
          true,
          const CallCardV2(
            tone: CallCardTone.outgoing,
            title: 'Outgoing Call',
            subtitle: '${DemoMessages.minutes} Min',
            time: DemoChatNumbers.messageTime,
            isMine: true,
            status: BubbleStatus.read,
          ),
        ),
        const ChatNoteV2(text: DemoMessages.note),

        // اقتباسٌ وردُّه.
        _row(
          11,
          true,
          QuotedMessageV2(
            text: DemoMessages.quoted,
            time: DemoChatNumbers.messageTime,
          ),
        ),
        _row(
          12,
          true,
          ChatBubbleV2(
            text: DemoMessages.reply,
            time: DemoChatNumbers.messageTime,
            isMine: true,
            isReplied: true,
            status: BubbleStatus.read,
          ),
        ),

        // الرسالةُ الصوتيّة.
        //
        // و[VoiceMessageV2] النقيّةُ لا [VoiceMessageHost]: الحاضنةُ تطلب
        // ملفّاً أو رابطاً لتشغّله، والديمو لا ملفَّ عنده ولا شبكة. فتُحرَّك
        // الموجةُ بمؤقّتٍ محلّيّ — والمعروضُ هو المعروض: الموجةُ تمتلئ والمدّةُ
        // تنقص كما في الويب.
        _row(3, false, const _DemoVoiceMessage()),

        _row(
          13,
          false,
          ChatBubbleV2(
            text: DemoMessages.last,
            time: DemoChatNumbers.messageTime,
            isMine: false,
          ),
        ),
      ],
    );
  }
}

/// رسالةٌ صوتيّةٌ تتحرّك موجتُها بمؤقّتٍ محلّيّ.
///
/// فالديمو بلا ملفٍّ وبلا شبكة، والمطلوبُ أن يرى الأدمنُ الحركةَ لا أن يسمع
/// صوتاً: الموجةُ تمتلئ على مدى [_seconds] ثمّ تعود إلى أوّلها.
class _DemoVoiceMessage extends StatefulWidget {
  const _DemoVoiceMessage();

  /// مدّةُ الملفّ في الويب — `VOICE_LENGTH` = `01:20`.
  static const int _seconds = 80;

  @override
  State<_DemoVoiceMessage> createState() => _DemoVoiceMessageState();
}

class _DemoVoiceMessageState extends State<_DemoVoiceMessage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: const Duration(seconds: _DemoVoiceMessage._seconds),
  )..addListener(() => setState(() {}));

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  /// ما تبقّى، بصيغة الملفّ `m:ss` — أو المدّةُ كاملةً عند السكون.
  String get _durationText {
    if (!_run.isAnimating && _run.value == 0) {
      return DemoChatNumbers.voiceLength;
    }
    final int left = (_DemoVoiceMessage._seconds * (1 - _run.value))
        .ceil()
        .clamp(0, 999);
    return '${(left ~/ 60).toString().padLeft(2, '0')}:'
        '${(left % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return VoiceMessageV2(
      isMine: false,
      time: DemoChatNumbers.messageTime,
      label: 'Voice Message',
      durationText: _durationText,
      isPlaying: _run.isAnimating,
      progress: _run.value,
      onTogglePlay: () {
        if (_run.isAnimating) {
          _run.stop();
        } else {
          if (_run.value >= 1) _run.value = 0;
          _run.forward();
        }
      },
      onSeek: (double to) => _run.value = to.clamp(0, 1),
    );
  }
}

/// سطرُ الحالة تحت الاسم — «Typing…» باللون الذي يرسمه الملفّ.
class _DemoStatusLine extends StatelessWidget {
  const _DemoStatusLine();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Typing…',
      maxLines: 1,
      style: TextStyle(
        fontFamily: 'Quicksand-Medium',
        fontSize: 12.sp,
        height: 15 / 12,
        leadingDistribution: TextLeadingDistribution.even,
        color: DemoChatColors.typing,
      ),
    );
  }
}

/// صفُّ رسالةٍ كامل — الردُّ بالسحب والقائمةُ بالضغط المطوّل.
///
/// وكانت الفقاعاتُ تُرسم عاريةً، فلا ردَّ ولا تفاعل: [MessageRowV2] هي التي
/// تحمل `onReply` و`onHold` و`menuBuilder`، وهي ما تستعمله الشاشةُ الحقيقيّة.
class _Row extends StatelessWidget {
  const _Row({
    required this.index,
    required this.isMine,
    required this.child,
    required this.menuOpen,
    required this.onHold,
    required this.onCloseMenu,
    required this.onReply,
    this.isWide = false,
  });

  final int index;
  final bool isMine;
  final Widget child;
  final bool menuOpen;
  final VoidCallback onHold;
  final VoidCallback onCloseMenu;
  final VoidCallback onReply;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    return MessageRowV2(
      isMine: isMine,
      isWide: isWide,
      isLifted: menuOpen,
      onReply: onReply,
      onHold: onHold,
      onCloseMenu: onCloseMenu,
      menuBuilder: !menuOpen
          ? null
          : (Rect hole, double screenWidth) => MessageMenuV2(
              isMine: isMine,
              canEdit: isMine,
              canForward: true,
              hole: hole,
              screenWidth: screenWidth,
              onPick: (MessageMenuAction a) {
                if (a == MessageMenuAction.reply) onReply();
                onCloseMenu();
              },
              labelOf: _labelOf,
            ),
      child: child,
    );
  }

  /// أسماءُ القائمة بترتيب الملفّ — `MENU_ACTIONS` في `demoChat.ts`.
  static String _labelOf(MessageMenuAction a) => switch (a) {
    MessageMenuAction.reply => 'Replay',
    MessageMenuAction.copy => 'copy',
    MessageMenuAction.category => 'Category',
    MessageMenuAction.delete => 'Delete',
    MessageMenuAction.edit => 'Edit',
    MessageMenuAction.remind => 're-remind',
    MessageMenuAction.forward => 'Forward',
  };
}
