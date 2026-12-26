// import 'dart:async';
//
// import 'package:firebase_database/firebase_database.dart';
// import 'package:get_it/get_it.dart';
// import 'package:injectable/injectable.dart';
// import 'package:trydos/core/domin/repositories/prefs_repository.dart';
// import 'package:trydos/features/app/blocs/app_bloc/app_bloc.dart';
// import 'package:trydos/features/app/blocs/app_bloc/app_event.dart';
// import 'package:trydos/features/chat/presentation/manager/chat_bloc.dart';
//
// import '../../../../service/language_service.dart';
// import '../../data/models/my_chats_response_model.dart';
//
// class FirebasePresence {
//   static StreamSubscription? typingSubscription;
//   static final AppBloc appBloc = GetIt.I<AppBloc>();
//   static final int myChatId = GetIt.I<PrefsRepository>().myChatId!;
//   static bool isSubscribed = false;
//   static final ChatBloc chatBloc = GetIt.I<ChatBloc>();
//   static final Map<String, String> descTranslation = {
//     "Typing...": "يكتب...",
//     "Recording...": "يسجل مقطع صوتي...",
//     "Sending file...": "يرسل ملف...",
//   };
//   static final FirebaseDatabase database = FirebaseDatabase.instance;
//
//   static Future<void> listeningToUserTransaction() async {
//     Map<dynamic, dynamic> data;
//     String description;
//     final typingRef = database.ref().child('Transaction');
//     typingRef.onValue.listen((event) {
//       if (event.snapshot.exists) {
//         debugPrint('data  ${event.snapshot.value}');
//         data = (event.snapshot.value as Map<dynamic, dynamic>);
//         data.forEach((key, value) {
//           if (value['myId'] != myChatId.toString()) {
//             description = value['description'];
//             if (description == 'null') {
//               appBloc
//                   .add(RemoveUserFromTypingList(int.parse(value['channelId'])));
//               return;
//             }
//             if (LanguageService.languageCode == 'ar') {
//               description =
//                   descTranslation[value['description']] ?? value['description'];
//             }
//             appBloc.add(AddUserToTypingList(int.parse(value['friendId']),
//                 int.parse(value['channelId']), description));
//           }
//         });
//       }
//     });
//   }
//
//   static Future<void> sendUserTransaction(
//       {required String channelId, String? description}) async {
//     String friendId = [...chatBloc.state.chats, ...chatBloc.state.pinnedChats]
//         .firstWhere((element) => element.id == channelId)
//         .channelMembers!
//         .firstWhere((element) => element.user!.id != myChatId)
//         .user!
//         .id
//         .toString();
//     DatabaseReference con;
//     await database.goOnline();
//     final typingRef = onUserTransactionRef(friendId: friendId);
//     Map<dynamic, dynamic> data =
//         ((await typingRef.get()).value as Map<dynamic, dynamic>?) ?? {};
//     bool containRecord = false;
//     String? pathToChange;
//     data.forEach((key, value) {
//       if (value['friendId'] == friendId &&
//           value['myId'] == myChatId.toString()) {
//         containRecord = true;
//         pathToChange = key;
//       }
//     });
//     if (!containRecord) {
//       con = typingRef.push();
//       typingRef.update({
//         con.key!: {
//           'friendId': friendId.toString(),
//           'description': description.toString(),
//           'channelId': channelId.toString(),
//           'myId': myChatId.toString(),
//         }
//       });
//     } else {
//       con = typingRef.child(pathToChange!);
//       debugPrint('pathToChange $pathToChange');
//       con.update({
//         'description': description.toString(),
//       });
//     }
//   }
//
//   static DatabaseReference onUserTransactionRef({required String friendId}) {
//     return database.ref().child('Transaction');
//   }
//
//   static typingConnectionListener({required String friendId}) async {
//     final typingRef = onUserTransactionRef(friendId: friendId);
//     await database.goOnline();
//     typingSubscription =
//         database.ref().child('.info/connected').onValue.listen((event) {
//       if (event.snapshot.value != null) {
//         typingRef.onDisconnect().remove();
//       }
//     });
//   }
//
//   static void disconnect() {
//     if (!isSubscribed) return;
//     if (typingSubscription != null) {
//       typingSubscription?.cancel();
//     }
//     database.goOffline();
//     isSubscribed = false;
//   }
// }

import 'package:flutter/foundation.dart' hide Category;
import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:get_it/get_it.dart';
import 'package:trydos/core/domin/repositories/prefs_repository.dart';
import 'package:trydos/features/app/blocs/app_bloc/app_bloc.dart';
import 'package:trydos/features/app/blocs/app_bloc/app_event.dart';
import 'package:trydos/features/chat/presentation/manager/chat_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:trydos/generated/locale_keys.g.dart';
import '../../data/models/my_chats_response_model.dart';
import 'package:trydos/features/chat/presentation/manager/chat_event.dart';
import 'package:trydos/features/chat/presentation/utils/chat_presence.dart';

class FirebasePresence {
  static StreamSubscription? typingSubscription;
  static final AppBloc appBloc = GetIt.I<AppBloc>();
  static final int myChatId = GetIt.I<PrefsRepository>().myChatId!;
  static bool isSubscribed = false;
  static final ChatBloc chatBloc = GetIt.I<ChatBloc>();

  // /// كانت تُترجم نصَّ النشاطِ من الإنجليزيّة إلى العربيّة وحدَها، وبشرط
  // /// `languageCode == 'ar'` — والكرديّةُ تُطبَّع إلى `'ar'` في
  // /// [LanguageService]، فتأخذ الفرعَ العربيّ. وهي معلَّقةٌ لا محذوفة.
  // static final Map<String, String> descTranslation = {
  //   "Typing...": "يكتب...",
  //   "Recording...": "يسجل مقطع صوتي...",
  //   "Sending file...": "يرسل ملف...",
  // };

  /// مفاتيحُ النشاطِ التي تُنشَر في عقدةِ `Transaction`.
  ///
  /// ويُنشَر **المفتاحُ** لا نصُّه: فالعقدةُ مشتركةٌ بين جهازين قد تختلف
  /// لغتاهما، فمَن يكتب نصَّه المترجَمَ يفرض لغتَه على قارئِه.
  static const Set<String> activityKeys = <String>{
    LocaleKeys.typing,
    LocaleKeys.recording,
    LocaleKeys.sending_file,
    LocaleKeys.sending_picture,
    LocaleKeys.sending_video,
  };

  /// نصوصٌ تنشرها النسخُ القديمةُ مترجَمةً بلغةِ مُرسِلِها، فتُردُّ إلى مفتاحِها.
  ///
  /// جدولُ انتقالٍ لا غير: يُحذف حين لا يبقى في الأجهزةِ نسخةٌ تنشر نصّاً
  /// بدلَ المفتاح. وقيمُه منسوخةٌ حرفيّاً من ملفّاتِ اللغاتِ الأربعة.
  static const Map<String, String> legacyActivityText = <String, String>{
    "يكتب...": LocaleKeys.typing, // ar-SY
    "Typing...": LocaleKeys.typing, // en-US
    "دەنووسێت...": LocaleKeys.typing, // ku-IQ
    "Yazıyor...": LocaleKeys.typing, // tr-TR
    "يسجل مقطع صوتي...": LocaleKeys.recording, // ar-SY
    "Recording...": LocaleKeys.recording, // en-US
    "تۆمارکردن...": LocaleKeys.recording, // ku-IQ
    "Kaydediyor...": LocaleKeys.recording, // tr-TR
    "يرسل ملف...": LocaleKeys.sending_file, // ar-SY
    "sending file...": LocaleKeys.sending_file, // en-US
    "Sending file...": LocaleKeys.sending_file, // نسخةٌ أقدمُ بحرفٍ كبير
    "ناردنی پەڕگە...": LocaleKeys.sending_file, // ku-IQ
    "dosya gönderiliyor...": LocaleKeys.sending_file, // tr-TR
    "يرسل صورة...": LocaleKeys.sending_picture, // ar-SY
    "sending photo...": LocaleKeys.sending_picture, // en-US
    "ناردنی وێنە...": LocaleKeys.sending_picture, // ku-IQ
    "fotoğraf gönderiliyor...": LocaleKeys.sending_picture, // tr-TR
    "يرسل مقطع فيديو...": LocaleKeys.sending_video, // ar-SY
    "sending video...": LocaleKeys.sending_video, // en-US
    "ناردنی ڤیدیۆ...": LocaleKeys.sending_video, // ku-IQ
    "video gönderiliyor...": LocaleKeys.sending_video, // tr-TR
  };

  /// يُعيد نصَّ النشاطِ بلغةِ **القارئ**.
  ///
  /// ويُقبل ثلاثةُ أشكال: مفتاحٌ تنشره النسخةُ الحاليّة، ونصٌّ مترجَمٌ تنشره
  /// نسخةٌ قديمة، وأيُّ نصٍّ آخرَ يُعرض كما جاء — فنشاطٌ لا نعرفه خيرٌ من
  /// سطرٍ فارغ.
  static String localizedActivity(String raw) {
    if (activityKeys.contains(raw)) return raw.tr();
    final String? key = legacyActivityText[raw];
    if (key != null) return key.tr();
    return raw;
  }
  static final database = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL:
        "https://trydos-2e2b2-default-rtdb.europe-west1.firebasedatabase.app/",
  );

  /// اشتراكاتُ النشاط بمعرّف المحادثة — كي لا يتكرّر المستمعُ لها.
  static final Map<int, StreamSubscription<DatabaseEvent>> _typingSubs =
      <int, StreamSubscription<DatabaseEvent>>{};

  static Future<void> listeningToTyping({
    required int friendId,
    required int chatId,
  }) async {
    if (_typingSubs.containsKey(chatId)) return;
    String description;
    final typingRef = database
        .ref()
        .child('Transaction')
        .child(friendId.toString())
        .child(myChatId.toString());
    _typingSubs[chatId] = typingRef.onValue.listen((event) {
      if (event.snapshot.exists) {
        if (event.snapshot.value is String) {
          description = event.snapshot.value.toString();
        } else if (event.snapshot.value is Map) {
          // شكلٌ قديم: كان الكاتبُ يَدفع (`push`) طفلاً بكلّ ضغطةِ حرف، فتجتمع
          // تحت العقدة عشراتُ الأطفال. و`values.first` كانت تأخذ **أقدمَها**
          // — مفاتيحُ `push` مرتّبةٌ زمنيّاً — فيبقى «يكتب…» معروضاً وصاحبُه
          // قد صار يُرسل ملفّاً. فالأحدثُ هو الصحيح.
          final Map<dynamic, dynamic> pushed =
              event.snapshot.value as Map<dynamic, dynamic>;
          if (pushed.isEmpty) {
            appBloc.add(RemoveUserFromTypingList(chatId));
            return;
          }
          description = pushed.values.last.toString();
        } else {
          appBloc.add(RemoveUserFromTypingList(chatId));
          return;
        }
        if (description.isEmpty || description == 'null') {
          appBloc.add(RemoveUserFromTypingList(chatId));
          return;
        }
        debugPrint('description  $description');
        // الترجمةُ هنا — عند المدخل — لا عند العرض: فالقارئان اثنان (ترويسةُ
        // المحادثة وبطاقةُ القائمة)، وموضعٌ واحدٌ يُصلحهما معاً.
        appBloc.add(
          AddUserToTypingList(friendId, chatId, localizedActivity(description)),
        );
      } else {
        appBloc.add(RemoveUserFromTypingList(chatId));
      }
    });
  }

  // ── حضورُ الطرف الآخر ───────────────────────────────────────────────────
  //
  // عقدةُ `ConnectStatus/{userId}` تحمل آخرَ ظهورٍ لصاحبها. ومن هنا تُنشر
  // ومن هنا تُقرأ — والقراءةُ تذهب إلى [ChatPresence] لا إلى حالة البلوك،
  // لأنّ الحضورَ لحظيٌّ لا يُخزَّن. انظر وثيقةَ ذلك الملفّ.

  /// اشتراكاتُ الحضور بمعرّف الصديق — كي يُلغى كلٌّ منها ولا تتراكم.
  ///
  /// وكان `onValue.listen` بلا `StreamSubscription` محفوظة: فكلُّ محادثةٍ
  /// تُفتح تُضيف مستمعاً يبقى بعد الخروج، ومحادثتان تتنازعان حقلاً واحداً.
  static final Map<int, StreamSubscription<DatabaseEvent>> _presenceSubs =
      <int, StreamSubscription<DatabaseEvent>>{};

  /// نبضةُ النشر.
  static Timer? _heartbeat;

  /// عقدةُ حضوري.
  static DatabaseReference get _myPresenceRef =>
      database.ref().child('ConnectStatus').child(myChatId.toString());

  /// يتابع حضورَ صديق. ونداؤه مرّتين لصديقٍ واحدٍ لا يُضاعف المستمعين.
  static Future<void> watchPresenceOf(int friendId) async {
    if (_presenceSubs.containsKey(friendId)) return;
    await database.goOnline();
    _presenceSubs[friendId] = database
        .ref()
        .child('ConnectStatus')
        .child(friendId.toString())
        .onValue
        .listen((DatabaseEvent event) {
          final DateTime? seen = ChatPresence.parse(event.snapshot.value);
          if (seen != null) ChatPresence.remember(friendId, seen);
        });
  }

  /// يكفّ عن متابعة صديق.
  static Future<void> unwatchPresenceOf(int friendId) async {
    await _presenceSubs.remove(friendId)?.cancel();
  }

  /// اشتراكاتُ حضورِ التصميم القديم — انظر [listeningToConnectStatus].
  static final Map<int, StreamSubscription<DatabaseEvent>> _legacyStatusSubs =
      <int, StreamSubscription<DatabaseEvent>>{};

  /// متابعةُ الحضور للتصميم القديم — تناديها `single_page_chat_v1`.
  ///
  /// وترويسةُ التصميم القديم تقرأ النصَّ المفردَ في الحالة
  /// (`userConnectedStatuse`) لا خريطةَ [ChatPresence]، فتُغذّى الاثنتان من
  /// العقدة نفسِها: فالتصميمان يقرآن ما يُنشَر بالعقد نفسِه.
  ///
  /// ومستمعُها يُحفَظ هنا: كان `onValue.listen` بلا اشتراكٍ محفوظ، وتُنادى من
  /// داخل مستمعِ حالةٍ في تلك الشاشة — فمستمعٌ جديدٌ بكلّ نداء، وكلُّهم باقون
  /// بعد الخروج.
  static Future<void> listeningToConnectStatus({
    required String chatId,
    required int friendId,
  }) async {
    if (_legacyStatusSubs.containsKey(friendId)) return;
    await database.goOnline();
    _legacyStatusSubs[friendId] = database
        .ref()
        .child('ConnectStatus')
        .child(friendId.toString())
        .onValue
        .listen((DatabaseEvent event) {
          final DateTime? seen = ChatPresence.parse(event.snapshot.value);
          if (seen != null) ChatPresence.remember(friendId, seen);
          chatBloc.add(
            AddUserConntctSatuseEvent(
              userConnectedStatuse: event.snapshot.exists
                  ? event.snapshot.value.toString()
                  : " ",
              chatId: chatId,
            ),
          );
        });
  }

  /// يتابع حضورَ الطرف الآخر في كلّ محادثةٍ من [chats].
  ///
  /// المُتابَعون سلفاً يُتجاهَلون، والجديدُ وحدَه يُضاف — فلا يتراكم شيء.
  ///
  /// ولا منادي لها اليوم: صفُّ القائمة يعرض النشاطَ وحدَه ولا يعرض «متّصل
  /// الآن»، فلا معنى لاشتراكٍ بكلّ صفٍّ لا يقرؤه أحد. وتبقى لصفٍّ يعرض
  /// الحضورَ يوماً. ونداؤها من `base_page` معلَّقٌ هناك بهذا السبب.
  static void watchPresenceOfAll(List<Chat> chats) {
    for (final Chat chat in chats) {
      final int? friendId = otherMemberIdOf(chat, myChatId);
      if (friendId != null) watchPresenceOf(friendId);
    }
  }

  /// معرّفُ الطرف الآخر في محادثة، أو `null` إن لم يُعرف.
  ///
  /// ولا يُرفع استثناءٌ لمحادثةٍ بلا أعضاء: `firstWhere` بلا حارسٍ كانت تفعل،
  /// وهذا يُنادى على القائمة كلِّها فتكفي محادثةٌ واحدةٌ ناقصةٌ لإسقاط الباقي.
  static int? otherMemberIdOf(Chat chat, int me) {
    for (final ChannelMember member in chat.channelMembers ?? const []) {
      final int? id = member.userId ?? member.user?.id;
      if (id != null && id != me) return id;
    }
    return null;
  }

  /// يكفّ عن متابعة الجميع — عند الخروج من الحساب.
  static Future<void> unwatchAllPresence() async {
    for (final StreamSubscription<DatabaseEvent> sub in _presenceSubs.values) {
      await sub.cancel();
    }
    _presenceSubs.clear();
    for (final StreamSubscription<DatabaseEvent> sub
        in _legacyStatusSubs.values) {
      await sub.cancel();
    }
    _legacyStatusSubs.clear();
  }

  /// يبدأ نشرَ حضوري: مرّةً الآن، ثمّ كلَّ [ChatPresence.heartbeat].
  ///
  /// ويُنادى من قشرة التطبيق لا من شاشة، لأنّ الناشرَ كان في
  /// `ChatPageContent` — وهي تُفكَّك بتبديل التبويب، فيتوقّف النشرُ ويبدو
  /// صاحبُه غائباً والتطبيقُ مفتوحٌ بين يديه.
  static Future<void> startPublishingPresence() async {
    _heartbeat?.cancel();
    await publishPresence();
    _heartbeat = Timer.periodic(
      ChatPresence.heartbeat,
      (Timer _) => publishPresence(),
    );
  }

  /// يوقف النبضة. ولا يمحو آخرَ ظهورٍ منشور — فهو ما يقرؤه الطرفُ الآخر.
  static void stopPublishingPresence() {
    _heartbeat?.cancel();
    _heartbeat = null;
  }

  /// ينشر وقتي الآن، ويُوصي الخادمَ بما يكتبه إن سقط اتّصالي فجأةً.
  static Future<void> publishPresence() async {
    final DatabaseReference ref = _myPresenceRef;
    await database.goOnline();

    // وصيّةُ الانقطاع: يكتبها الخادمُ بوقته لحظةَ فقدِ الاتّصال — قتلُ
    // التطبيق أو انقطاعُ الشبكة. وبلا هذا يبقى آخرُ ظهورٍ على آخر نبضةٍ
    // نجحت، فيُقرأ صاحبُه متّصلاً دقائقَ بعد خروجه.
    //
    // وتُعاد مع كلّ نبضةٍ عن قصد: الخادمُ يُسقط الوصيّةَ بعد تنفيذها، فلولا
    // إعادتُها لما عملت إلّا مرّةً واحدةً في عمر الجلسة.
    await ref.onDisconnect().set(ServerValue.timestamp);

    await ref.set(serverNow().toIso8601String());
  }

  /// وقتي الآن **على ساعة الخادم**.
  ///
  /// وهذا عقدُ عقدةِ الحضور كلِّها. فجهازان لا تجمعهما ساعةٌ إلّا ساعةَ
  /// الخادم: مَن ساعتُه متأخّرةٌ نصفَ ساعةٍ ينشر ظهوراً قديماً نصفَ ساعة،
  /// فيُقرأ غائباً والتطبيقُ بين يديه.
  ///
  /// و[PrefsRepository.getdurtion] فارقُ الساعتين بالدقائق — يحسبه
  /// `GetDateTimeEvent` عند الإقلاع ومع كلّ عودةٍ من الخلفيّة.
  ///
  /// وكانت ثلاثُ اتّفاقاتٍ في المسار الواحد: `ChatPageContent` تنشر بساعة
  /// الخادم، و[publishPresence] كانت تنشر بساعة الجهاز، والقارئُ يطرح الفارقَ
  /// كما لو كان المنشورُ بساعة الخادم. فعلى جهازٍ ساعتُه صحيحةٌ الفارقُ صفرٌ
  /// فتتّفق الثلاثةُ صدفةً، وعلى غيره تختلف مرّتين. وهذا كذلك ما تكتبه
  /// وصيّةُ `onDisconnect`: `ServerValue.timestamp` وقتُ **الخادم**.
  static DateTime serverNow() => DateTime.now().toUtc().add(
    Duration(minutes: GetIt.I<PrefsRepository>().getdurtion ?? 0),
  );

  /// نشرُ حضورٍ بنصٍّ جاهز — ما كانت تناديه `ChatPageContent`.
  ///
  /// أُبقي للمتّصلين القدامى، ويُفضَّل [publishPresence]: فهي تضع الوصيّةَ
  /// وتكتب الوقتَ بصيغةٍ واحدةٍ لا تختلف باختلاف المنادي.
  static Future<void> sendUserStatus(String? description) async {
    if (description == null) return;
    await database.goOnline();
    await _myPresenceRef.set(description);
  }

  /// معرّفُ الطرف الآخر في محادثةٍ بمعرّفها، أو `null` إن لم تُعرف.
  ///
  /// وكانت ثلاثُ `firstWhere` بلا `orElse` هنا تبحث في الحالة نفسِها، تتلوها
  /// `channelMembers!` و`user!`: فمحادثةٌ خرجت من الحالة أو نقصَ أعضاؤها
  /// ترفع استثناءً من داخل حقل الكتابة — بكلّ ضغطةِ حرف.
  static int? _friendIdOfChannel(String channelId) {
    for (final Chat chat in <Chat>[
      ...chatBloc.state.chats,
      ...chatBloc.state.pinnedChats,
    ]) {
      if (chat.id == channelId || chat.localId == channelId) {
        return otherMemberIdOf(chat, myChatId);
      }
    }
    return null;
  }

  /// ينشر نشاطي في محادثة: «يكتب…»، «يسجّل مقطعاً صوتيّاً…»، «يرسل ملفّاً…».
  ///
  /// والقيمةُ تُكتب **فوق** سابقتها في عقدةٍ واحدة. وكانت `push().set(...)`:
  /// طفلٌ جديدٌ بكلّ ضغطةِ حرف — مئةُ حرفٍ مئةُ كتابةٍ ومئةُ إطلاقٍ عند
  /// القارئ لنصٍّ واحدٍ لا يتبدّل — ويبقى الأقدمُ أوّلَ العقدة فيُقرأ «يكتب…»
  /// بينما صاحبُه يُرسل ملفّاً. والكتابةُ فوقَها لا تُطلِق حدثاً إن لم تتبدّل
  /// القيمة.
  static Future<void> sendUserTransaction({
    required String channelId,
    String? description,
  }) async {
    if (description == null) return;
    final int? friendId = _friendIdOfChannel(channelId);
    if (friendId == null) return;
    await database.goOnline();
    final DatabaseReference typingRef = onUserTransactionRef(
      friendId: friendId.toString(),
    );

    // وصيّةُ الانقطاع: يمحو الخادمُ النشاطَ إن سقط اتّصالي فجأةً — قتلُ
    // التطبيق وأنا أكتب. وبلا هذا يبقى «يكتب…» على شاشة الطرف الآخر إلى أن
    // أكتب إليه مرّةً أخرى. وتُعاد مع كلّ كتابةٍ لأنّ الخادمَ يُسقطها بعد
    // تنفيذها. (وكانت في `typingConnectionListener` ولا منادي لها.)
    await typingRef.onDisconnect().remove();

    await typingRef.set(description);
  }

  static DatabaseReference onUserTransactionRef({required String friendId}) {
    return database
        .ref()
        .child('Transaction')
        .child(myChatId.toString())
        .child(friendId.toString());
  }

  /// يمحو نشاطي في محادثة — فيختفي «يكتب…» عن شاشة الطرف الآخر.
  ///
  /// وكانت `orElse: () => Chat()` تُسلّم `Chat()` ثمّ تُجبر `channelMembers!`
  /// عليه: استثناءٌ لمحادثةٍ ليست في الحالة. وإن وُجدت المحادثةُ وحدَها نقصَ
  /// عضوُها فـ`ChannelMember().userId.toString()` نصُّها `"null"` — فيُمحى
  /// `Transaction/{أنا}/null` وتبقى العقدةُ الحقيقيّة، فيبقى «يكتب…» معلّقاً.
  ///
  /// ولا يُمحى شيءٌ إن لم يُعرف الطرفُ الآخر: فالكتابةُ تتوقّف عند الشرط
  /// نفسِه، فلا عقدةَ كُتبت أصلاً.
  static void deleteUserTransaction({required String channelId}) {
    final int? friendId = _friendIdOfChannel(channelId);
    if (friendId == null) return;
    onUserTransactionRef(friendId: friendId.toString()).remove();
  }

  static typingConnectionListener({required String friendId}) async {
    final typingRef = onUserTransactionRef(friendId: friendId);
    await database.goOnline();
    typingSubscription = database.ref().child('.info/connected').onValue.listen(
      (event) {
        if (event.snapshot.value != null) {
          typingRef.onDisconnect().remove();
        }
      },
    );
  }

  static void disconnect() {
    if (!isSubscribed) return;
    if (typingSubscription != null) {
      typingSubscription?.cancel();
    }
    database.goOffline();
    isSubscribed = false;
  }

  /// يتابع نشاطَ الطرف الآخر («يكتب…»، «يسجّل مقطعاً صوتيّاً…») في كلّ
  /// محادثةٍ من [chats].
  ///
  /// وتُنادى مع كلّ ردِّ محادثاتٍ، والمُتابَعُ سلفاً يُتجاهَل.
  ///
  /// وكان هنا `if (isSubscribed) return;` في أوّلها و`isSubscribed = true` في
  /// آخرها: فأوّلُ ردٍّ ناجحٍ يشترك لمحادثاته، **وكلُّ ردٍّ بعده يخرج فوراً**.
  /// فمحادثةٌ تصل متأخّرةً — جديدةٌ أو من صفحةِ ترقيمٍ تالية — لا يُتابَع
  /// نشاطُها أبداً، ولا يظهر «يكتب…» فيها ما دام التطبيقُ مفتوحاً.
  ///
  /// والحارسُ انتقل إلى [listeningToTyping] نفسِها: تُتجاهَل المحادثةُ
  /// المُتابَعةُ وحدَها لا القائمةُ كلُّها.
  static void listenToAllChats(List<Chat> chats) {
    for (final Chat chat in chats) {
      final int? chatId = int.tryParse(chat.id.toString());
      if (chatId == null) continue;
      // و`channelMembers!` مع `firstWhere` بلا حارسٍ كانا يرفعان استثناءً
      // لمحادثةٍ بلا أعضاء أو ليس فيها إلّا أنا — **وسطَ الحلقة**، فتسقط
      // متابعةُ كلّ ما بعدها في القائمة.
      final int? friendId = otherMemberIdOf(chat, myChatId);
      if (friendId == null) continue;
      listeningToTyping(chatId: chatId, friendId: friendId);
    }
    isSubscribed = chats.isNotEmpty;
  }

  /// يكفّ عن متابعة النشاط — عند الخروج من الحساب.
  static Future<void> unwatchAllTyping() async {
    for (final StreamSubscription<DatabaseEvent> sub in _typingSubs.values) {
      await sub.cancel();
    }
    _typingSubs.clear();
    isSubscribed = false;
  }
}
