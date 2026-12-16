import 'package:flutter/foundation.dart' hide Category;
import 'dart:async';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:stream_transform/stream_transform.dart';
import 'package:trydos/common/helper/helper_functions.dart';
import 'package:trydos/core/api/token_refresh_coordinator.dart';
import 'package:trydos/core/error/error_manager.dart';
import 'package:trydos/core/use_case/use_case.dart';
import 'package:trydos/core/utils/extensions/string.dart';
import 'package:trydos/features/authentication/data/models/get_user_country_response_model.dart';
import 'package:trydos/features/authentication/domain/use_cases/create_wallet_usecase.dart';
import 'package:trydos/features/authentication/domain/use_cases/delete_fcm_from_chat_usecase.dart';
import 'package:trydos/features/authentication/domain/use_cases/generating_token_for_comment.dart';
import 'package:trydos/features/authentication/domain/use_cases/refresh_chat_token_usecase.dart';
import 'package:trydos/features/authentication/domain/use_cases/refresh_comment_token_usecase.dart';
import 'package:trydos/features/authentication/domain/use_cases/refresh_stories_token_usecase.dart';
import 'package:trydos/features/authentication/domain/use_cases/verify_otp_in_profile_usecase.dart';
import 'package:trydos/features/authentication/domain/use_cases/get_user_country_usecase.dart';
import 'package:trydos/features/authentication/domain/use_cases/refresh_token_usecase.dart';
import 'package:trydos/features/authentication/domain/use_cases/register_guest_usecase.dart';
import 'package:trydos/features/authentication/domain/use_cases/send_otp_usecase.dart';
import 'package:trydos/features/authentication/domain/use_cases/store_fcm_usecase.dart';
import 'package:trydos/features/authentication/domain/use_cases/update_chat_user_name_usecase.dart';
import 'package:trydos/features/authentication/domain/use_cases/update_name_usecase.dart';
import 'package:trydos/features/authentication/domain/use_cases/update_stories_user_usecase.dart';
import 'package:trydos/features/authentication/domain/use_cases/verify_guest_phone_usecase.dart';
import 'package:trydos/features/authentication/domain/use_cases/verify_otp_signin_usecase.dart';
import 'package:trydos/features/chat/presentation/manager/chat_bloc.dart';
import 'package:trydos/features/dashBoard/presentation/bloc/dashBoard_bloc.dart';
import 'package:trydos/features/home/presentation/manager/homeBloc/home_bloc.dart';
import 'package:trydos/features/story/presentation/bloc/story_bloc.dart';
import '../../../../common/helper/show_message.dart';
import '../../../../core/api/methods/detect_server.dart';
import '../../../../core/domin/repositories/prefs_repository.dart';
import '../../../../main.dart';
import '../../domain/use_cases/login_to_wallet_usecase.dart';
import '../../../../service/notification_service/notification_service/handle_notification/notification_process.dart';
import '../../../chat/presentation/manager/chat_event.dart';
import '../../../home/presentation/manager/homeBloc/home_event.dart';
import '../../data/models/verify_otp_sign_up_and_in_response_model.dart';
import '../../domain/use_cases/create_user_usecase.dart';
import '../../domain/use_cases/get_customer_info_usecase.dart';
import '../../domain/use_cases/login_to_chat_usecase.dart';
import '../../domain/use_cases/login_to_stories_usecase.dart';
import '../../domain/use_cases/verify_otp_signup_usecase.dart';
import 'package:trydos/common/helper/dev_log.dart';

part 'auth_event.dart';

part 'auth_state.dart';

const throttleDuration = Duration(minutes: 2);

EventTransformer<E> throttleDroppable<E>(Duration duration) {
  return (events, mapper) {
    return droppable<E>().call(events.throttle(duration), mapper);
  };
}

@LazySingleton()
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(
    this.updateStoriesUserUseCase,
    this.updateChatUserNameUseCase,
    this.createUserUseCase,
    this.loginToChatUseCase,
    this.loginToStoriesUseCase,
    this.storeFcmUseCase,
    this.verifyOtpInProfileUseCase,
    this.updateNameUseCase,
    this.refreshChatTokenUseCase,
    this.registerGuestUseCase,
    this.createWalletUseCase,

    this.loginToWalletUseCase,
    this.generateTokenForCommentUseCase,
    this.sendOtpUseCase,
    this.getCustomerInfoUseCase,
    this.verifyOtpFromGuestUseCase,
    this.verifyOtpSignInUseCase,
    this.getUserCountryUseCase,
    this.deleteFcmFromChatUseCase,
    this.verifyOtpSignUpUseCase,
    this.refreshTokenUseCase,
    this.refreshStoriesTokenUseCase,
    this.refreshCommentTokenUseCase,
  ) : super(const AuthState()) {
    on<AuthEvent>((event, emit) {});
    on<CreateUserEvent>(
      _onCreateUserEvent,
      transformer: throttleDroppable(throttleDuration),
    );
    on<UpdateStoriesUserEvent>(
      _onUpdateStoriesUserEvent,
      transformer: throttleDroppable(throttleDuration),
    );
    on<UpdateChatUserNameEvent>(
      _onUpdateChatUserNameEvent,
      transformer: throttleDroppable(throttleDuration),
    );
    on<RefreshChatTokenEvent>(
      _onRefreshChatTokenEvent,
      transformer: throttleDroppable(const Duration(seconds: 10)),
    );
    on<RefreshStoriesTokenEvent>(
      _onRefreshStoriesTokenEvent,
      transformer: throttleDroppable(const Duration(seconds: 10)),
    );
    on<RefreshCommentTokenEvent>(
      _onRefreshCommentTokenEvent,
      transformer: throttleDroppable(const Duration(seconds: 10)),
    );
    on<LoginToChatEvent>(
      _onLoginToChatEvent,
      transformer: throttleDroppable(const Duration(seconds: 10)),
    );
    on<LoginToStoriesEvent>(
      _onLoginToStoriesEvent,
      transformer: throttleDroppable(const Duration(seconds: 10)),
    );
    // تسجيل الدخول إلى سيرفر المحفظة (RDB) بعد التحقق من الرقم — معطّل.
    /* on<LoginToWalletEvent>(
      _onLoginToWalletEvent,
      transformer: throttleDroppable(const Duration(seconds: 10)),
    );*/
    on<StoreFcmTokenInStoryEvent>(
      _onStoreFcmTokenInStoryEvent,
      transformer: throttleDroppable(const Duration(seconds: 10)),
    );
    on<StoreFcmTokenInChatEvent>(
      _onStoreFcmTokenInChatEvent,
      transformer: throttleDroppable(const Duration(seconds: 10)),
    );
    on<SendOtpEvent>(
      _onSendOtpEvent,
      transformer: throttleDroppable(const Duration(seconds: 10)),
    );
    on<VerifyOtpSignInEvent>(
      _onVerifyOtpSignInEvent,
      transformer: throttleDroppable(const Duration(seconds: 2)),
    );
    on<VerifyOtpInProfileEvent>(_onVerifyOtpInProfileEvent);
    on<DeleteFcmTokenFromChatEvent>(_onDeleteFcmTokenFromChatEvent);
    on<VerifyOtpSignUpEvent>(
      _onVerifyOtpSignUpEvent,
      transformer: throttleDroppable(const Duration(seconds: 2)),
    );
    on<VerifyOtpFromGuestEvent>(
      _onVerifyGuestPhoneEvent,
      transformer: throttleDroppable(const Duration(seconds: 2)),
    );
    on<RegisterGuestEvent>(
      _onRegisterGuestEvent,
      transformer: throttleDroppable(const Duration(seconds: 3)),
    );
    on<RefreshTokenEvent>(
      _onRefreshTokenEvent,
      transformer: throttleDroppable(const Duration(seconds: 10)),
    );
    on<ShowSessionExpiredEvent>(_onShowSessionExpiredEvent);
    on<UpdateNameEvent>(
      _onUpdateNameEvent,
      transformer: throttleDroppable(throttleDuration),
    );
    on<GetCustomerInfoEvent>(
      _onGetCustomerInfoEvent,
      transformer: restartable(),
    );
    on<GetUserCountryEvent>(
      _onGetUserCountryEvent,
      //transformer: throttleDroppable(throttleDuration)
    );
    // إنشاء محفظة للمستخدم على سيرفر RDB — معطّل.
    // on<CreateWalletEvent>(_onCreateWalletEvent);

    on<GenerateTokenForCommentEvent>(_onGenerateTokenForCommentEvent);
  }

  final LoginToChatUseCase loginToChatUseCase;
  final LoginToStoriesUseCase loginToStoriesUseCase;
  final CreateUserUseCase createUserUseCase;
  final StoreFcmUseCase storeFcmUseCase;
  final SendOtpUseCase sendOtpUseCase;
  final GeneratingTokenForCommentUseCase generateTokenForCommentUseCase;
  final VerifyOtpSignInUseCase verifyOtpSignInUseCase;
  final VerifyOtpSignUpUseCase verifyOtpSignUpUseCase;
  final CreateWalletUseCase createWalletUseCase;

  final VerifyOtpFromGuestUseCase verifyOtpFromGuestUseCase;
  final RegisterGuestUseCase registerGuestUseCase;
  final RefreshTokenUseCase refreshTokenUseCase;
  final RefreshChatTokenUseCase refreshChatTokenUseCase;
  final RefreshStoriesTokenUseCase refreshStoriesTokenUseCase;
  final RefreshCommentTokenUseCase refreshCommentTokenUseCase;
  final UpdateNameUseCase updateNameUseCase;
  final LoginToWalletUseCase loginToWalletUseCase;
  final DeleteFcmFromChatUseCase deleteFcmFromChatUseCase;
  final GetCustomerInfoUseCase getCustomerInfoUseCase;
  final GetUserCountryUseCase getUserCountryUseCase;
  final VerifyOtpInProfileUseCase verifyOtpInProfileUseCase;
  final UpdateStoriesUserUseCase updateStoriesUserUseCase;
  final UpdateChatUserNameUseCase updateChatUserNameUseCase;
  final PrefsRepository _prefsRepository = GetIt.I<PrefsRepository>();

  FutureOr<void> _onCreateUserEvent(
    CreateUserEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(createUserStatus: CreateUserStatus.loading));

    final response = await createUserUseCase(
      CreateUserParams(
        mobilePhone: event.mobilePhone,
        password: event.password,
        name: event.name,
      ),
    );
    response.fold(
      (l) => emit(state.copyWith(createUserStatus: CreateUserStatus.failure)),
      (r) {
        emit(state.copyWith(createUserStatus: CreateUserStatus.success));
      },
    );
  }

  FutureOr<void> _onLoginToChatEvent(
    LoginToChatEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(loginToChatStatus: LoginToChatStatus.loading));

    final response = await loginToChatUseCase(
      LoginToChatParams(
        mobilePhone: event.mobilePhone!.replaceFirst("+", ""),
        otpIdToken: event.otpIdToken,
        name: event.name,
        originalUserId: event.originalUserId,
      ),
    );
    await response.fold(
      (l) {
        if (ErrorManager.shouldRetry('LoginToChatEvent', l.statusCode)) {
          add(
            LoginToChatEvent(
              mobilePhone: event.mobilePhone,
              otpIdToken: event.otpIdToken,
              name: event.name,
              fcmToken: event.fcmToken,
              originalUserId: event.originalUserId,
            ),
          );
          ErrorManager.incrementRetry('LoginToChatEvent');
        }
        emit(state.copyWith(loginToChatStatus: LoginToChatStatus.failure));
        showMessage(
          "fail to log in to chat",
          foreGroundColor: Colors.white,
          hasError: true,
          backGroundColor: Colors.black,
          showInRelease: true,
        );
        _prefsRepository.setLogInToChat(false);
      },
      (r) async {
        _prefsRepository.setLogInToChat(true);
        ErrorManager.resetRetry('LoginToChatEvent');
        final id = r.data!.id;
        final token = r.data!.accessToken;
        final name = r.data!.name;
        final photo = r.data!.photoPath;
        final checkToken = token?.isNotEmpty ?? false;
        GetIt.I<ChatBloc>().add(
          UpdateProfileInChatEvent(
            userId: _prefsRepository.myMarketId.toString(),
            name: _prefsRepository.myMarketName ?? "",
            photo: _prefsRepository.myProfilePhoto ?? "",
            phone: r.data?.mobilePhone ?? "",
          ),
        );
        if (checkToken) {
          await _prefsRepository.setChatToken(token!);
          await _prefsRepository.setChatRefreshToken(r.data?.refreshToken);
          await _prefsRepository.setMyChatId(id!);
          await _prefsRepository.setMyChatName(name ?? 'No Name');
          await _prefsRepository.setMyChatPhoto(photo);
        }
        emit(state.copyWith(loginToChatStatus: LoginToChatStatus.success));
        NotificationProcess().fcmToken(null, null, null, null);

        apisMustNotToRequest.remove('GetChatsEvent');
        GetIt.I<ChatBloc>().add(const GetChatsEvent(limit: 10));
      },
    );
  }

  FutureOr<void> _onDeleteFcmTokenFromChatEvent(
    DeleteFcmTokenFromChatEvent event,
    Emitter<AuthState> emit,
  ) async {
    if (_prefsRepository.chatToken.isNullOrEmpty) {
      return;
    }
    await deleteFcmFromChatUseCase(DeleteFcmParams(fcmToken: event.fcmToken));
  }

  FutureOr<void> _onStoreFcmTokenInStoryEvent(
    StoreFcmTokenInStoryEvent event,
    Emitter<AuthState> emit,
  ) async {
    if (event.serverName == ServerName.chat) {
      return;
    }
    if ((_prefsRepository.storiesToken?.length ?? 0) < 7) {
      return;
    }
    final response = await storeFcmUseCase(
      StoreFcmParams(
        userId: event.userId,
        fcmToken: event.fcmToken,
        serverName: event.serverName,
      ),
    );
    response.fold(
      (l) {
        if (ErrorManager.shouldRetry('StoreFcmTokenEvent', l.statusCode)) {
          add(
            StoreFcmTokenInStoryEvent(
              userId: event.userId,
              fcmToken: event.fcmToken,
              serverName: event.serverName,
            ),
          );
          ErrorManager.incrementRetry('StoreFcmTokenEvent');
        }
      },
      (r) {
        ErrorManager.resetRetry('StoreFcmTokenEvent');
        final id = r.data!.id;
        _prefsRepository.setFcmTokenId(id!);
      },
    );
  }

  FutureOr<void> _onStoreFcmTokenInChatEvent(
    StoreFcmTokenInChatEvent event,
    Emitter<AuthState> emit,
  ) async {
    if (event.serverName == ServerName.stories) {
      return;
    }
    if ((_prefsRepository.chatToken?.length ?? 0) < 7) {
      return;
    }
    final response = await storeFcmUseCase(
      StoreFcmParams(
        userId: event.userId,
        fcmToken: event.fcmToken,
        serverName: event.serverName,
      ),
    );
    response.fold(
      (l) {
        if (ErrorManager.shouldRetry('StoreFcmTokenEvent', l.statusCode)) {
          add(
            StoreFcmTokenInChatEvent(
              userId: event.userId,
              fcmToken: event.fcmToken,
              serverName: event.serverName,
            ),
          );
          ErrorManager.incrementRetry('StoreFcmTokenEvent');
        }

        emit(state.copyWith(loginToChatStatus: LoginToChatStatus.failure));
      },
      (r) {
        ErrorManager.resetRetry('StoreFcmTokenEvent');
        final id = r.data!.id;
        _prefsRepository.setFcmTokenId(id!);

        emit(state.copyWith(loginToChatStatus: LoginToChatStatus.success));
      },
    );
  }

  FutureOr<void> _onSendOtpEvent(
    SendOtpEvent event,
    Emitter<AuthState> emit,
  ) async {
    _prefsRepository.clearVerificationId();
    emit(state.copyWith(sendOtpStatus: SendOtpStatus.loading));
    final response = await sendOtpUseCase(
      SendOtpParams(isViaWhatsApp: event.isViaWhatsApp, phone: event.phone),
    );
    response.fold(
      (l) {
        if (ErrorManager.shouldRetry('SendOtpEvent', l.statusCode)) {
          add(
            SendOtpEvent(
              isViaWhatsApp: event.isViaWhatsApp,
              phone: event.phone,
            ),
          );
          ErrorManager.incrementRetry('SendOtpEvent');
        }
        emit(
          state.copyWith(
            sendOtpStatus: SendOtpStatus.failure,
            sendOtpError: 'please wait some seconds and try again',
          ),
        );
      },
      (r) {
        ErrorManager.resetRetry('SendOtpEvent');
        _prefsRepository.setVerificationId(r.data!.verificationId!);
        emit(state.copyWith(sendOtpStatus: SendOtpStatus.success));
      },
    );
  }

  FutureOr<void> _onVerifyGuestPhoneEvent(
    VerifyOtpFromGuestEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state.copyWith(
        verifyOtpFromGuestStatus: VerifyOtpFromGuestStatus.loading,
      ),
    );
    final response = await verifyOtpFromGuestUseCase(
      VerifyOtpFromGuestParams(
        otp: event.otp,
        verificationId: event.verificationId,
      ),
    );
    await response.fold(
      (l) {
        if (ErrorManager.shouldRetry('VerifyOtpFromGuestEvent', l.statusCode)) {
          add(
            VerifyOtpFromGuestEvent(
              otp: event.otp,
              verificationId: event.verificationId,
            ),
          );
          ErrorManager.incrementRetry('VerifyOtpFromGuestEvent');
        }
        emit(
          state.copyWith(
            verifyOtpFromGuestStatus: VerifyOtpFromGuestStatus.failure,
          ),
        );
      },
      (r) async {
        ErrorManager.resetRetry('VerifyOtpFromGuestEvent');
        try {
          if ((r.data!.user?.name?.replaceAll(' ', '') ?? '') != '') {
            await _prefsRepository.setMyMarketName(r.data!.user!.name!);
          }

          await _prefsRepository.setMyMarketId(r.data!.user!.id.toString());
          await _prefsRepository.setMarketToken(r.data?.token.toString());
          await _prefsRepository.setMarketRefreshToken(r.data?.refreshToken);
          add(GetCustomerInfoEvent());
          GetIt.I<HomeBloc>().add(
            SaveUserInfoFromAuthEvent(userInfo: r.data!.user!),
          );
          _prefsRepository.setVerifiedPhone(r.data?.user?.isPhoneVerified == 1);
          _prefsRepository.setPhoneNumber((r.data?.user?.phone).toString());
          _prefsRepository.setMyProfilePhoto(
            (r.data?.user?.image ?? "").toString(),
          );
          GetIt.I<HomeBloc>().add(GetCurrencyForCountryEvent());
          GetIt.I<HomeBloc>().add(const GetCartItemEvent());
          GetIt.I<HomeBloc>().add(const GetOldCartItemEvent());
          //GetIt.I<HomeBloc>().add(GetProductsListInCartEvent());

          add(
            LoginToStoriesEvent(
              name: r.data!.user?.name,
              originalUserId: r.data!.user?.id.toString(),
              otpIdToken: r.data?.idToken,
              phone: r.data?.user?.phone,
            ),
          );
          /* add(
            LoginToWalletEvent(
              otpIdToken: r.data?.idToken,
              name: r.data?.user?.name,
              phone: r.data?.user?.phone,
            ),
          );*/
          add(
            GenerateTokenForCommentEvent(
              mobilePhone: r.data?.user?.phone,
              otpIdToken: r.data?.idToken,
              userId: r.data!.user?.id.toString(),
            ),
          );
        } catch (error) {
          showMessage(error.toString(), hasError: true);
        }
        debugPrint(
          'login _prefsRepository.chatToken${_prefsRepository.chatToken}',
        );
        debugPrint(
          'login _prefsRepository.marketToken${_prefsRepository.marketToken}',
        );
        debugPrint(
          'login _prefsRepository.storiesToken${_prefsRepository.storiesToken}',
        );

        emit(
          state.copyWith(
            verifyOtpFromGuestStatus: VerifyOtpFromGuestStatus.success,
          ),
        );
        await NotificationProcess().fcmToken(
          r.data?.user?.phone,
          r.data!.user?.name,
          r.data!.user?.id.toString(),
          r.data!.user?.lastOtpIdToken,
        );
      },
    );
  }

  //todo _onLoginToStoriesEvent
  FutureOr<void> _onLoginToStoriesEvent(
    LoginToStoriesEvent event,
    Emitter<AuthState> emit,
  ) async {
    GetIt.I<DashboardBloc>().add(GetUserPermissionEvent());
    emit(state.copyWith(loginToStoriesStatus: LoginToStoriesStatus.loading));

    final response = await loginToStoriesUseCase(
      LoginToStoriesParams(
        phone: event.phone!.replaceFirst("+", ""),
        name: event.name,
        otpIdToken: event.otpIdToken,
        originalUserId: event.originalUserId,
      ),
    );
    await response.fold(
      (l) {
        if (ErrorManager.shouldRetry('LoginToStoriesEvent', l.statusCode)) {
          add(
            LoginToStoriesEvent(
              phone: event.phone,
              name: event.name,
              otpIdToken: event.otpIdToken,
              originalUserId: event.originalUserId,
            ),
          );
          ErrorManager.incrementRetry('LoginToStoriesEvent');
        }
        emit(
          state.copyWith(loginToStoriesStatus: LoginToStoriesStatus.failure),
        );
      },
      (r) async {
        // The stories server answers 200 with `hasContent: false, data: null`
        // when it accepts the request but resolves no user (e.g. a stale or
        // missing `otp_id_token`). That is a failed login, not a successful
        // one: reporting success here and then reading `r.data!` throws, and
        // the throw happens after the success state was already emitted.
        if (r.data == null) {
          if (kDebugMode) {
            devLog("Stories login returned no data — treating it as a failure");
          }
          emit(
            state.copyWith(loginToStoriesStatus: LoginToStoriesStatus.failure),
          );
          return;
        }
        emit(
          state.copyWith(loginToStoriesStatus: LoginToStoriesStatus.success),
        );
        ErrorManager.resetRetry('LoginToStoriesEvent');

        final id = r.data!.id;
        final token = r.data!.accessToken;
        final checkToken = token?.isNotEmpty ?? false;
        final name = r.data!.name;
        if (checkToken) {
          await _prefsRepository.setStoriesToken(token!);
          // Keep the refresh token this response carries, so a later 401 can be
          // answered with a refresh instead of a new guest session.
          await _prefsRepository.setStoriesRefreshToken(r.data?.refreshToken);
          await _prefsRepository.setMyStoriesId(id!);
          await _prefsRepository.setMyStoriesName(name ?? 'No Name');
        }
        NotificationProcess().fcmToken(null, null, null, null);
        apisMustNotToRequest.remove('GetStoryEvent');
        GetIt.I<StoryBloc>().add(const GetStoryEvent(withPaginition: false));
      },
    );
  }

  // تسجيل الدخول إلى المحفظة ثم إنشاؤها وجلب عملاتها. كل ذلك على سيرفر
  // المحفظة (RDB) وقد ألغيت طلباته، فالمعالجان معطّلان.
  /*
  FutureOr<void> _onLoginToWalletEvent(
    LoginToWalletEvent event,
    Emitter<AuthState> emit,
  ) async {
    final response = await loginToWalletUseCase(
      LoginToWalletParams(
        otpIdToken: event.otpIdToken,
        phone: event.phone,
        name: event.name,
      ),
    );
    await response.fold(
      (l) {
        if (ErrorManager.shouldRetry('LoginToWalletEvent', l.statusCode)) {
          add(
            LoginToWalletEvent(
              otpIdToken: event.otpIdToken,
              phone: event.phone,
              name: event.name,
            ),
          );
          ErrorManager.incrementRetry('LoginToWalletEvent');
        }
      },
      (r) async {
        await _prefsRepository.setWalletToken(r.accessToken?.token ?? "");
        add(CreateWalletEvent());

        ErrorManager.resetRetry('LoginToWalletEvent');
      },
    );
  }

  FutureOr<void> _onCreateWalletEvent(
    CreateWalletEvent event,
    Emitter<AuthState> emit,
  ) async {
    if (_prefsRepository.isCreateWallet ?? false) {
      GetIt.I<HomeBloc>().add(GetCurrenciesForWalletEvent());
      return;
    }
    final response = await createWalletUseCase(NoParams());
    await response.fold(
      (l) {
        if (l.statusCode == 409) {
          _prefsRepository.setIsCearteWallet(true);
          GetIt.I<HomeBloc>().add(GetCurrenciesForWalletEvent());
          return;
        }
        if (ErrorManager.shouldRetry('CreateWalletEvent', l.statusCode)) {
          add(CreateWalletEvent());
          ErrorManager.incrementRetry('CreateWalletEvent');
          return;
        }
        GetIt.I<HomeBloc>().add(GetCurrenciesForWalletEvent());
      },
      (r) {
        _prefsRepository.setIsCearteWallet(true);
        ErrorManager.resetRetry('CreateWalletEvent');
        GetIt.I<HomeBloc>().add(GetCurrenciesForWalletEvent());
      },
    );
  }
  */

  FutureOr<void> _onVerifyOtpInProfileEvent(
    VerifyOtpInProfileEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state.copyWith(
        verifyOtpInProfileStatus: VerifyOtpInProfileStatus.loading,
      ),
    );

    final response = await verifyOtpInProfileUseCase(
      VerifyOtpInProfileParams(
        verificationId: event.verificationId,
        otp: event.otp,
      ),
    );
    await response.fold(
      (l) {
        if (ErrorManager.shouldRetry('VerifyOtpInProfileEvent', l.statusCode)) {
          add(
            VerifyOtpInProfileEvent(
              verificationId: event.verificationId,
              otp: event.otp,
            ),
          );
          ErrorManager.incrementRetry('VerifyOtpInProfileEvent');
        }
        emit(
          state.copyWith(
            verifyOtpInProfileStatus: VerifyOtpInProfileStatus.failure,
            signInErrorMessage: l.message,
          ),
        );
      },
      (r) async {
        ErrorManager.resetRetry('VerifyOtpInProfileEvent');
        _prefsRepository.setIdToken((r.data!.idToken).toString());
        emit(
          state.copyWith(
            verifyOtpInProfileStatus: VerifyOtpInProfileStatus.success,
          ),
        );
      },
    );
  }

  FutureOr<void> _onVerifyOtpSignInEvent(
    VerifyOtpSignInEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(verifyOtpSignInStatus: VerifyOtpSignInStatus.loading));

    final response = await verifyOtpSignInUseCase(
      VerifyOtpSignInParams(
        verificationId: event.verificationId,
        otp: event.otp,
      ),
    );
    await response.fold(
      (l) {
        if (ErrorManager.shouldRetry('VerifyOtpSignInEvent', l.statusCode)) {
          add(
            VerifyOtpSignInEvent(
              verificationId: event.verificationId,
              otp: event.otp,
              phone: event.phone,
            ),
          );
          ErrorManager.incrementRetry('VerifyOtpSignInEvent');
        }
        emit(
          state.copyWith(
            verifyOtpSignInStatus: VerifyOtpSignInStatus.failure,
            signInErrorMessage: l.message,
          ),
        );
      },
      (r) async {
        ErrorManager.resetRetry('VerifyOtpSignInEvent');
        try {
          await _prefsRepository.setMyMarketId(r.data!.user!.id.toString());
          if ((r.data!.user!.name?.replaceAll(' ', '') ?? '') != '') {
            await _prefsRepository.setMyMarketName(r.data!.user!.name!);
          }

          await _prefsRepository.setMarketToken(r.data!.token!);
          await _prefsRepository.setMarketRefreshToken(r.data?.refreshToken);
          await _prefsRepository.setIdToken((r.data!.idToken).toString());
          GetIt.I<HomeBloc>().add(
            SaveUserInfoFromAuthEvent(userInfo: r.data!.user!),
          );
          add(GetCustomerInfoEvent());
          GetIt.I<HomeBloc>().add(GetCurrencyForCountryEvent());
          GetIt.I<HomeBloc>().add(const GetCartItemEvent());
          GetIt.I<HomeBloc>().add(const GetOldCartItemEvent());
          // GetIt.I<HomeBloc>().add(GetProductsListInCartEvent());
          _prefsRepository.setMyMarketId(r.data!.user!.id.toString());

          await _prefsRepository.setVerifiedPhone(
            r.data!.user?.isPhoneVerified == 1,
          );
          await _prefsRepository.setPhoneNumber(
            (r.data!.user?.phone).toString(),
          );
          await _prefsRepository.setMyProfilePhoto(
            (r.data?.user?.image ?? "").toString(),
          );
          NotificationProcess().fcmToken(
            r.data!.user!.phone,
            r.data!.user!.name,
            r.data!.user!.id!.toString(),
            r.data!.idToken,
          );
          ////////////////////////
          FirebaseAnalytics.instance.setUserId(id: r.data!.user!.id.toString());

          FirebaseAnalytics.instance.setUserId(id: "12345");

          FirebaseAnalytics.instance.setUserProperty(
            name: 'gender',
            value: r.data!.user!.gender.toString(),
          );

          FirebaseAnalytics.instance.setUserProperty(
            name: 'user_type',
            value: 'registered',
          );
          ///////////////////////
          add(
            LoginToStoriesEvent(
              originalUserId: r.data!.user!.id!.toString(),
              otpIdToken: r.data!.idToken!,
              name: r.data!.user!.name,
              phone: r.data!.user!.phone,
            ),
          );
          /*add(
            LoginToWalletEvent(
              otpIdToken: r.data?.idToken,
              name: r.data?.user?.name,
              phone: r.data?.user?.phone,
            ),
          );*/
          add(
            GenerateTokenForCommentEvent(
              mobilePhone: r.data?.user?.phone,
              otpIdToken: r.data?.idToken,
              userId: r.data!.user?.id.toString(),
            ),
          );
        } catch (error) {
          showMessage(error.toString(), hasError: true);
        }
        debugPrint(
          'login _prefsRepository.chatToken${_prefsRepository.chatToken}',
        );
        debugPrint(
          'login _prefsRepository.marketToken${_prefsRepository.marketToken}',
        );
        debugPrint(
          'login _prefsRepository.storiesToken${_prefsRepository.storiesToken}',
        );
        if (!r.data!.alreadyExist!) {
          emit(
            state.copyWith(
              verifyOtpSignInStatus: VerifyOtpSignInStatus.failure,
              marketUser: User(
                alternativePhone: r.data!.user!.alternativePhone,
                email: r.data!.user!.email,
                gender: r.data!.user!.gender,
                id: r.data!.user!.id,
                image: r.data!.user!.image,
                isPhoneVerified: r.data!.user!.isPhoneVerified,
                name: r.data!.user!.name,
                phone: r.data!.user!.phone,
                lastOtpIdToken: r.data!.user!.lastOtpIdToken,
                tall: r.data!.user!.tall,
                weight: r.data!.user!.weight,

                isAllowedToUploadStories:
                    r.data!.user!.isAllowedToUploadStories,
              ),
              signInErrorMessage: 'auth-001',
            ),
          );

          return;
        }

        emit(
          state.copyWith(
            verifyOtpSignInStatus: VerifyOtpSignInStatus.success,
            marketUser: User(
              alternativePhone: r.data!.user!.alternativePhone,
              email: r.data!.user!.email,
              gender: r.data!.user!.gender,
              id: r.data!.user!.id,
              image: r.data!.user!.image,
              isPhoneVerified: r.data!.user!.isPhoneVerified,
              name: r.data!.user!.name,
              phone: r.data!.user!.phone,
              lastOtpIdToken: r.data!.user!.lastOtpIdToken,
              tall: r.data!.user!.tall,
              weight: r.data!.user!.weight,

              isAllowedToUploadStories: r.data!.user!.isAllowedToUploadStories,
            ),
          ),
        );
      },
    );
  }

  FutureOr<void> _onVerifyOtpSignUpEvent(
    VerifyOtpSignUpEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(verifyOtpSignUpStatus: VerifyOtpSignUpStatus.loading));
    final response = await verifyOtpSignUpUseCase(
      VerifyOtpSignUpParams(
        verificationId: event.verificationId,
        otp: event.otp,
        name: event.name,
      ),
    );
    await response.fold(
      (l) {
        if (ErrorManager.shouldRetry('VerifyOtpSignUpEvent', l.statusCode)) {
          add(
            VerifyOtpSignUpEvent(
              verificationId: event.verificationId,
              otp: event.otp,
              name: event.name,
            ),
          );
          ErrorManager.incrementRetry('VerifyOtpSignUpEvent');
        }
        emit(
          state.copyWith(
            signUpErrorMessage: 'faild',
            verifyOtpSignUpStatus: VerifyOtpSignUpStatus.failure,
          ),
        );
      },
      (r) async {
        ErrorManager.resetRetry('VerifyOtpSignUpEvent');
        if ((r.data!.user!.name?.replaceAll(' ', '') ?? '') != '') {
          await _prefsRepository.setMyMarketName(r.data!.user!.name!);
        }
        GetIt.I<HomeBloc>().add(
          SaveUserInfoFromAuthEvent(userInfo: r.data!.user!),
        );
        add(GetCustomerInfoEvent());
        await _prefsRepository.setOtpCode(event.otp);
        await _prefsRepository.setMarketToken(r.data!.token!);
        await _prefsRepository.setMarketRefreshToken(r.data?.refreshToken);

        //////////////////////////////////////
        FirebaseAnalytics.instance.setUserId(id: r.data!.user!.id.toString());
        FirebaseAnalytics.instance.setUserId(id: "12345");

        FirebaseAnalytics.instance.setUserProperty(
          name: 'gender',
          value: r.data!.user!.gender.toString(),
        );

        FirebaseAnalytics.instance.setUserProperty(
          name: 'user_type',
          value: 'new',
        );
        /////////////////////////////////////
        GetIt.I<HomeBloc>().add(GetCurrencyForCountryEvent());
        GetIt.I<HomeBloc>().add(const GetCartItemEvent());
        GetIt.I<HomeBloc>().add(const GetOldCartItemEvent());
        //  GetIt.I<HomeBloc>().add(GetProductsListInCartEvent());
        ;
        await _prefsRepository.setIdToken((r.data!.idToken).toString());
        await _prefsRepository.setMyMarketId(r.data!.user!.id.toString());
        //    print(
        //    "dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd${r.data!.user?.isPhoneVerified}");

        await _prefsRepository.setVerifiedPhone(
          r.data!.user?.isPhoneVerified == 1,
        );
        await _prefsRepository.setPhoneNumber((r.data!.user?.phone).toString());
        await _prefsRepository.setMyProfilePhoto(
          (r.data?.user?.image ?? "").toString(),
        );
        NotificationProcess().fcmToken(
          r.data!.user!.phone,
          r.data!.user!.name,
          r.data!.user!.id!.toString(),
          r.data!.idToken,
        );
        add(
          LoginToStoriesEvent(
            originalUserId: r.data!.user!.id!.toString(),
            otpIdToken: r.data!.idToken!,
            name: r.data!.user!.name,
            phone: r.data!.user!.phone,
          ),
        );
        /* add(
          LoginToWalletEvent(
            otpIdToken: r.data?.idToken,
            name: r.data?.user?.name,
            phone: r.data?.user?.phone,
          ),
        );*/
        add(
          GenerateTokenForCommentEvent(
            mobilePhone: r.data?.user?.phone,
            otpIdToken: r.data?.idToken,
            userId: r.data!.user?.id.toString(),
          ),
        );

        if (r.data!.alreadyExist!) {
          emit(
            state.copyWith(
              verifyOtpSignUpStatus: VerifyOtpSignUpStatus.failure,
              marketUser: User(
                alternativePhone: r.data!.user!.alternativePhone,
                email: r.data!.user!.email,
                gender: r.data!.user!.gender,
                id: r.data!.user!.id,
                image: r.data!.user!.image,
                isPhoneVerified: r.data!.user!.isPhoneVerified,
                name: r.data!.user!.name,
                phone: r.data!.user!.phone,
                lastOtpIdToken: r.data!.user!.lastOtpIdToken,
                tall: r.data!.user!.tall,
                weight: r.data!.user!.weight,

                isAllowedToUploadStories:
                    r.data!.user!.isAllowedToUploadStories,
              ),
              signUpErrorMessage: 'auth-001',
            ),
          );

          return;
        }

        emit(
          state.copyWith(
            verifyOtpSignUpStatus: VerifyOtpSignUpStatus.success,
            marketUser: User(
              alternativePhone: r.data!.user!.alternativePhone,
              email: r.data!.user!.email,
              gender: r.data!.user!.gender,
              id: r.data!.user!.id,
              image: r.data!.user!.image,
              isPhoneVerified: r.data!.user!.isPhoneVerified,
              name: r.data!.user!.name,
              phone: r.data!.user!.phone,
              lastOtpIdToken: r.data!.user!.lastOtpIdToken,
              tall: r.data!.user!.tall,
              weight: r.data!.user!.weight,

              isAllowedToUploadStories: r.data!.user!.isAllowedToUploadStories,
            ),
          ),
        );
      },
    );
  }

  FutureOr<void> _onRegisterGuestEvent(
    RegisterGuestEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(registerGuestStatus: RegisterGuestStatus.loading));
    final response = await registerGuestUseCase(
      RegisterGuestParams(
        deviceId: event.deviceId,
        oldGuestUserId: event.oldGuestUserId,
      ),
    );
    bool? previousStatusOfIsVerifiedPhone =
        _prefsRepository.isVerifiedPhone ?? false;
    if ((event.oldGuestUserId?.length ?? 0) == 0) {
      _prefsRepository.setIsCearteWallet(false);
    }

    _prefsRepository.setVerifiedPhone(false);
    await response.fold(
      (l) {
        _prefsRepository.setVerifiedPhone(previousStatusOfIsVerifiedPhone);
        if (ErrorManager.shouldRetry('RegisterGuestEvent', l.statusCode)) {
          add(
            RegisterGuestEvent(
              deviceId: event.deviceId,
              oldGuestUserId: event.oldGuestUserId,
            ),
          );
          ErrorManager.incrementRetry('RegisterGuestEvent');
        }
        emit(state.copyWith(registerGuestStatus: RegisterGuestStatus.failure));
      },
      (r) async {
        emit(
          state.copyWith(
            registerGuestStatus: RegisterGuestStatus.success,
            marketUser: r.data!.user,
          ),
        );

        ErrorManager.resetRetry('RegisterGuestEvent');
        add(GetCustomerInfoEvent());
        await _prefsRepository.setMarketToken(r.data!.token!);
        await _prefsRepository.setMarketRefreshToken(r.data?.refreshToken);
        await _prefsRepository.setMyProfilePhoto(
          (r.data?.user?.image ?? "").toString(),
        );
        await _prefsRepository.setMyMarketName(r.data!.user!.name ?? "guest");
        // A brand-new guest has phone "0" — reset the stored number so
        // phone-based routing (market vs marketGO) switches back correctly.
        await _prefsRepository.setPhoneNumber(
          (r.data?.user?.phone ?? "0").toString(),
        );

        //////////////////////////////////////
        FirebaseAnalytics.instance.setUserId(id: r.data!.user!.id.toString());

        FirebaseAnalytics.instance.setUserId(id: "12345");

        FirebaseAnalytics.instance.setUserProperty(
          name: 'gender',
          value: r.data!.user!.gender.toString(),
        );

        FirebaseAnalytics.instance.setUserProperty(
          name: 'user_type',
          value: 'guest',
        );
        /////////////////////////////////////

        GetIt.I<HomeBloc>().add(
          SaveUserInfoFromAuthEvent(userInfo: r.data!.user!),
        );
        await _prefsRepository.setMyMarketId(r.data!.user!.id.toString());
        GetIt.I<HomeBloc>().add(GetCurrencyForCountryEvent());
        GetIt.I<HomeBloc>().add(const GetCartItemEvent());

        GetIt.I<HomeBloc>().add(const GetOldCartItemEvent());
        //  GetIt.I<HomeBloc>().add(GetProductsListInCartEvent());
        NotificationProcess().fcmToken(null, null, null, null);
      },
    );
  }

  /// Exchanges the stored (single-use) refresh token for a new token pair.
  /// On success both stored tokens are replaced (rotation). On any failure —
  /// no stored refresh token, 401 (invalid/expired/rotated), or server error —
  /// it falls back to a brand-new guest session via [RegisterGuestEvent]
  /// (without `old_guest_user_id`, per the new auth contract).
  FutureOr<void> _onRefreshTokenEvent(
    RefreshTokenEvent event,
    Emitter<AuthState> emit,
  ) async {
    final String? storedRefreshToken = await _prefsRepository
        .getMarketRefreshToken();

    if (storedRefreshToken == null || storedRefreshToken.isEmpty) {
      // Nothing to exchange (e.g. first run after the app update) -> new guest.
      await _fallBackToNewGuestSession();
      // Tell the network layer there is no new token, so the request that
      // triggered this refresh fails instead of waiting for the timeout.
      TokenRefreshCoordinator.instance.complete(RefreshScope.market, false);
      return;
    }

    final response = await refreshTokenUseCase(
      RefreshTokenParams(refreshToken: storedRefreshToken),
    );
    bool refreshed = false;
    await response.fold(
      (l) async {
        if (kDebugMode) {
          // nosemgrep: trydos-sec-logs-sensitive-value -- the message names a token but never prints its value
          devLog(
            "Refresh token rejected (${l.statusCode}) -> new guest session",
          );
        }
        // The presented refresh token is invalid/expired/rotated -> the only
        // recovery path is a brand-new guest session.
        if (l.statusCode == 401) {
          await _fallBackToNewGuestSession();
        }
      },
      (r) async {
        // Replace BOTH stored tokens with the returned pair (single-use
        // rotation: the presented refresh token is now revoked).
        await _prefsRepository.setMarketToken(r.data!.token!);
        await _prefsRepository.setMarketRefreshToken(r.data?.refreshToken);
        refreshed = true;
        // nosemgrep: trydos-sec-logs-sensitive-value -- the message names a token but never prints its value
        devLog("Token refreshed successfully");
      },
    );
    // Release every request waiting on this refresh (LoggerInterceptor retries
    // them when it succeeded).
    TokenRefreshCoordinator.instance.complete(RefreshScope.market, refreshed);
  }

  FutureOr<void> _onRefreshChatTokenEvent(
    RefreshChatTokenEvent event,
    Emitter<AuthState> emit,
  ) async {
    final String? storedRefreshToken = await _prefsRepository
        .getChatRefreshToken();

    if (storedRefreshToken == null || storedRefreshToken.isEmpty) {
      // Nothing to exchange (e.g. first run after the app update) -> new guest.
      await _fallBackToNewGuestSession();
      // Tell the network layer there is no new token, so the request that
      // triggered this refresh fails instead of waiting for the timeout.
      TokenRefreshCoordinator.instance.complete(RefreshScope.chat, false);
      return;
    }

    final response = await refreshChatTokenUseCase(
      RefreshChatTokenParams(refreshToken: storedRefreshToken),
    );
    bool refreshed = false;
    await response.fold(
      (l) async {
        if (kDebugMode) {
          // nosemgrep: trydos-sec-logs-sensitive-value -- the message names a token but never prints its value
          devLog(
            "Refresh token rejected (${l.statusCode}) -> new guest session",
          );
        }
        // The presented refresh token is invalid/expired/rotated -> the only
        // recovery path is a brand-new guest session.
        if (l.statusCode == 401) {
          await _fallBackToNewGuestSession();
        }
      },
      (r) async {
        // Replace BOTH stored tokens with the returned pair (single-use
        // rotation: the presented refresh token is now revoked).
        await _prefsRepository.setChatToken(r.data!.accessToken!);
        await _prefsRepository.setChatRefreshToken(r.data?.refreshToken);
        refreshed = true;
        // nosemgrep: trydos-sec-logs-sensitive-value -- the message names a token but never prints its value
        devLog("Token refreshed successfully");
      },
    );
    // Release every request waiting on this refresh (LoggerInterceptor retries
    // them when it succeeded).
    TokenRefreshCoordinator.instance.complete(RefreshScope.chat, refreshed);
  }

  FutureOr<void> _onRefreshStoriesTokenEvent(
    RefreshStoriesTokenEvent event,
    Emitter<AuthState> emit,
  ) async {
    final String? storedRefreshToken = await _prefsRepository
        .getStoriesRefreshToken();

    if (storedRefreshToken == null || storedRefreshToken.isEmpty) {
      // Nothing to exchange (e.g. first run after the app update) -> new guest.
      await _fallBackToNewGuestSession();
      // Tell the network layer there is no new token, so the request that
      // triggered this refresh fails instead of waiting for the timeout.
      TokenRefreshCoordinator.instance.complete(RefreshScope.stories, false);
      return;
    }

    final response = await refreshStoriesTokenUseCase(
      RefreshStoriesTokenParams(refreshToken: storedRefreshToken),
    );
    bool refreshed = false;
    await response.fold(
      (l) async {
        if (kDebugMode) {
          // nosemgrep: trydos-sec-logs-sensitive-value -- the message names a token but never prints its value
          devLog(
            "Refresh token rejected (${l.statusCode}) -> new guest session",
          );
        }
        // The presented refresh token is invalid/expired/rotated -> the only
        // recovery path is a brand-new guest session.
        if (l.statusCode == 401) {
          await _fallBackToNewGuestSession();
        }
      },
      (r) async {
        // The tokens sit at the root of this response — it carries no
        // `data` envelope (see RefreshStoriesTokenResponseModel).
        //
        // 200 with no usable access token: treat it as a failed refresh rather
        // than storing an empty token. Force-unwrapping here would throw inside
        // this callback, and the coordinator below would never be told — every
        // waiting stories request would then hang until its 20s timeout.
        final String? newAccessToken = r.accessToken;
        if (newAccessToken == null || newAccessToken.isEmpty) {
          if (kDebugMode) {
            // nosemgrep: trydos-sec-logs-sensitive-value -- the message names a token but never prints its value
            devLog("Stories refresh returned no access token — keeping tokens");
          }
          return;
        }
        // Replace BOTH stored tokens with the returned pair (single-use
        // rotation: the presented refresh token is now revoked).
        await _prefsRepository.setStoriesToken(newAccessToken);
        await _prefsRepository.setStoriesRefreshToken(r.refreshToken);
        refreshed = true;
        // nosemgrep: trydos-sec-logs-sensitive-value -- the message names a token but never prints its value
        devLog("Token refreshed successfully");
      },
    );
    // Release every request waiting on this refresh (LoggerInterceptor retries
    // them when it succeeded).
    TokenRefreshCoordinator.instance.complete(RefreshScope.stories, refreshed);
  }

  FutureOr<void> _onRefreshCommentTokenEvent(
    RefreshCommentTokenEvent event,
    Emitter<AuthState> emit,
  ) async {
    final String? storedRefreshToken = await _prefsRepository
        .getCommentRefreshToken();

    if (storedRefreshToken == null || storedRefreshToken.isEmpty) {
      // Nothing to exchange (e.g. first run after the app update) -> new guest.
      await _fallBackToNewGuestSession();
      // Tell the network layer there is no new token, so the request that
      // triggered this refresh fails instead of waiting for the timeout.
      TokenRefreshCoordinator.instance.complete(RefreshScope.comment, false);
      return;
    }

    final response = await refreshCommentTokenUseCase(
      RefreshCommentTokenParams(refreshToken: storedRefreshToken),
    );
    bool refreshed = false;
    await response.fold(
      (l) async {
        if (kDebugMode) {
          // nosemgrep: trydos-sec-logs-sensitive-value -- the message names a token but never prints its value
          devLog(
            "Refresh token rejected (${l.statusCode}) -> new guest session",
          );
        }
        // The presented refresh token is invalid/expired/rotated -> the only
        // recovery path is a brand-new guest session.
        if (l.statusCode == 401) {
          await _fallBackToNewGuestSession();
        }
      },
      (r) async {
        // 200 with no usable access token: treat it as a failed refresh rather
        // than storing an empty token. Force-unwrapping here would throw inside
        // this callback, and the coordinator below would never be told — every
        // waiting comments request would then hang until its 20s timeout.
        final String? newAccessToken = r.data?.token;
        if (newAccessToken == null || newAccessToken.isEmpty) {
          if (kDebugMode) {
            // nosemgrep: trydos-sec-logs-sensitive-value -- the message names a token but never prints its value
            devLog(
              "Comments refresh returned no access token — keeping tokens",
            );
          }
          return;
        }
        // Replace BOTH stored tokens with the returned pair (single-use
        // rotation: the presented refresh token is now revoked).
        await _prefsRepository.setTokenForComment(newAccessToken);
        await _prefsRepository.setCommentRefreshToken(r.data?.refreshToken);
        refreshed = true;
        // nosemgrep: trydos-sec-logs-sensitive-value -- the message names a token but never prints its value
        devLog("Token refreshed successfully");
      },
    );
    // Release every request waiting on this refresh (LoggerInterceptor retries
    // them when it succeeded).
    TokenRefreshCoordinator.instance.complete(RefreshScope.comment, refreshed);
  }

  void _onShowSessionExpiredEvent(
    ShowSessionExpiredEvent event,
    Emitter<AuthState> emit,
  ) {
    emit(
      state.copyWith(
        sessionExpiredTick: state.sessionExpiredTick + 1,
        sessionExpiredPhone: event.phone,
      ),
    );
  }

  /// Starts a fresh guest session (the refresh-token recovery fallback).
  ///
  /// A guest simply gets a new guest session. A **verified** user (has a phone)
  /// is NOT logged out — a fresh guest session is started so browsing keeps
  /// working, and the "session expired" dialog is surfaced so they can log back
  /// into their own account (prefilled with their phone).
  Future<void> _fallBackToNewGuestSession() async {
    // Capture the phone BEFORE register-guest resets it to the guest's "0".
    final String? expiredPhone = _prefsRepository.myPhoneNumber;
    final bool wasVerified = (expiredPhone?.length ?? 0) > 7;

    // لا محو لرمز التحديث هنا. المحو كان **مؤكّداً وفورياً** بينما التعافي
    // (RegisterGuestEvent) **قابل للإسقاط** — فهو مسجَّل بـ throttleDroppable(5s).
    // فإن سبقه تسجيل ضيف خلال خمس ثوانٍ (وهو ما يحدث عند الإقلاع) يُسقَط الحدث
    // بصمت، فيبقى المستخدم بلا رمز تحديث ولا جلسة حتى إعادة تشغيل التطبيق.
    // ومعالج RegisterGuestEvent يستبدل الرمزين بنفسه عند النجاح، فالمحو المسبق
    // لا يضيف شيئاً أصلاً.
    final String? deviceId = await HelperFunctions.getDeviceId();
    add(RegisterGuestEvent(deviceId: deviceId ?? ""));

    if (wasVerified) {
      add(ShowSessionExpiredEvent(phone: expiredPhone));
    }
  }

  /*Future<void> logOutUser() async {
    _prefsRepository.getFcmTokens.length > 0
        ? add(
            DeleteFcmTokenFromChatEvent(
              fcmToken: _prefsRepository.getFcmTokens[0],
            ),
          )
        : null;
    await _prefsRepository.setMarketRefreshToken("");
    _prefsRepository.addFcmToken("");
    await Future.delayed(const Duration(milliseconds: 300));
    GetIt.I<HomeBloc>().add(const ClearAllAppCashEvent());
    clearCustomCashe();
    _prefsRepository.setIsFoundDataCashed(false);
    GetIt.I<AppBloc>().add(ChangeBasePage(0));
    GetIt.I<HomeBloc>().add(
      SaveUserInfoFromAuthEvent(
        userInfo: User(
          alternativePhone: "",
          email: "",
          image: "",
          isPhoneVerified: 0,
          lastOtpIdToken: "",
          name: "",
          phone: "",
        ),
      ),
    );

    _prefsRepository.setVerifiedPhone(false);
    _prefsRepository.setPhoneNumber("");
    _prefsRepository.setChatToken("");
    _prefsRepository.setMarketToken("");
    _prefsRepository.setMyMarketName("");
    _prefsRepository.setWalletToken("");
    _prefsRepository.setStoriesToken("");
    _prefsRepository.setMyChatName("");
    _prefsRepository.setMyStoriesName("");
    _prefsRepository.setVerifiedPhonePeforeExpiredToken(false);

    _prefsRepository.setMyProfilePhoto("");
    HydratedBloc.storage.clear();
    GetIt.I<ChatBloc>().add(const ClearChatEvent());

    Future.delayed(const Duration(microseconds: 500), () {
      // Navigate via the app-wide router — a bloc has no BuildContext, and the
      // global GRouter.router works from anywhere (same pattern used for
      // notification-driven navigation).
      GRouter.router.go("/");
    });
  }*/

  FutureOr<void> _onUpdateNameEvent(
    UpdateNameEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(updateNameStatus: UpdateNameStatus.loading));
    final response = await updateNameUseCase(
      UpdateNameParams(name: event.name),
    );
    await response.fold(
      (l) {
        if (ErrorManager.shouldRetry('UpdateNameEvent', l.statusCode)) {
          add(UpdateNameEvent(name: event.name));
          ErrorManager.incrementRetry('UpdateNameEvent');
        }
        emit(state.copyWith(updateNameStatus: UpdateNameStatus.failure));
      },
      (r) {
        //  GetIt.I<HomeBloc>().add(UpdateProfileEvent(name: event.name));
        // add(UpdateChatUserNameEvent(name: event.name ?? ""));
        //  add(UpdateStoriesUserEvent(name: event.name ?? ""));
        ErrorManager.resetRetry('UpdateNameEvent');
        emit(state.copyWith(updateNameStatus: UpdateNameStatus.success));
      },
    );
  }

  FutureOr<void> _onGetCustomerInfoEvent(
    GetCustomerInfoEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(getCustomerInfoStatus: GetCustomerInfoStatus.loading));

    final response = await getCustomerInfoUseCase(NoParams());
    await response.fold(
      (l) {
        if (ErrorManager.shouldRetry('GetCustomerInfoEvent', l.statusCode)) {
          add(GetCustomerInfoEvent());
          ErrorManager.incrementRetry('GetCustomerInfoEvent');
        }
        emit(
          state.copyWith(getCustomerInfoStatus: GetCustomerInfoStatus.failure),
        );
      },
      (userInfo) async {
        ErrorManager.resetRetry('GetCustomerInfoEvent');
        if (kDebugMode)
          devLog(
            "userInfo.user?.isPhoneVerified ${userInfo.toJson()}------------------",
          );
        await _prefsRepository.setVerifiedPhone(userInfo.isPhoneVerified == 1);
        if ((userInfo.name?.replaceAll(' ', '') ?? '') != '') {
          await _prefsRepository.setMyMarketName(userInfo.name!);
          await _prefsRepository.setMyChatName(userInfo.name!);

          await _prefsRepository.setMyStoriesName(userInfo.name!);
        }
        if (userInfo.image != null && userInfo.image != "") {
          // تُحفظ **كما أرسلها الخادم**، ويُبنى الرابطُ عند القراءة
          // (`myProfilePhoto` و`myChatPhoto`) — كما تفعل مواضعُ الحفظ الأربعةُ
          // الأخرى في هذا الملفّ.
          //
          // وكان هنا يُبنى الرابطُ قبل الحفظ، فيبنيه القارئُ مرّةً ثانيةً فوقه
          // (`…/image/upload` + `https://…/image/upload/abc.jpg`) لأنّ فحصَه
          // باسم مضيفٍ متروك. والسطران لم يكونا متّفقَين أصلاً: أحدُهما يصل
          // بشرطةٍ والآخرُ بلا شرطة.
          await _prefsRepository.setMyProfilePhoto(userInfo.image);
          await _prefsRepository.setMyChatPhoto(userInfo.image);
        }

        await _prefsRepository.setMyMarketId(userInfo.id.toString());
        await _prefsRepository.setPhoneNumber((userInfo.phone).toString());
        GetIt.I<HomeBloc>().add(SaveUserInfoFromAuthEvent(userInfo: userInfo));
        emit(
          state.copyWith(
            getCustomerInfoStatus: GetCustomerInfoStatus.success,
            marketUser: User(
              alternativePhone: userInfo.alternativePhone,
              email: userInfo.email,
              gender: userInfo.gender,
              id: userInfo.id,
              image: userInfo.image,
              isPhoneVerified: userInfo.isPhoneVerified,
              name: userInfo.name,
              phone: userInfo.phone,
              lastOtpIdToken: userInfo.lastOtpIdToken,
              tall: userInfo.tall,
              weight: userInfo.weight,

              isAllowedToUploadStories: userInfo.isAllowedToUploadStories,
            ),
          ),
        );
      },
    );
  }

  FutureOr<void> _onGetUserCountryEvent(
    GetUserCountryEvent event,
    Emitter<AuthState> emit,
  ) async {
    final response = await getUserCountryUseCase(NoParams());
    await response.fold(
      (l) {
        emit(
          state.copyWith(
            getCustomerCountryStatus: GetCustomerCountryStatus.failure,
          ),
        );
        if (ErrorManager.shouldRetry('GetUserCountryEvent', l.statusCode)) {
          add(GetUserCountryEvent());
          ErrorManager.incrementRetry('GetUserCountryEvent');
        }
      },
      (r) async {
        ErrorManager.resetRetry('GetUserCountryEvent');
        await _prefsRepository.setCountryIso(r.countryCode);

        emit(
          state.copyWith(
            getUserCountryResponseModel: r,
            countryName: r.country,
            getCustomerCountryStatus: GetCustomerCountryStatus.success,
          ),
        );
      },
    );
  }

  FutureOr<void> _onUpdateStoriesUserEvent(
    UpdateStoriesUserEvent event,
    Emitter<AuthState> emit,
  ) async {
    if (_prefsRepository.storiesToken == null ||
        _prefsRepository.storiesToken == "") {
      return;
    }
    bool requestForMarketName = false;
    emit(
      state.copyWith(updateStoriesUserStatus: UpdateStoriesUserStatus.loading),
    );
    final response = await updateStoriesUserUseCase(
      UpdateStoriesUserParams(
        name: event.name,
        phone: event.phone,
        photo: event.photo,
      ),
    );
    response.fold(
      (l) {
        if (ErrorManager.shouldRetry('UpdateStoriesUserEvent', l.statusCode)) {
          add(UpdateStoriesUserEvent(name: event.name));
          ErrorManager.incrementRetry('UpdateStoriesUserEvent');
        }
        emit(
          state.copyWith(
            updateStoriesUserStatus: UpdateStoriesUserStatus.failure,
          ),
        );
      },
      (r) {
        requestForMarketName = true;
      },
    );
    if (!requestForMarketName) return;
    final marketResponse = await updateNameUseCase(
      UpdateNameParams(name: event.name),
    );
    marketResponse.fold(
      (l) {
        if (ErrorManager.shouldRetry('UpdateStoriesUserEvent', l.statusCode)) {
          add(UpdateStoriesUserEvent(name: event.name));
          ErrorManager.incrementRetry('UpdateStoriesUserEvent');
        }
        emit(
          state.copyWith(
            updateStoriesUserStatus: UpdateStoriesUserStatus.failure,
          ),
        );
      },
      (r) {
        requestForMarketName = true;
      },
    );
    if (!requestForMarketName) return;
    final chatResponse = await updateChatUserNameUseCase(
      UpdateChatUserNameParams(name: event.name ?? ""),
    );
    chatResponse.fold(
      (l) {
        if (ErrorManager.shouldRetry('UpdateStoriesUserEvent', l.statusCode)) {
          add(UpdateStoriesUserEvent(name: event.name));
          ErrorManager.incrementRetry('UpdateStoriesUserEvent');
        }
        emit(
          state.copyWith(
            updateStoriesUserStatus: UpdateStoriesUserStatus.failure,
          ),
        );
      },
      (r) {
        GetIt.I<StoryBloc>().add(const GetStoryEvent(withPaginition: false));
        ErrorManager.resetRetry('UpdateStoriesUserEvent');
        _prefsRepository.setMyStoriesName(event.name ?? "");
        _prefsRepository.setMyMarketName(event.name ?? "");

        GetIt.I<StoryBloc>().add(
          UpdateNameForUserInCollectionIfExistEvent(name: event.name ?? ""),
        );

        emit(
          state.copyWith(
            updateStoriesUserStatus: UpdateStoriesUserStatus.success,
          ),
        );
      },
    );
  }

  FutureOr<void> _onUpdateChatUserNameEvent(
    UpdateChatUserNameEvent event,
    Emitter<AuthState> emit,
  ) async {
    bool requestForMarketName = false;
    if (_prefsRepository.chatToken == null ||
        _prefsRepository.chatToken == "") {
      return;
    }
    emit(
      state.copyWith(
        updateChatUserNameStatus: UpdateChatUserNameStatus.loading,
      ),
    );
    final response = await updateChatUserNameUseCase(
      UpdateChatUserNameParams(name: event.name),
    );
    response.fold(
      (l) {
        if (ErrorManager.shouldRetry('UpdateChatUserNameEvent', l.statusCode)) {
          // Retry the flow that failed. This used to re-add
          // `UpdateStoriesUserEvent`, which starts a different chain — the
          // stories-first one — so a failed chat-name update ran the wrong
          // recovery and the chat name was never tried again.
          add(UpdateChatUserNameEvent(name: event.name));
          ErrorManager.incrementRetry('UpdateChatUserNameEvent');
        }
        emit(
          state.copyWith(
            updateChatUserNameStatus: UpdateChatUserNameStatus.failure,
          ),
        );
      },
      (r) {
        requestForMarketName = true;
      },
    );
    if (!requestForMarketName) return;
    final marketResponse = await updateNameUseCase(
      UpdateNameParams(name: event.name),
    );
    marketResponse.fold(
      (l) {
        if (ErrorManager.shouldRetry('UpdateChatUserNameEvent', l.statusCode)) {
          // Retry the flow that failed. This used to re-add
          // `UpdateStoriesUserEvent`, which starts a different chain — the
          // stories-first one — so a failed chat-name update ran the wrong
          // recovery and the chat name was never tried again.
          add(UpdateChatUserNameEvent(name: event.name));
          ErrorManager.incrementRetry('UpdateChatUserNameEvent');
        }
        emit(
          state.copyWith(
            updateChatUserNameStatus: UpdateChatUserNameStatus.failure,
          ),
        );
      },
      (r) {
        _prefsRepository.setMyChatName(event.name);
        _prefsRepository.setMyMarketName(event.name);
        requestForMarketName = true;
      },
    );
    if (!requestForMarketName) return;
    if (_prefsRepository.storiesToken == null ||
        _prefsRepository.storiesToken == "") {
      return;
    }
    final storiesResponse = await updateStoriesUserUseCase(
      UpdateStoriesUserParams(name: event.name),
    );
    storiesResponse.fold(
      (l) {
        if (ErrorManager.shouldRetry('UpdateChatUserNameEvent', l.statusCode)) {
          // Retry the flow that failed. This used to re-add
          // `UpdateStoriesUserEvent`, which starts a different chain — the
          // stories-first one — so a failed chat-name update ran the wrong
          // recovery and the chat name was never tried again.
          add(UpdateChatUserNameEvent(name: event.name));
          ErrorManager.incrementRetry('UpdateChatUserNameEvent');
        }
        emit(
          state.copyWith(
            updateChatUserNameStatus: UpdateChatUserNameStatus.failure,
          ),
        );
      },
      (r) {
        ErrorManager.resetRetry('UpdateChatUserNameEvent');
        _prefsRepository.setMyStoriesName(event.name);

        emit(
          state.copyWith(
            updateChatUserNameStatus: UpdateChatUserNameStatus.success,
          ),
        );
      },
    );
  }

  FutureOr<void> _onGenerateTokenForCommentEvent(
    GenerateTokenForCommentEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state.copyWith(
        generateTokenForCommentStatus: GenerateTokenForCommentStatus.loading,
      ),
    );
    await _prefsRepository.setTokenForComment("");
    final response = await generateTokenForCommentUseCase(
      GeneratingTokenForCommentParams(
        userId: event.userId,
        mobilePhone: event.mobilePhone,
        otpIdToken: event.otpIdToken,
      ),
    );
    await response.fold(
      (l) {
        if (ErrorManager.shouldRetry(
          'GenerateTokenForCommentEvent',
          l.statusCode,
        )) {
          add(
            GenerateTokenForCommentEvent(
              userId: event.userId,
              mobilePhone: event.mobilePhone,
              otpIdToken: event.otpIdToken,
            ),
          );
          ErrorManager.incrementRetry('GenerateTokenForCommentEvent');
          return;
        }
        emit(
          state.copyWith(
            generateTokenForCommentStatus:
                GenerateTokenForCommentStatus.failure,
          ),
        );
      },
      (r) async {
        // The pair sits inside the `data` envelope. The old code read
        // `comments_token` from the **root**, where it does not exist, so the
        // stored token was the string "null" and every comments request went
        // out as `Bearer null`.
        await _prefsRepository.setTokenForComment(r.data?.token ?? "");
        // Keep the refresh token that came with the pair, so a later 401 is
        // renewed instead of forcing a whole new exchange.
        await _prefsRepository.setCommentRefreshToken(r.data?.refreshToken);
        ErrorManager.resetRetry('GenerateTokenForCommentEvent');
        emit(
          state.copyWith(
            generateTokenForCommentStatus:
                GenerateTokenForCommentStatus.success,
          ),
        );
      },
    );
  }
}
