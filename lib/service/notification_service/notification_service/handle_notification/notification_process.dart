import 'dart:convert';
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';

import 'package:firebase_messaging/firebase_messaging.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    as fln;
import 'package:get_it/get_it.dart';
import 'package:trydos/core/api/methods/detect_server.dart';
import 'package:trydos/features/authentication/presentation/manager/auth_bloc.dart';

import 'package:trydos/features/home/presentation/manager/homeBloc/home_bloc.dart';
import 'package:trydos/features/home/presentation/manager/homeBloc/home_event.dart';

import '../../../../base_page.dart';
import '../../../../core/domin/repositories/prefs_repository.dart';
import '../../../../features/chat/data/models/my_chats_response_model.dart';
import '../../../../features/chat/presentation/manager/chat_bloc.dart';
import '../../../../features/chat/presentation/manager/chat_event.dart';
import '../../../../firebase_options.dart';
import 'handling_market_notifications.dart';
import 'i_notification_factory.dart';
import 'local_notification_service.dart';
import 'notification_type.dart';
import '../notification_utils/payload_model.dart';
import 'notificaton_factory_impl.dart';
import 'dart:convert' as convert;
import 'package:trydos/common/helper/dev_log.dart';

class NotificationProcess {
  static NotificationProcess? _instance;
  static String? myFcmToken;

  NotificationProcess._singleton();

  factory NotificationProcess() =>
      _instance ??= NotificationProcess._singleton();

  handleNotificationForLocal(String? payload) {
    if (payload != null) {
      final PayloadModel payloadModel = PayloadModel.fromJson(
        jsonDecode(payload),
      );
      INotificationFactory factory = NotificationFactoryImpl();
      NotificationType notification = factory.getNotificationType(
        NotificationTypeName.delivery,
      );
      notification.executeNotification(payloadModel);
    }
  }

  /// هل سُجّل مستمعُ تجديد الرمز؟ — مرّةً واحدةً في عمر التطبيق.
  static bool _refreshBound = false;

  /// رمزُ الإشعارات، أو `null` إن تعذّر — **ولا يرمي**.
  ///
  /// `getToken()` تطلب من خدمة Firebase Installations أن تُسجّل هذا التنصيب
  /// وتمنحه رمزَ تحقّق، ثمّ تطلب به رمزَ FCM. فتفشل لأسبابٍ خارج التطبيق كلِّها:
  /// `FIS_AUTH_ERROR` إن رفضت الخدمةُ بيانات `google-services.json`، وانقطاعُ
  /// شبكةٍ، وغيابُ خدمات Google Play على الجهاز.
  ///
  /// وكانت تُنادى عاريةً في تسعة مواضع:
  ///
  ///   * في `main.dart` بلا `await` — فالاستثناءُ غيرُ ملتقَطٍ أصلاً، وهو ما
  ///     يظهر في السجلّ `Unhandled Exception`.
  ///   * و**داخل مسار الدخول** بـ`await` (`auth_bloc` و`home_bloc`): فالخادمُ
  ///     يقبل الدخولَ ثمّ يسقط ما بعده — لا `LoginToChatEvent` ولا حفظَ
  ///     بيانات — لأنّ رمزَ إشعارٍ لم يُمنح. والإشعاراتُ خدمةٌ جانبيّة، لا شرطٌ
  ///     للدخول.
  ///
  /// والرمزُ يصل لاحقاً بلا إعادة تشغيل: `onTokenRefresh` يُطلق ما إن تتعافَ
  /// الخدمة، فيُخزَّن ويُرسَل حينها.
  Future<String?> _tokenOrNull() async {
    try {
      return await FirebaseMessaging.instance.getToken();
    } catch (error) {
      devLog('fcm token unavailable', error);
      _bindTokenRefresh();
      return null;
    }
  }

  /// يلتقط الرمزَ متى منحته الخدمةُ بعد فشلٍ سابق.
  void _bindTokenRefresh() {
    if (_refreshBound) return;
    _refreshBound = true;
    FirebaseMessaging.instance.onTokenRefresh.listen((String token) {
      if (token.length <= 6) return;
      myFcmToken = token;
      GetIt.I<PrefsRepository>().addFcmToken(token);
      fcmToken(null, null, null, null);
    }, onError: (Object error) => devLog('fcm token refresh failed', error));
  }

  Future fcmToken(
    String? mobilePhone,
    String? name,
    String? originalUserId,
    String? otpIdToken,
  ) async {
    if (GetIt.I<PrefsRepository>().getFcmTokens.length > 0) {
      if (GetIt.I<PrefsRepository>().getFcmTokens[0].length > 6) {
        myFcmToken = GetIt.I<PrefsRepository>().getFcmTokens[0];
      } else {
        myFcmToken = await _tokenOrNull();
      }
    } else {
      myFcmToken = await _tokenOrNull();
    }

    if (otpIdToken != null) {
      GetIt.I<AuthBloc>().add(
        LoginToChatEvent(
          fcmToken: myFcmToken ?? "",
          mobilePhone: mobilePhone,
          name: name,
          originalUserId: originalUserId,
          otpIdToken: otpIdToken,
        ),
      );
      return;
    }
    devLog("myFcmToken : ${myFcmToken}");
    if (myFcmToken != null) {
      /*  GetIt.I<AuthBloc>().add(
        StoreFcmTokenEvent(
          userId: GetIt.I<PrefsRepository>().myStoriesId ?? 0,
          fcmToken: myFcmToken!,
          serverName: ServerName.stories,
        ),
      );*/
      GetIt.I<AuthBloc>().add(
        StoreFcmTokenInChatEvent(
          userId: GetIt.I<PrefsRepository>().myChatId ?? 0,
          fcmToken: myFcmToken!,
          serverName: ServerName.chat,
        ),
      );
      devLog("myFcmToken :///////////////// ${myFcmToken}");
      GetIt.I<PrefsRepository>().addFcmToken(myFcmToken!);
      if (GetIt.I<PrefsRepository>().myMarketId != null) {
        GetIt.I<HomeBloc>().add(
          StoreFcmTokenOfMarketEvent(
            userId:
                int.tryParse(GetIt.I<PrefsRepository>().myMarketId ?? '') ?? -1,
            fcmToken: myFcmToken!,
          ),
        );
      }
    }
  }

  Future<void> _setForegroundNotificationPresentationOptions() async {
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
  }

  requestPermission() async {
    if (!Platform.isIOS) {
      return;
    }

    await FirebaseMessaging.instance.requestPermission();
  }

  setupInteractedMessage() {
    FirebaseMessaging.onMessageOpenedApp.listen((event) async {
      if (HandlingMarketNotifications.checkIfTheNotificationIsNotRelatedToChat(
        event,
      )) {
        HandlingMarketNotifications.dealWithNotificationFromMarket(
          convert.jsonDecode(event.data["body"] ?? ""),
          true,
        );
        return;
      }
      //   handleTappedNotificationOnTerminatedState();
      Map remoteMessage = convert.jsonDecode(event.data['data']);
      handleOpenChatPageFromNotificationInBackground(
        remoteMessage['prev_message_id'],
        (remoteMessage["parent_order_id"] != null &&
                remoteMessage["parent_order_id"] != "")
            ? remoteMessage["parent_order_id"]
            : remoteMessage['order_id'] ?? "",
        remoteMessage['order_group_id'] ?? "",
        remoteMessage["parent_order_id"] ?? "",
        message: Message.fromJson(remoteMessage['message']),
      );
    });
  }

  handleTappedNotificationOnTerminatedState() async {
    fln.NotificationAppLaunchDetails? details = await LocalNotificationService
        .localNotificationPlugin
        .getNotificationAppLaunchDetails();

    if (details != null) {
      if (details.didNotificationLaunchApp) {
        Message myMessage = Message.fromJson(
          convert.jsonDecode(
            details.notificationResponse!.payload!.split('##')[0],
          ),
        );
        devLog(myMessage.messageContent?.content);
        GetIt.I<ChatBloc>().add(
          GetChatsEvent(
            chatToNavigateFromTerminated: myMessage.channel,
            senderInfo: myMessage.senderUser,
            limit: 10,
          ),
        );
      }
    }
  }

  Future<void> init() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }

    await _setForegroundNotificationPresentationOptions();

    await LocalNotificationService.initialize();
  }
}
