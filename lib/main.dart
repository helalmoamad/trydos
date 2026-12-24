import 'dart:async';
import 'dart:io' show Platform;
import 'package:trydos/common/helper/dev_log.dart';
import 'package:flutter/foundation.dart' show kReleaseMode, kDebugMode;
import 'package:flutter/services.dart';
import 'dart:developer' as dev;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:trydos/core/utils/last_pages_tracker.dart';
import 'package:flutter_callkit_incoming/entities/android_params.dart';
import 'package:flutter_callkit_incoming/entities/call_event.dart';
import 'package:flutter_callkit_incoming/entities/call_kit_params.dart';
import 'package:flutter_callkit_incoming/entities/ios_params.dart';
import 'package:flutter_callkit_incoming/entities/notification_params.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:flutter_gemini/flutter_gemini.dart' as gemini;
import 'package:get_it/get_it.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:root_check_flutter/root_check_flutter.dart';
import 'package:trydos/common/constant/configuration/chat_url_routes.dart';
import 'package:trydos/common/constant/configuration/market_url_routes.dart';
import 'package:trydos/common/constant/configuration/stories_url_routes.dart';
import 'package:trydos/service/notification_service/notification_service/handle_notification/handling_market_notifications.dart';
import 'package:uuid/uuid.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:trydos/core/di/di_container.dart';
import 'package:trydos/features/authentication/presentation/manager/auth_bloc.dart';
import 'package:trydos/features/calls/presentation/bloc/calls_bloc.dart';
import 'package:trydos/features/chat/presentation/manager/chat_bloc.dart';
import 'package:trydos/service/notification_service/notification_service/handle_notification/local_notification_service.dart';
import 'package:trydos/service/notification_service/notification_service/handle_notification/notification_process.dart';
import 'package:trydos/trydos_application.dart';
import 'package:video_player/video_player.dart';
import 'common/helper/helper_functions.dart';
import 'core/domin/repositories/prefs_repository.dart';
import 'dart:convert' as convert;
import 'features/chat/data/models/my_chats_response_model.dart';
import 'features/chat/presentation/manager/chat_event.dart';

// ══════════════════════════════════════════════════════════════════════
//  مفتاحُ التصميم — بدّل هذا السطرَ وحدَه، وابنِ النسخة.
// ══════════════════════════════════════════════════════════════════════
//
//   true  →  التصميمُ الجديد (ألواح XD المنقولةُ من الويب)
//   false →  التصميمُ القديم
//
// ومنه تُشتقّ راياتُ الأقسام كلُّها، فلا يُبدَّل رقمان:
//
//   kNavDesignV2      ← الشريطُ السفليّ   (nav_v2/nav_bar_design.dart)
//   kChatDesignV2     ← الدردشة           (chat/pages/conversation_design.dart)
//   kProfileDesignV2  ← الملفُّ الشخصيّ    (profile_v2/profile_tab_design.dart)
//   kAuthDesignV2     ← تسجيلُ الدخول     (auth_v2/auth_design.dart)
//
// وهو `const`، فالفرعُ الآخرُ يُحذف من النسخة المبنيّة ولا يزيد حجمَها.
//
// حالةُ الأقسام عند `false`:
//   • الشريطُ السفليّ · الملفُّ الشخصيّ · قائمةُ الدردشات · حقلُ الكتابة
//     → تعود كما كانت: فروعُها القديمةُ قائمةٌ في ملفّاتها.
//   • شاشةُ المحادثة وصفحةُ معلوماتها وحواري التذكير والوسم → تعود، من
//     ملفّاتٍ مجاورةٍ تحمل القديمَ حرفاً بحرف (`*_v1.dart`)، أُخرجت من
//     `11a612ac`. والاختيارُ في `single_page_chat_host.dart`، وهي حلقةٌ
//     مُغلقةٌ على نفسها: القديمُ لا يُنادي جديداً.
//   • **المحفظة** → تغيب، وهذا صحيح: قسمٌ جديدٌ لا تصميمَ قديمَ له، ومدخلُه
//     بطاقةٌ في الملفّ الشخصيّ الجديد.
//   • **تسجيلُ الدخول** → تعود `RegistrationPage` القديمةُ بسبع صفحاتها كما
//     هي؛ والجديدةُ `RegistrationPageV2` تُدير شاشاتَ `auth_v2` على المنطق
//     نفسِه. والاختيارُ في `registration_host.dart`.
const bool kDesignV2 = false;

@pragma('vm:entry-point')
showCallKitIncoming(
  Map<String, dynamic> data,
  String currentUuid, {
  required bool isVideo,
  required bool isPrivate,
}) async {
  CallKitParams callKitParams = CallKitParams(
    id: currentUuid,
    nameCaller: data["message"]['channel']["channel_name"] ?? 'Un Known',
    appName: 'Trydos',
    avatar:
        data["message"]['channel']["photo_path"] ??
        'https://trydos.s3.ap-south-1.amazonaws.com/images/5TPxSXKGAv3kLkbKIz5noTTmaZBwXNtSpJMoh7lE.jpg',
    handle: data['payload']['mobilePhone'],
    type: isVideo ? 1 : 0,
    textAccept: isVideo ? 'Accept Video' : 'Accept Call',
    textDecline: 'Decline',
    missedCallNotification: const NotificationParams(
      showNotification: true,
      isShowCallback: true,
      subtitle: 'Missed call',
      callbackText: 'Call back',
    ),
    duration: 60000,
    extra: <String, dynamic>{
      'channel_id': data["message"]["channel_id"].toString(),
      'message_id': data["message"]["id"].toString(),
      'type': isVideo ? 'video' : 'voice',
      'is_private': isPrivate,
    },
    headers: <String, dynamic>{'apiKey': 'Abc@123!', 'platform': 'flutter'},
    android: AndroidParams(
      isCustomNotification: true,
      isImportant: true,
      isShowFullLockedScreen: true,
      isShowLogo: false,
      ringtonePath: 'system_ringtone_default',
      backgroundColor: isVideo ? '#2D1B4B' : '#0955fa',
      backgroundUrl:
          'https://trydos.s3.ap-south-1.amazonaws.com/images/5TPxSXKGAv3kLkbKIz5noTTmaZBwXNtSpJMoh7lE.jpg',
      actionColor: isVideo ? '#FF1744' : '#4CAF50',
      incomingCallNotificationChannelName: "Incoming Call",
      missedCallNotificationChannelName: "Missed Call",

      // ✅ إضافة خاصية الصوت القوي والاهتزاز
    ),
    ios: const IOSParams(
      iconName: 'CallKitLogo',
      handleType: 'generic',
      supportsVideo: true,
      maximumCallGroups: 2,
      maximumCallsPerCallGroup: 1,
      audioSessionMode: 'default',
      audioSessionActive: true,
      audioSessionPreferredSampleRate: 44100.0,
      audioSessionPreferredIOBufferDuration: 0.005,
      supportsDTMF: true,
      supportsHolding: true,
      supportsGrouping: false,
      supportsUngrouping: false,
      ringtonePath: 'system_ringtone_default',
    ),
  );
  await FlutterCallkitIncoming.showCallkitIncoming(callKitParams);
}

bool declineCallBecauseOfNotificationButton = false;

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (!isHydratedStorageInitialized) {
    HydratedBloc.storage = await HydratedStorage.build(
      storageDirectory: await getApplicationDocumentsDirectory(),
    );
    isHydratedStorageInitialized = true;
  }

  if (!isLoadDotenvFile) {
    await dotenv.load();
    isLoadDotenvFile = true;
  }

  if (!isDependencyInitialized) {
    await configureDependencies();
    isDependencyInitialized = true;
  }
  try {
    if (HandlingMarketNotifications.checkIfTheNotificationIsNotRelatedToChat(
      message,
    )) {
      LocalNotificationService().showNotificationWithPayload(
        message: message,
        fromBackGround: 1,
      );
      return;
    }
    Map<String, dynamic> remoteMessage = convert.jsonDecode(
      message.data['data'],
    );
    // نوعه في المظروف الخارجي لا في الجسم — انظر `isMessageReminderNotification`.
    // يُفحص قبل السلسلة لئلّا يسقط إلى `else` الأخير فيُعامَل كرسالة جديدة.
    // تبدّلُ عضويّةِ قناة — صامتٌ لا يُعرض منه شيء، ونوعُه في المظروف.
    if (isChannelMembershipChanged(message.data, remoteMessage)) return;
    if (isMessageReminderNotification(message.data, remoteMessage)) {
      LocalNotificationService().showReminderNotification(remoteMessage);
      return;
    }
    if (remoteMessage['type'] == 'VideoCallEvent' ||
        remoteMessage['type'] == 'VoiceCallEvent') {
      String currentUuid = const Uuid().v4();
      Map<String, dynamic> data = remoteMessage["message"];
      devLog("FFFFFFFFFFFFFFFDDDDDDDDDDDDDDDDDDDDDDD${data}");
      if (DateTime.now()
              .difference(
                HelperFunctions.getZonedDate(
                  DateTime.parse(data['created_at']),
                ),
              )
              .inMinutes >=
          1) {
        return;
      }
      if (kDebugMode)
        devLog("FFFFFFFFFFFFFFFDDDDDDDDDDDDDDDDDDDDDD//////////D${data}");
      GetIt.I<PrefsRepository>().saveRequestsData(
        null,
        null,
        null,
        null,
        null,
        null,
        null,
        error: '${message.data['type']} background  ${data['message_id']}',
      );

      GetIt.I<CallsBloc>().add(
        UpdateCurrentActiveCallIdEvent(id: data["id"].toString()),
      );

      FlutterCallkitIncoming.onEvent.listen((CallEvent? event) async {
        devLog("CALLKIT EVENT: ${event?.event.toString()}");
        devLog("CALLKIT BODY: ${event?.body.toString()}");

        switch (event!.event) {
          case Event.actionCallAccept:
            {
              // ✅ معالج قبول المكالمة - فتح التطبيق والانتقال لشاشة المكالمة
              if (kDebugMode)
                devLog(
                  "FFFFFFFFFFFFFFFDDDDDDDDDDDDDDDDDDDDDD///*/*** actionCallAccept triggered",
                );
              try {
                devLog("Event body: ${event.body}");
                if (kDebugMode)
                  devLog("Event body type: ${event.body.runtimeType}");
                devLog("Extra data: ${event.body['extra']}");
                if (kDebugMode)
                  devLog("Extra type: ${event.body['extra'].runtimeType}");

                // ✅ الحصول على بيانات المكالمة من extra - تحويل صحيح للنوع
                final extraData = event.body['extra'];

                if (extraData != null) {
                  // تحويل من Map<Object?, Object?> إلى Map<String, dynamic>
                  final callData = Map<String, dynamic>.from(extraData as Map);
                  devLog("Call data from extra: $callData");

                  final channelId = callData['channel_id']?.toString() ?? '';
                  final messageId = callData['message_id']?.toString() ?? '';
                  final type = callData['type']?.toString() ?? 'voice';

                  if (kDebugMode)
                    devLog(
                      "Extracted: channel=$channelId, message=$messageId, type=$type",
                    );

                  // تحديث ID المكالمة النشطة
                  GetIt.I<CallsBloc>().add(
                    UpdateCurrentActiveCallIdEvent(id: messageId),
                  );

                  if (kDebugMode)
                    devLog(
                      "✅ Call accepted successfully - waiting for app to open",
                    );
                } else {
                  if (kDebugMode)
                    devLog(
                      "❌ extraData is null - cannot extract call information",
                    );
                }
              } catch (e, stackTrace) {
                devLog("❌ Error in actionCallAccept: $e");
                devLog("Stack trace: $stackTrace");
              }
            }
            break;
          case Event.actionCallDecline:
            {
              if (!declineCallBecauseOfNotificationButton) {
                GetIt.I<CallsBloc>().add(
                  RejectVideoCallEvent(
                    duration: 0,
                    payload: {'Target': 'Application  From terminated'},
                    messageId: data["id"].toString(),
                  ),
                );
              }
            }
            break;
          case Event.actionCallTimeout:
            {
              if (!declineCallBecauseOfNotificationButton) {
                GetIt.I<CallsBloc>().add(
                  RejectVideoCallEvent(
                    duration: 0,
                    payload: {'Target': 'Application  From terminated'},
                    messageId: data["id"].toString(),
                  ),
                );
              }
            }
            break;
          default:
            break;
        }
        declineCallBecauseOfNotificationButton = false;
      });
      showCallKitIncoming(
        remoteMessage,
        currentUuid,
        isVideo: remoteMessage['type'] == 'VideoCallEvent',
        isPrivate: remoteMessage['is_private'] ?? false,
      );
    } else if (remoteMessage['type'] == 'RefuseCallEvent') {
      declineCallBecauseOfNotificationButton = true;
      Map<String, dynamic> data = remoteMessage;
      if (data['duration_in_seconds'] == null) {
        GetIt.I<CallsBloc>().add(IcreaseMissedCallEvent());
      } else if (data['duration_in_seconds']!.toString().contains("-1")) {
        GetIt.I<CallsBloc>().add(IcreaseMissedCallEvent());
      }

      if (data['message_id'].toString() !=
              GetIt.I<CallsBloc>().state.currentActiveCallId &&
          GetIt.I<CallsBloc>().state.currentActiveCallId != '-1') {
        return;
      }
      GetIt.I<PrefsRepository>().saveRequestsData(
        null,
        null,
        null,
        null,
        null,
        null,
        null,
        error: 'RefuseCall for message backGround ${data['message_id']}',
      );
      FlutterCallkitIncoming.endAllCalls();
      GetIt.I<CallsBloc>().add(UserInteractWithCall(rejectIt: true));
    } else if (remoteMessage['type'] == 'AnswerCallEvent') {
      declineCallBecauseOfNotificationButton = true;
      Map<String, dynamic> data = remoteMessage;
      if (data['message_id'].toString() !=
              GetIt.I<CallsBloc>().state.currentActiveCallId &&
          GetIt.I<CallsBloc>().state.currentActiveCallId != '-1') {
        return;
      }
      FlutterCallkitIncoming.endAllCalls();
      GetIt.I<CallsBloc>().add(UserInteractWithCall(rejectIt: false));
    } else if (remoteMessage['type'] == 'ChannelReceivedEvent') {
      GetIt.I<PrefsRepository>().setMessageReceivedStatusFromBackground(
        message.data['data'],
      );
    } else if (remoteMessage['type'] == 'ChannelWatchedEvent') {
      GetIt.I<PrefsRepository>().setMessageWatchStatusFromBackground(
        message.data['data'],
      );
    } else if (remoteMessage['type'] == 'UpdatingMessageEvent') {
      GetIt.I<PrefsRepository>().setRemovedMessageFromBackground(
        message.data['data'],
      );
    } else if (remoteMessage['type'] == 'ChannelUpdatedEvent') {
      Map<String, dynamic> data = remoteMessage;
      GetIt.I<PrefsRepository>().setMessageFromBackground(
        convert.jsonEncode(data['channel']),
      );
    } else if (remoteMessage['type'] == 'ChannelDeletedEvent') {
      Map<String, dynamic> data = remoteMessage;
      GetIt.I<PrefsRepository>().setRemovedChatFromBackground(
        data['channel_id'].toString(),
      );
    } else if (remoteMessage['type'] == 'ChannelMembershipChangedEvent') {
      // إشعارٌ صامت: حظرٌ وقع أو فُكّ. **لا يُعرض منه شيء**، ولا يُحفظ منه
      // شيء: حمولتُه فارغةٌ (`"data": "{}"`) عن قصد، والخبرُ كلُّه أنّ شيئاً
      // تبدّل. فتُقرأ العضويّاتُ من الخادم عند أوّل عودةٍ إلى الواجهة —
      // `refreshChannelMemberships` في `base_page`.
      //
      // وفرعٌ صريحٌ له وإن كان `else` الأخيرُ يخرج عند غياب `message`: ذاك
      // خروجٌ بالمصادفة، وإضافةُ الخادمِ حقلاً إلى الحمولة يوماً تُسقطه في
      // مسار الرسائل فيظهر إشعارٌ لا يجوز ظهوره.
      return;
    } else {
      if (remoteMessage['message'] == null) return;
      Message myMessage = Message.fromJson(remoteMessage['message']);
      if (myMessage.senderUserId != GetIt.I<PrefsRepository>().myChatId) {
        GetIt.I<ChatBloc>().add(
          NotifyThatIReceivedMessageEvent(channelId: myMessage.channelId!),
        );
      }

      GetIt.I<PrefsRepository>().setMessageFromBackground(
        convert.jsonEncode(remoteMessage['message']),
      );
      if (myMessage.channel!.channelMembers!
                  .firstWhere(
                    (element) =>
                        element.userId == GetIt.I<PrefsRepository>().myChatId,
                  )
                  .mute !=
              1 &&
          myMessage.senderUserId != GetIt.I<PrefsRepository>().myChatId) {
        LocalNotificationService().showNotificationWithPayload(
          message: message,
          fromBackGround: 1,
        );
      }
    }
  } catch (e, st) {
    debugPrint(e.toString());
    debugPrint(st.toString());
  }
}

bool isHydratedStorageInitialized = false;
// 🖼️ صور أثناء السكرول - تقليل للسلاسة
//final Semaphore imageBanner = Semaphore(1); // تقليل لمنع تأثير السكرول
//final Semaphore imageCategoryBoutiques = Semaphore(1); // تقليل من 2 → 1
//final Semaphore syncColorImages = Semaphore(1); // تقليل من 5 → 3
//final Semaphore productListingImages = Semaphore(1); // تقليل من 3 → 2
//final Semaphore categoryListingImages = Semaphore(1); // ممتاز
//final Semaphore brandListingImages = Semaphore(1); // ممتاز
//final Semaphore productDetailsImages = Semaphore(1); // ممتاز

// 📡 طلبات البيانات - زيادة للسرعة
//final Semaphore prefechMainCategory = Semaphore(5); // زيادة من 1 → 3
//final Semaphore prefechBoutiques = Semaphore(8); // ممتاز - كما فعلت
//final Semaphore prefechFiveFilter = Semaphore(3); // زيادة من 1 → 3
bool isLoadDotenvFile = false;
bool isDependencyInitialized = false;
Timer? timer;
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
bool notificationClicked = false;
//todo this list will store on it the api's that we try to load it and returned a failure for the first time so we check if it's not  in this list we try to reload it
List<String> isFailedTheFirstTime = [];
List<String> apisMustNotToRequest = [];
List<String> productIdToSaveRedeemTimer = [];
//List<String> productSlugToSaveVideoTimer = [];
Map<String, VideoPlayerController> videoProductInListingController = {};
/*void clearvideoProductInListingController({required String productSlug}) {
  /* if (productSlug != "") {
    videoProductInListingController[productSlug]?.dispose();
    videoProductInListingController.remove(productSlug);
  } else {
    videoProductInListingController.forEach((key, value) => value.dispose());
    videoProductInListingController = {};
  }*/
}*/

int applicationVersion = 181;

/// Initializes PostHog analytics / session replay from values stored in `.env`.
/// Native auto-init is disabled (see AndroidManifest.xml / Info.plist) so the
/// SDK is configured here using [PostHogConfig]. Skipped when no key is set.
Future<void> _initPostHog() async {
  final apiKey = dotenv.env['POSTHOG_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    dev.log('PostHog: POSTHOG_KEY is missing, skipping initialization.');
    return;
  }
  dev.log('PostHog: apiKey');
  final config = PostHogConfig(apiKey)
    ..host = dotenv.env['POSTHOG_HOST'] ?? 'https://us.i.posthog.com'
    ..captureApplicationLifecycleEvents = true
    ..sessionReplay = true
    ..debug = !kReleaseMode;

  await Posthog().setup(config);
}

/// Asks the platform once whether the device is rooted.
///
/// Two deliberate limits, both of them narrowing where the block applies:
///
/// * **Release builds only.** The plugin reports a device as rooted when
///   `Build.TAGS` carries `test-keys`, which is true on every Android
///   emulator. Blocking in debug and profile would lock the team and the
///   integration tests out of the app. Real users always run a release build
///   (APK or AAB), so the protection is still there where it matters.
/// * **Android only.** The iOS side is on hold. The plugin's jailbreak check
///   reports "jailbroken" when a `sysctl` call *succeeds*, which is the normal
///   case on a healthy iPhone, so it would very likely block every iOS user.
///   Turn iOS on only after testing on a real, non-jailbroken device.
///
/// On failure this returns `false` (fail-open): a broken plugin call on a
/// healthy device must never lock out a real user. If this app ever decides
/// that safety beats availability, change it to `true` and accept that some
/// legitimate users will be blocked.
///
/// To see the block screen while developing, make this return `true` for a
/// moment — the `kReleaseMode` guard below hides it otherwise.
Future<bool> _checkDeviceRooted() async {
  if (!kReleaseMode || !Platform.isAndroid) return false;
  try {
    return await RootCheckFlutter.isDeviceRooted;
  } catch (e, st) {
    dev.log('Root check failed: $e', stackTrace: st);
    return false;
  }
}

void main() async {
  // debugPrintRebuildDirtyWidgets = true;
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // ⚡ إعدادات محسنة لمنع التعليق عند أول فتح للتطبيق
  //_configureFirstLaunchOptimizations();

  HydratedBloc.storage = await HydratedStorage.build(
    storageDirectory: await getApplicationDocumentsDirectory(),
  );
  isHydratedStorageInitialized = true;

  // 🎯 إعدادات بسيطة فقط - دع Flutter يدير الذاكرة!
  // _applySimpleScrollOptimizations();

  // debugPrint('✅ إزالة كل التدخلات الضارة - اعتماد كامل على Flutter');
  //debugPrint('🎯 إعدادات بسيطة: 50MB image cache، بدون مراقبة أو تنظيف قسري');

  await Future.wait([
    EasyLocalization.ensureInitialized(),
    dotenv.load(),
    configureDependencies(),
  ]);

  await _initPostHog();

  await NotificationProcess().init();
  //GetIt.I<PreCachingImageBloc>().add(RemoveUrlThatNotUsedEvent());
  isLoadDotenvFile = true;

  await GetIt.I<PrefsRepository>().setOnMessageRun(false);

  GetIt.I<PrefsRepository>().removeMainCategoryHasPerfechedWhenOpenApp(false);

  //GetIt.I<PrefsRepository>().removeBoutiqueHasPerfechedWhenOpenApp(false);
  //GetIt.I<PrefsRepository>().removeFiveFilterHasPerfechedWhenOpenApp();
  //await Eraser.clearAllAppNotifications();
  // عدم مسح الرسائل عند فتح التطبيق من إشعار دردشة (terminated) حتى يقرأها base_page
  final launchDetails = await LocalNotificationService.localNotificationPlugin
      .getNotificationAppLaunchDetails();
  final isChatNotificationLaunch =
      launchDetails?.notificationResponse?.payload?.contains(
        '#prevMessageId#',
      ) ??
      false;
  if (!isChatNotificationLaunch) {
    await GetIt.I<PrefsRepository>().removeMessageFromBackground();
  }

  await NotificationProcess().setupInteractedMessage();

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);
  FirebaseAnalytics.instance.setSessionTimeoutDuration(
    const Duration(seconds: 20),
  );
  GetIt.I<PrefsRepository>().addFcmToken("");
  GetIt.I<PrefsRepository>().setTimerForOtpRunning(false);
  fetchServersUrlsFromSharedPreference();
  //* GetIt.I<PrefsRepository>().removeRedeemDateForAnyProductFinished();

  isDependencyInitialized = true;
  GetIt.I<AuthBloc>().add(GetUserCountryEvent());
  NotificationProcess().fcmToken(null, null, null, null);
  gemini.Gemini.init(apiKey: dotenv.env['Gemini']!);
  gemini.Gemini.enableDebugging = kDebugMode;
  // Log only whether a token exists. The value itself must never reach the
  // device log, because crash reporters and other tools can read it.
  final prefsForLog = GetIt.I<PrefsRepository>();
  devLog(
    'tokens present -> market: ${prefsForLog.marketToken != null}, '
    'chat: ${prefsForLog.chatToken != null}, '
    'stories: ${prefsForLog.storiesToken != null}',
  );
  // Device integrity check. It runs once, after the init above (localization is
  // already loaded, so the block screen can read its translations) and before
  // any real UI is shown. The result only travels as one bool to the root
  // widget, which then builds a different widget tree. It is always `false` in
  // debug and profile builds and on iOS — see `_checkDeviceRooted`.
  final isDeviceRooted = await _checkDeviceRooted();

  await SentryFlutter.init(
    (options) {
      options.dsn = dotenv.env['SENTRY_DNS'];
      options.tracesSampleRate = 0.0;
      options.enableUserInteractionBreadcrumbs = false;
      options.beforeBreadcrumb = (bread, hint) {
        if (bread?.category == "ui.scroll" ||
            (bread?.message?.contains("scroll") ?? false)) {
          return null;
        }
        return bread;
      };
    },
    appRunner: () {
      // معالج أخطاء Flutter واحد للتطبيق كلّه.
      //
      // `FlutterError.onError` حقل ساكن واحد: كل إسناد يمحو ما قبله. كان
      // مُسنداً في 179 موضعاً، فكان آخر ويدجت يُبنى هو من يقرّر — وكان ذلك
      // يمحو المعالج الذي ثبّتته SentryFlutter.init قبل سطور، فلا تصل أخطاء
      // إطار العمل إلى Sentry إطلاقاً.
      //
      // هنا نُسنده مرّة واحدة، وبعد تهيئة Sentry، ونستدعي معالجها بعد تسجيلنا
      // بدل أن نستبدله. حذف `previous?.call` يعيد تعطيل Sentry بصمت.
      final previousOnError = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        LastPagesTracker.sendErrorToBlocAndLog(details);
        previousOnError?.call(details);
      };

      runApp(
        DefaultAssetBundle(
          bundle: SentryAssetBundle(),
          child: TrydosApplication(
            navKey: navigatorKey,
            isSecurityIssueFound: isDeviceRooted,
          ),
        ),
      );
    },
  );
}

/// ⚡ إعدادات محسنة لمنع التعليق عند أول فتح للتطبيق
/*void _configureFirstLaunchOptimizations() {
  // تقليل حد الكاش للصور أثناء الفتحة الأولى
  PaintingBinding.instance.imageCache.maximumSizeBytes =
      50 * 1024 * 1024; // 50MB بدلاً من 150MB
}

/// 🎯 تحسينات بسيطة ومضمونة للتمرير (بدلاً من المدراء المعقدين)
void _applySimpleScrollOptimizations() {
  try {
    // 📊 إعدادات كاش الصور الأساسية
    PaintingBinding.instance.imageCache.maximumSizeBytes =
        50 * 1024 * 1024; // 50MB
    PaintingBinding.instance.imageCache.maximumSize = 200; // عدد الصور

    debugPrint('🎯 تم تطبيق التحسينات البسيطة للتمرير');
    debugPrint('📊 كاش الصور: 50MB، عدد الصور: 200');
    debugPrint('⚡ إزالة المدراء المعقدين لتحسين الأداء');
  } catch (e) {
    debugPrint('⚠️ خطأ في التحسينات البسيطة: $e');
  }
}*/

fetchServersUrlsFromSharedPreference() async {
  if (GetIt.I<PrefsRepository>().getMarketUrl != null) {
    MarketUrls.setBaseUrl = GetIt.I<PrefsRepository>().getMarketUrl!;
  }
  if (GetIt.I<PrefsRepository>().getChatUrl != null) {
    ChatUrls.setBaseUrl = GetIt.I<PrefsRepository>().getChatUrl!;
  }
  if (GetIt.I<PrefsRepository>().getStoryUrl != null) {
    StoriesUrls.setBaseUrl = GetIt.I<PrefsRepository>().getStoryUrl!;
  }
}
