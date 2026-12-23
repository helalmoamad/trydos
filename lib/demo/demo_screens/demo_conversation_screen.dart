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
  bool _attachOpen = false;

  @override
  void initState() {
    super.initState();
    // يُعاد البناءُ مع أوّل حرفٍ وآخره: زرُّ الإرسال يحلّ محلّ الميكروفون.
    _composer.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _composer.dispose();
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

  /// رسائلُ اللوح بترتيبه: واردةٌ ثمّ صادرةٌ ثمّ صورةٌ ثمّ بطاقتا مكالمةٍ
  /// ثمّ اقتباسٌ وردٌّ ثمّ رسالةٌ صوتيّة.
  Widget _messages() {
    return ListView(
      padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 24.h),
      children: <Widget>[
        ChatSidePhotosRow(contactPhoto: _contactPhoto, myPhoto: _myPhoto),
        SizedBox(height: 10.h),

        _In(
          ChatBubbleV2(
            text: DemoMessages.in1,
            time: DemoChatNumbers.messageTime,
            isMine: false,
          ),
        ),
        _In(
          ChatBubbleV2(
            text: DemoMessages.in2,
            time: DemoChatNumbers.messageTime,
            isMine: false,
          ),
        ),
        _In(
          ChatBubbleV2(
            text: DemoMessages.in3,
            time: DemoChatNumbers.messageTime,
            isMine: false,
          ),
        ),

        _Out(
          ChatBubbleV2(
            text: DemoMessages.out1,
            time: DemoChatNumbers.messageTime,
            isMine: true,
            status: BubbleStatus.sent,
          ),
        ),
        _Out(
          ChatBubbleV2(
            text: DemoMessages.out2,
            time: DemoChatNumbers.messageTime,
            isMine: true,
            status: BubbleStatus.delivered,
          ),
        ),
        _Out(
          ChatBubbleV2(
            text: DemoMessages.out3,
            time: DemoChatNumbers.messageTime,
            isMine: true,
            status: BubbleStatus.read,
          ),
        ),

        // الصورةُ داخل المحادثة — `photo-message.jpg` من الملفّ نفسِه.
        _In(
          PhotoMessageV2(
            image: Image.asset(DemoChatPhotos.photoMessage, fit: BoxFit.cover),
            time: DemoChatNumbers.messageTime,
            isMine: false,
          ),
        ),

        // بطاقةُ مكالمةٍ فائتة، ثمّ أخرى تحتها ملاحظةُ الملفّ.
        const _In(
          CallCardV2(
            tone: CallCardTone.missed,
            title: 'Missed Call',
            subtitle: '${DemoMessages.rings} Rings',
            time: DemoChatNumbers.messageTime,
            isMine: false,
          ),
        ),
        const _Out(
          CallCardV2(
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
        _Out(
          QuotedMessageV2(
            text: DemoMessages.quoted,
            time: DemoChatNumbers.messageTime,
          ),
        ),
        _Out(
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
        const _In(_DemoVoiceMessage()),

        _In(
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

/// رسالةٌ واردة — إلى اليسار دائماً، في كلّ اللغات.
class _In extends StatelessWidget {
  const _In(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: 8.h),
    child: Align(alignment: Alignment.centerLeft, child: child),
  );
}

/// رسالةٌ أرسلتُها — إلى اليمين دائماً.
class _Out extends StatelessWidget {
  const _Out(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: 8.h),
    child: Align(alignment: Alignment.centerRight, child: child),
  );
}
