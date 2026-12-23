/// قائمةُ المحادثات بالديمو — لوح XD `Home Page – 41`.
///
/// حاوٍ رفيعٌ لا غير: يأخذ صفوفَ [kDemoChatRows] من عيّنة الويب ويمرّرها إلى
/// **ودجات التصميم نفسِها** التي يستعملها التطبيق الحقيقيّ —
/// [ChatListHeaderV2] و[ChatSwipeRowV2] و[ChatRowFaceV2].
///
/// فما يراه الأدمنُ هنا هو ما يراه المستخدمُ هناك، بالبكسل نفسِه: لا نسخةَ
/// ثانيةً من الصفّ، ولا أرقامَ أُعيد ضبطُها. والفرقُ الوحيد مصدرُ المحتوى —
/// ثابتٌ هنا، وحالةُ بلوكٍ في `chat_card.dart`.
library;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:trydos/demo/demo_app.dart';
import 'package:trydos/demo/demo_data/demo_chat_data.dart';
import 'package:trydos/features/chat/presentation/pages/chat_list_design.dart';
import 'package:trydos/features/chat/presentation/widgets/chat_v2/chat_list_header_v2.dart';
import 'package:trydos/features/chat/presentation/widgets/chat_v2/call_row_v2.dart';
import 'package:trydos/features/chat/presentation/widgets/chat_v2/chat_row_v2.dart';
import 'package:trydos/features/chat/presentation/widgets/chat_v2/chat_swipe_row_v2.dart';

class DemoChatListScreen extends StatefulWidget {
  const DemoChatListScreen({
    super.key,
    required this.onOpenConversation,
    required this.onOpenCall,
  });

  final void Function(DemoScreen) onOpenConversation;

  /// لمسُ صفّ مكالمةٍ يفتح شاشةَ المكالمة — كما في الويب.
  final VoidCallback onOpenCall;

  @override
  State<DemoChatListScreen> createState() => _DemoChatListScreenState();
}

class _DemoChatListScreenState extends State<DemoChatListScreen> {
  final TextEditingController _search = TextEditingController();
  ChatListTabV2 _tab = ChatListTabV2.chats;

  /// الصفُّ المفتوحُ جانبيّاً — واحدٌ لا غير، كما في الويب.
  String? _openRow;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// أسطرُ «Send …» للصفّ الذي لا رسالةَ له — بنصوص الملفّ الإنكليزيّة.
  ///
  /// والتطبيقُ الحقيقيُّ يترجمها بمفاتيح `LocaleKeys`؛ والديمو يرسم اللوحَ
  /// كما هو، فالأدمن يقارن بالملفّ لا باللغة.
  static const List<ChatSendLineV2> _sendLines = <ChatSendLineV2>[
    (icon: 'chatSendPhoto', label: 'Send Photo'),
    (icon: 'chatSendVoice', label: 'Send Voice'),
    (icon: 'chatSendVideo', label: 'Send Video'),
    (icon: 'chatSendFile', label: 'Send File'),
    (icon: 'chatSendLocation', label: 'Send Location'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ChatListDesign.page,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            ChatListHeaderV2(
              controller: _search,
              hint: 'Search',
              tab: _tab,
              onTab: (ChatListTabV2 t) => setState(() => _tab = t),
              chatsLabel: 'Chats',
              callsLabel: 'Calls',
              chatsCount: DemoChatNumbers.chatsCount,
              callsCount: DemoChatNumbers.callsCount,
            ),
            Expanded(child: _tab == ChatListTabV2.chats ? _chats() : _calls()),
          ],
        ),
      ),
    );
  }

  Widget _chats() {
    return ListView.separated(
      padding: EdgeInsets.only(top: ChatListDesign.rowGap.h),
      itemCount: kDemoChatRows.length,
      separatorBuilder: (_, __) => SizedBox(height: ChatListDesign.rowGap.h),
      itemBuilder: (BuildContext context, int index) {
        final DemoChatRow row = kDemoChatRows[index];
        return ChatSwipeRowV2(
          active: _openRow == row.id,
          onActivate: () => setState(() => _openRow = row.id),
          onRelease: () {},
          onRest: () {
            if (_openRow == row.id) setState(() => _openRow = null);
          },
          onOpen: () => widget.onOpenConversation(DemoScreen.chatConversation),
          onAct: (ChatSwipeActionV2 _) {},
          labelOf: _labelOf,
          child: ChatRowFaceV2(
            name: DemoContact.name,
            time: DemoChatNumbers.rowTime,
            preview: index == 1 ? kDemoPreviewShort : kDemoPreview,
            photo: row.initials
                ? const SizedBox.shrink()
                : Image.asset(DemoChatPhotos.contact, fit: BoxFit.cover),
            initials: row.initials ? DemoContact.initials : null,
            selected: row.selected,
            typing: row.typing,
            typingLabel: 'Typing',
            unread: int.tryParse(row.unread ?? '') ?? 0,
            mark: switch (row.mark) {
              DemoDeliveryMark.sent => ChatRowMarkV2.sent,
              DemoDeliveryMark.delivered => ChatRowMarkV2.delivered,
              DemoDeliveryMark.read => ChatRowMarkV2.read,
              null => null,
            },
            sendLines: row.attachments ? _sendLines : const <ChatSendLineV2>[],
          ),
        );
      },
    );
  }

  /// كلماتُ خانات السحب — إنكليزيّةً كما يكتبها اللوح.
  String _labelOf(ChatSwipeActionV2 action) => switch (action) {
    ChatSwipeActionV2.mute => 'Mute',
    ChatSwipeActionV2.delete => 'Delete',
    ChatSwipeActionV2.archive => 'Archive',
    ChatSwipeActionV2.unread => 'Unread',
    ChatSwipeActionV2.pin => 'Pin',
  };

  /// سجلُّ المكالمات — لوح `Home Page – 43`، أربعةُ صفوفٍ بحالاتها.
  ///
  /// وكان التبويبُ يُعيد فراغاً. والبيانات في [kDemoCallRows] من ملفّ الويب،
  /// والصفُّ هو [CallRowFaceV2] نفسُه الذي يستعمله التطبيق.
  Widget _calls() {
    return ListView.separated(
      padding: EdgeInsets.only(top: ChatListDesign.rowGap.h),
      itemCount: kDemoCallRows.length,
      separatorBuilder: (_, __) => SizedBox(height: ChatListDesign.rowGap.h),
      itemBuilder: (BuildContext context, int index) {
        final DemoCallRow row = kDemoCallRows[index];
        return CallRowFaceV2(
          kind: switch (row.kind) {
            DemoCallKind.missed => CallRowKindV2.missed,
            DemoCallKind.incoming => CallRowKindV2.incoming,
            DemoCallKind.noAnswer => CallRowKindV2.noAnswer,
          },
          name: DemoContact.name,
          time: DemoChatNumbers.rowTime,
          label: switch (row.kind) {
            DemoCallKind.missed => 'Missed Call',
            DemoCallKind.incoming => 'Incoming Call',
            DemoCallKind.noAnswer => 'No Answer',
          },
          minutesLabel: row.minutes == null ? null : '${row.minutes} Min',
          photo: Image.asset(DemoChatPhotos.contact, fit: BoxFit.cover),
          onTap: () => widget.onOpenCall(),
        );
      },
    );
  }
}
