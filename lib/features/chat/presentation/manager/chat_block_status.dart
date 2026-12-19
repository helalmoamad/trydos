/// هل حُظر حوارٌ بعينه فيما تحمله حالةُ الدردشة؟
///
/// حكمٌ نقيٌّ لا يحتاج شجرةَ ويدجت، فيُختبَر وحدَه — والشاشةُ تسأله في موضعين:
/// في `buildWhen` لتعرف أنّ الحظر تبدّل، وفي `builder` لترسم شريطَ «لا يمكنك
/// الإرسال» مكانَ حقل الكتابة.
library;

import 'package:trydos/features/chat/data/models/my_chats_response_model.dart';
import 'package:trydos/features/chat/presentation/manager/chat_state.dart';

/// الحوارُ محظورٌ متى كان **أيُّ عضوٍ** في القناة محظوراً.
///
/// فـ`isBlocked` على عضو القناة لا على الحوار، ولا يُفرَّق بين أن أحظرَ أنا
/// وأن أُحظَر: الرسالةُ واحدةٌ في الحالين، كما كان التصميمُ القديم يفعل.
///
/// ويُبحث عن الحوار في العاديّة ثمّ المثبَّتة، بمعرّفه أو بمعرّفه المحلّيّ —
/// فحوارٌ أُنشئ للتوّ ولم يؤكّده الخادمُ لا يحمل إلّا الثاني. وما لم يُوجد في
/// واحدةٍ منهما فليس محظوراً: **ولا يُرفع استثناء**، فهذا الحكمُ يُسأل داخل
/// `build`.
bool isChatBlocked(ChatState state, String chatId) {
  bool matches(Chat c) => c.id == chatId || c.localId == chatId;

  final Chat found = state.chats.firstWhere(
    matches,
    orElse: () => state.pinnedChats.firstWhere(matches, orElse: () => Chat()),
  );

  return found.channelMembers?.any((ChannelMember m) => m.isBlocked == 1) ??
      false;
}
