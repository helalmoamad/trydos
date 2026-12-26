import 'package:flutter/foundation.dart' hide Category;
import 'dart:async';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:mime/mime.dart';
import 'package:stream_transform/stream_transform.dart';
import 'package:trydos/common/helper/show_message.dart';
import 'package:trydos/generated/locale_keys.g.dart';
import 'package:trydos/core/error/error_manager.dart';
import 'package:trydos/core/use_case/use_case.dart';
import 'package:trydos/core/utils/extensions/list.dart';
import 'package:trydos/features/chat/domain/use_cases/block_user_id_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/change_chat_property_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/delete_chat_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/get_contacts_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/get_date_time.dart';
import 'package:trydos/features/chat/domain/use_cases/get_media_count_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/get_messages_between_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/get_messages_for_chat_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/get_my_chats_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/get_order_recipient_id_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/get_shared_product_count_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/read_all_messages_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/receive_message_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/save_contacts_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/search_For_message_text_in_chat_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/send_error_to_server_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/send_message_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/update_message_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/message_reminder_usecases.dart';
import 'package:trydos/features/chat/domain/use_cases/toggle_message_tag_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/archive_channel_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/mark_chat_unread_usecase.dart';
import 'package:trydos/features/app/blocs/sensitive_connectivity/sensitive_connectivity_bloc.dart';
import 'package:trydos/features/chat/data/models/message_reminder_model.dart';
import 'package:trydos/features/chat/data/models/message_tag_model.dart';
import 'package:trydos/features/chat/domain/use_cases/share_product_on_social_app_count_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/update_profile_chat_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/upload_file_usecase.dart';
import 'package:trydos/features/chat/domain/use_cases/share_product_with_contacts_or_channels_usecase.dart';
import 'package:trydos/features/home/presentation/manager/homeBloc/home_bloc.dart';
import 'package:trydos/features/home/presentation/manager/homeBloc/home_event.dart';
import 'package:trydos/main.dart';
import 'package:uuid/uuid.dart';
import '../../../../common/helper/helper_functions.dart';
import '../../../../core/data/model/pagination_model.dart';
import '../../../../core/domin/repositories/prefs_repository.dart';
import '../../../../core/domin/usecases/upload_file_cloudinary_usecase.dart';
import '../../data/models/my_chats_response_model.dart';
import '../../data/models/my_contacts_response_model.dart';
import 'chat_event.dart';
import 'chat_state.dart';
import 'helper_function_for_chat_bloc/group_received_message_on_days.dart';
import 'helper_function_for_chat_bloc/merge_chats_from_pagination.dart';
import 'package:trydos/common/helper/dev_log.dart';
import 'package:trydos/features/chat/presentation/utils/firebase_presence.dart';
import 'package:trydos/features/chat/presentation/utils/chat_presence.dart';

const throttleDuration = Duration(minutes: 2);

EventTransformer<E> throttleDroppable<E>(Duration duration) {
  return (events, mapper) {
    return droppable<E>().call(events.throttle(duration), mapper);
  };
}

@LazySingleton()
class ChatBloc extends HydratedBloc<ChatEvent, ChatState> {
  ChatBloc(
    this.getContactsUseCase,
    this.getMyChatsUseCase,
    this.shareProductOnAppsUseCase,
    this.saveContactsUseCase,
    this.sendMessageUseCase,
    this.getSharedProductCountUseCase,
    this.getMessagesBetweenUseCase,
    this.getOrderRecipientIdUseCase,
    this.uploadFileCloudinaryUseCase,
    this.getMessagesForChatUseCase,
    this.deleteChatUseCase,
    this.searchForMessageTextInChatUseCase,
    this.changeChatPropertyUseCase,
    this.uploadFileUseCase,
    this.readAllMessagesUseCase,
    this.receiveMessageUseCase,
    this.updateProfileInChatUseCase,
    this.shareProductWithContactsOrChannelsUsecase,
    this.getMediaCountUseCase,
    this.getDateTimeUseCase,
    this.blockOrDeleteBlockUserUseCase,
    this.sendErrorToServerUseCase,
    this.updateMessageUseCase,
    this.toggleMessageTagUseCase,
    this.createMessageReminderUseCase,
    this.getMyRemindersUseCase,
    this.deleteMessageReminderUseCase,
    this.archiveChannelUseCase,
    this.markChatUnreadUseCase,
  ) : super(ChatState()) {
    on<ChatEvent>((event, emit) {});
    on<UpdateChannelObjectFromNotificationEvent>(
      _onUpdateChannelObjectFromNotificationEvent,
    );
    on<UpdateProfileInChatEvent>(_onUpdateProfileInChatEvent);
    on<SendErrorChatToServerEvent>(_onSendErrorChatToServerEvent);
    on<IncreaseSharedProductCountOnSocialAppEvent>(
      _onIncreaseSharedProductCountOnSocialAppEvent,
    );
    on<DeleteChatFromNotificationEvent>(_onDeleteChatFromNotificationEvent);
    on<ChangeGlobalUsedVariablesInBloc>(_onChangeGlobalUsedVariablesInBloc);
    on<ResendMessageEvent>(_onResendMessageEvent);
    on<GetDateTimeEvent>(_onGetDateTimeEvent);
    on<AddDurationToMessageCallEvent>(_onAddDurationToMessageCallEvent);
    on<AddAMessageToAChannel>(_onAddAMessageToAChannel);
    on<AddChannelToChannels>(_onAddChannelToChannels);
    on<AddUserConntctSatuseEvent>(_onAddUserConntctSatuseEvent);
    on<SendMessageEvent>(_onSendMessageEvent);
    on<UpdateMessageEvent>(_onUpdateMessageEvent);
    on<MessageUpdatedFromNotificationEvent>(
      _onMessageUpdatedFromNotificationEvent,
    );
    on<ToggleMessageTagEvent>(_onToggleMessageTagEvent);
    on<SetMessageReminderEvent>(_onSetMessageReminderEvent);
    on<CancelMessageReminderEvent>(_onCancelMessageReminderEvent);
    on<GetMyRemindersEvent>(_onGetMyRemindersEvent);
    on<ArchiveChatEvent>(_onArchiveChatEvent);
    on<GetArchivedChatsEvent>(_onGetArchivedChatsEvent);
    on<MarkChatUnreadEvent>(_onMarkChatUnreadEvent);
    on<BlockOrDeleteBlockUserEvent>(_onBlockOrDeleteBlockUserEvent);
    on<ShareProductWithContactsOrChannelsEvent>(
      _onShareProductWithContactsOrChannelsEvent,
    );
    on<IncreaseFileImageVideoCounterEvent>(
      _onIncreaseFileImageVideoCounterEvent,
    );
    on<ReadAllMessagesEvent>(_onReadAllMessagesEvent);
    on<NotifyThatIReceivedMessageEvent>(_onNotifyThatIReceivedMessageEvent);
    on<ReceiveMessageEvent>(_onReceiveMessageEvent);
    on<UploadFileEvent>(_onUploadFileEvent);
    on<ChangeSlop>(_onChangeSlop);
    on<DeleteMessageNotificationReceivedInChatsEvent>(
      _onDeleteMessageNotificationReceivedInChatsEvent,
    );
    on<DeleteChatEvent>(_onDeleteChatEvent);
    on<ClearChatEvent>(_onClearChatEvent);

    //  on<GetSharedProductCountEvent>(_onGetSharedProductCountEvent);
    on<ReceiveMessageFromPusherEvent>(_onReceiveMessageFromPusherEvent);
    on<WatchedMessageFromPusherEvent>(_onWatchedMessageFromPusherEvent);
    on<ChangeChatPropertyEvent>(_onChangeChatPropertyEvent);
    on<GetMessagesForChatEvent>(_onGetMessagesForChatEvent);
    on<GetAllMessagesBetweenEvent>(
      _onGetAllMessagesBetweenEvent,
      transformer: throttleDroppable(const Duration(seconds: 2)),
    );
    on<SaveContactsEvent>(
      _onSaveContactsEvent,
      transformer: throttleDroppable(throttleDuration),
    );
    on<GetChatsEvent>(_onGetChatsEvent);
    on<GetOrderRecipientIdEvent>(_onGetOrderRecipientIdEvent);

    on<ReceiveMissCallEvent>(_onReceiveMissCallEvent);

    on<GetContactsEvent>(_onGetContactsEvent);
    on<AddContactEvent>(_onAddContactEvent);

    on<AddMediaCountEvent>(_onAddMediaCountEvent);
    on<SearchTextInChatEvent>(
      _onSearchTextInChatEvent,
      transformer: restartable(),
    );
    on<ChangeStatusShareProructToInitialEvent>(
      _onChangeStatusShareProructToInitialEvent,
    );
  }

  final SendMessageUseCase sendMessageUseCase;
  final UpdateMessageUseCase updateMessageUseCase;
  final ToggleMessageTagUseCase toggleMessageTagUseCase;
  final CreateMessageReminderUseCase createMessageReminderUseCase;
  final GetMyRemindersUseCase getMyRemindersUseCase;
  final DeleteMessageReminderUseCase deleteMessageReminderUseCase;
  final ArchiveChannelUseCase archiveChannelUseCase;
  final MarkChatUnreadUseCase markChatUnreadUseCase;
  final GetMediaCountUseCase getMediaCountUseCase;
  final SaveContactsUseCase saveContactsUseCase;
  final GetContactsUseCase getContactsUseCase;
  final GetSharedProductCountUseCase getSharedProductCountUseCase;
  final GetDateTimeUseCase getDateTimeUseCase;
  final BlockOrDeleteBlockUserUseCase blockOrDeleteBlockUserUseCase;
  final GetMyChatsUseCase getMyChatsUseCase;
  final GetOrderRecipientIdUseCase getOrderRecipientIdUseCase;
  final SendErrorToServerUseCase sendErrorToServerUseCase;
  final UploadFileCloudinaryUseCase uploadFileCloudinaryUseCase;
  final UploadFileUseCase uploadFileUseCase;
  final UpdateProfileInChatUseCase updateProfileInChatUseCase;
  final ShareProductOnAppsUseCase shareProductOnAppsUseCase;
  final SearchForMessageTextInChatUseCase searchForMessageTextInChatUseCase;
  final ReadAllMessagesUseCase readAllMessagesUseCase;
  final ReceiveMessageUseCase receiveMessageUseCase;
  final DeleteChatUseCase deleteChatUseCase;
  final ChangeChatPropertyUseCase changeChatPropertyUseCase;
  final GetMessagesForChatUseCase getMessagesForChatUseCase;
  final GetMessagesBetweenUseCase getMessagesBetweenUseCase;
  final ShareProductWithContactsOrChannelsUsecase
  shareProductWithContactsOrChannelsUsecase;
  final PrefsRepository _prefsRepository = GetIt.I<PrefsRepository>();
  String? currentOpenedChatId;
  bool enableRequestGetChats = true;

  /// جلبٌ لا يجوز إسقاطه وصل والجلبُ مشغول — يُعاد ما إن يفرغ.
  bool _refreshAgainWhenDone = false;

  /// يُطلق الجلبَ المؤجَّل إن كان ينتظر، ويقول هل أطلقه.
  ///
  /// ويُنادى من **كلّ** مخرجٍ لجلب المحادثات — النجاحِ والفشلِ والخروجِ
  /// المبكر. فمخرجٌ واحدٌ يُغفله يُسقط خبراً لا يأتي مرّتين.
  bool _resumePendingRefresh() {
    if (!_refreshAgainWhenDone) return false;
    _refreshAgainWhenDone = false;
    add(const GetChatsEvent(limit: 10, forced: true));
    return true;
  }

  FutureOr<void> _onClearChatEvent(
    ClearChatEvent event,
    Emitter<ChatState> emit,
  ) async {
    // الحضورُ بياناتٌ شخصيّةٌ كجهات الاتّصال: يُمحى ما حُفظ منه وتُلغى
    // متابعاتُه، وإلّا ظهر حضورُ أصدقاء الحساب السابق للحساب التالي.
    ChatPresence.forgetAll();
    FirebasePresence.unwatchAllPresence();
    FirebasePresence.stopPublishingPresence();
    // والنشاطُ مثلُه: مستمعوه على عقد أصدقاء الحساب السابق، و`myChatId` ثابتٌ
    // لا يُعاد قراءتُه — فمستمعٌ باقٍ يكتب نشاطاً في محادثةٍ لم تعد موجودة.
    FirebasePresence.unwatchAllTyping();
    emit(
      state.copyWith(
        unReadMessagesFromAllChats: 0,
        currentMessage: [],
        currentFailedMessage: [],
        chats: [],
        pinnedChats: [],
        // جهات الاتصال والتذكيرات بيانات **شخصية** بقدر المحادثات.
        //
        // `ChatBloc` مسجَّل `lazySingleton` فلا يُغلق ولا يُعاد إنشاؤه، وحالته
        // في الذاكرة تبقى حيّة بعد الخروج. ومسار الخروج يمسح تخزين
        // `hydrated_bloc` على القرص ثم يطلق هذا الحدث — فما لا يُصفَّر هنا
        // يبقى معروضاً للحساب التالي، ثم يُعاد كتابته على القرص مع أوّل حفظ
        // للحالة. وهذا سبب ظهور جهات اتصال حساب آخر على الجهاز نفسه.
        contacts: [],
        reminders: [],
        createAnewChat: false,
      ),
    );
  }

  FutureOr<void> _onBlockOrDeleteBlockUserEvent(
    BlockOrDeleteBlockUserEvent event,
    Emitter<ChatState> emit,
  ) async {
    emit(
      state.copyWith(
        blockOrDeleteBlockUserStatus: BlockOrDeleteBlockUserStatus.loading,
      ),
    );
    final result = await blockOrDeleteBlockUserUseCase.call(
      BlockUserParams(
        ReceiveUserId: event.receiverUserId!,
        isBlock: event.isBlock!,
      ),
    );
    result.fold(
      (l) {
        emit(
          state.copyWith(
            blockOrDeleteBlockUserStatus: BlockOrDeleteBlockUserStatus.failure,
          ),
        );
        showMessage(l.message, hasError: true);
      },
      (r) {
        bool fromPinned = false;
        List<Chat> chats;
        List<ChannelMember> channelMembers = [];
        if (state.chats.any((e) => e.id == event.channelId)) {
          chats = state.chats;
        }
        //todo the same but from the pinned channels
        else {
          fromPinned = true;
          chats = state.pinnedChats;
        }
        int index = chats.indexWhere(
          (element) => element.id == event.channelId,
        );
        if (index != -1) {
          channelMembers = chats[index].channelMembers ?? [];
          int channelMemberIndex = channelMembers.indexWhere(
            (element) => element.userId.toString() == event.receiverUserId,
          );
          ChannelMember channelMember = channelMembers.firstWhere(
            (element) => element.userId.toString() == event.receiverUserId,
          );
          channelMember = channelMember.copyWith(
            isBlocked: ((event.isBlock ?? false) ? 1 : 0),
          );
          channelMembers[channelMemberIndex] = channelMember;
          chats[index] = chats[index].copyWith(channelMembers: channelMembers);
        }

        emit(
          state.copyWith(
            chats: fromPinned ? state.chats : chats,
            pinnedChats: !fromPinned ? state.pinnedChats : chats,
            blockOrDeleteBlockUserStatus: BlockOrDeleteBlockUserStatus.success,
          ),
        );

        // رسالةُ الخادمِ تُعرض **في النسخةِ المنشورةِ أيضاً**.
        //
        // فشرطُ `showMessage` هو `kDebugMode || showInRelease || hasError`،
        // و`showInRelease` صِفرُها `false`. فكان تأكيدُ الحظرِ يظهر في نسخةِ
        // التطويرِ وحدَها ويُسقَط صامتاً من النسخةِ التي على الجهاز — والحظرُ
        // نفسُه يعمل، فيبدو كأنّ الرسالةَ غيرُ مكتوبةٍ أصلاً.
        //
        // والويبُ يعرضها من طبقةِ الشبكةِ لا من زرِّ الحظر: `fetchData` يُظهر
        // `message` لكلِّ ردٍّ ناجحٍ ما دامت غيرَ فارغة. ومن هناك جاءت «تمّ
        // الحظر».
        //
        // والفراغُ شرطُ الويبِ نفسُه (`msg.length > 0`): فصندوقٌ بعنوانِ
        // «معلومة» بلا نصٍّ تحتَه أسوأُ من لا شيء.
        final String message = r.message ?? "";
        if (message.isNotEmpty) {
          showMessage(message, showInRelease: true);
        }
      },
    );
  }

  /// يعلّم محادثة كغير مقروءة.
  ///
  /// عرض متفائل بـ«واحد» فوراً: العدّاد على البطاقة، ومجموع غير المقروء الذي
  /// يظهر على أيقونة الدردشة وبجوار «المؤرشفة» — كلّها من نفس المصدر فتتحرّك
  /// معاً في اللحظة نفسها.
  ///
  /// وعند النجاح نأخذ العدد **الذي أعاده الخادم** لا واحداً: المواصفة تقول
  /// «واحد على الأقل»، فقد يعود أكبر إن كانت هناك رسائل غير مقروءة فعلاً.
  FutureOr<void> _onMarkChatUnreadEvent(
    MarkChatUnreadEvent event,
    Emitter<ChatState> emit,
  ) async {
    final String id = event.channelId;
    // محادثة محلّية لم يؤكّدها الخادم لا عدّاد لها عنده.
    if (int.tryParse(id) == null) return;

    final List<Chat> previousChats = state.chats;
    final List<Chat> previousPinned = state.pinnedChats;
    final int previousUnread = state.unReadMessagesFromAllChats;

    int currentOf(List<Chat> source) {
      for (final Chat chat in source) {
        if (chat.id == id) return chat.totalUnreadMessageCount ?? 0;
      }
      return 0;
    }

    final int before = currentOf(state.chats) + currentOf(state.pinnedChats);

    void apply(int count) {
      List<Chat> setCount(List<Chat> source) => source
          .map(
            (chat) => chat.id == id
                ? chat.copyWith(totalUnreadMessageCount: count)
                : chat,
          )
          .toList();

      final List<Chat> chats = setCount(state.chats);
      final List<Chat> pinnedChats = setCount(state.pinnedChats);
      emit(
        state.copyWith(
          chats: chats,
          pinnedChats: pinnedChats,
          unReadMessagesFromAllChats: unreadChatsCount(chats, pinnedChats),
          newSortedChatsByDate: groupReceivedMessageOnDays(
            chats: [...chats, ...pinnedChats],
          ),
        ),
      );
    }

    apply(before > 0 ? before : 1);

    final response = await markChatUnreadUseCase(
      MarkChatUnreadParams(channelId: id),
    );

    response.fold(
      (l) => emit(
        state.copyWith(
          chats: previousChats,
          pinnedChats: previousPinned,
          unReadMessagesFromAllChats: previousUnread,
          newSortedChatsByDate: groupReceivedMessageOnDays(
            chats: [...previousChats, ...previousPinned],
          ),
        ),
      ),
      (r) => apply(r.totalUnreadMessageCount),
    );
  }

  /// يقلب علم الأرشفة على محادثة داخل قائمة، ويعيد القائمة بعد التعديل.
  ///
  /// المحادثة لا تغادر قائمتها: المؤرشفة تبقى حيث هي (`chats` أو `pinnedChats`)
  /// ويتغيّر علمها فقط. فكل ما يبحث عنها — فتح المحادثة، البحث، ووصول رسالة
  /// جديدة — يظل يجدها.
  List<Chat> _chatsWithArchiveFlag(
    List<Chat> source, {
    required String channelId,
    required bool archived,
  }) {
    return source.map((chat) {
      if (chat.id != channelId) return chat;
      // نحدّث المصدرين معاً: `is_archived` على القناة و`archived` على عضويّتي،
      // لأن الشاشات القديمة ما زالت تقرأ الثاني.
      final List<ChannelMember>? members = chat.channelMembers?.map((member) {
        if (member.userId != _prefsRepository.myChatId) return member;
        return member.copyWith(archived: archived ? 1 : 0);
      }).toList();
      return chat.copyWith(
        isArchived: archived ? 1 : 0,
        channelMembers: members,
      );
    }).toList();
  }

  /// يؤرشف محادثة أو يلغي أرشفتها.
  ///
  /// عرض متفائل: العلم يُقلب فوراً فتختفي المحادثة من القائمة (أو تعود إليها)
  /// بلا انتظار، ويُعاد ما كان عند الفشل. والأرشفة فعل يتوقّع المستخدم أثره في
  /// الحال.
  ///
  /// عند النجاح نعيد تطبيق ما **أعاده الخادم** لا ما طلبناه — فإن استقرّ على
  /// قيمة أخرى تتبعها الواجهة بدل أن تكذب.
  FutureOr<void> _onArchiveChatEvent(
    ArchiveChatEvent event,
    Emitter<ChatState> emit,
  ) async {
    final List<Chat> previousChats = state.chats;
    final List<Chat> previousPinned = state.pinnedChats;

    void apply(bool archived, ArchiveChatStatus status) {
      emit(
        state.copyWith(
          chats: _chatsWithArchiveFlag(
            state.chats,
            channelId: event.channelId,
            archived: archived,
          ),
          pinnedChats: _chatsWithArchiveFlag(
            state.pinnedChats,
            channelId: event.channelId,
            archived: archived,
          ),
          archiveChatStatus: status,
        ),
      );
    }

    apply(event.archived, ArchiveChatStatus.loading);

    final response = await archiveChannelUseCase(
      ArchiveChannelParams(
        channelId: event.channelId,
        archived: event.archived,
      ),
    );

    response.fold(
      (l) => emit(
        state.copyWith(
          chats: previousChats,
          pinnedChats: previousPinned,
          archiveChatStatus: ArchiveChatStatus.failure,
        ),
      ),
      (r) => apply(r.archived == 1, ArchiveChatStatus.success),
    );
  }

  /// يجلب المحادثات المؤرشفة ويدمجها في نفس قوائم الحالة.
  ///
  /// `my_channels` يستثني المؤرشفة افتراضياً، فبلا هذا الطلب تختفي من الحالة
  /// بعد أوّل تحديث — ومعها تنكسر أي رسالة تصل إليها. الدمج (لا الاستبدال) هو
  /// ما يُبقي القوائم كاملة.
  FutureOr<void> _onGetArchivedChatsEvent(
    GetArchivedChatsEvent event,
    Emitter<ChatState> emit,
  ) async {
    if ((_prefsRepository.chatToken?.length ?? 0) < 10) return;

    final response = await getMyChatsUseCase(
      const GetMyChatsParams(limit: 50, messagesLimit: 20, archived: true),
    );

    response.fold((l) {}, (r) {
      final List<Chat> archived = [
        ...(r.data?.chats ?? []),
        ...(r.data?.pinnedChats ?? []),
      ];
      if (archived.isEmpty) return;

      // علمٌ صريح: الخادم قد لا يضع `is_archived` في هذا الرد، لكنّ كل ما فيه
      // مؤرشف بحكم الطلب نفسه.
      // وعدّادُ غير المقروء المحلّيُّ يبقى إن كان أعلى — كما في تحديث القائمة،
      // وللسبب نفسِه: انظر [keepLocalUnread].
      final List<Chat> incoming = keepLocalUnread(
        archived.map((chat) => chat.copyWith(isArchived: 1)).toList(),
        <Chat>[...state.chats, ...state.pinnedChats],
      );
      final Set<String?> incomingIds = incoming.map((e) => e.id).toSet();

      // دمج لا استبدال: تُزال النسخ القديمة لنفس المعرّفات ثم تُضاف الواردة،
      // فلا تتكرّر محادثة ولا تُفقد غير المؤرشفة.
      final List<Chat> chats = List.of(state.chats)
        ..removeWhere((e) => incomingIds.contains(e.id))
        ..addAll(incoming);
      final List<Chat> pinnedChats = List.of(state.pinnedChats)
        ..removeWhere((e) => incomingIds.contains(e.id));

      // إعادة حساب العدّاد كاملاً من القوائم بعد الدمج، لا إضافة نصيب
      // المؤرشفة إلى الرقم السابق: إعادة تشغيل هذا الحدث مرّتين كانت ستضاعف
      // العدّ. الحساب من الحالة لا من الردّ يجعله صحيحاً مهما تكرّر.
      emit(
        state.copyWith(
          chats: sortChatsByTime(chats),
          pinnedChats: pinnedChats,
          unReadMessagesFromAllChats: unreadChatsCount(chats, pinnedChats),
          newSortedChatsByDate: groupReceivedMessageOnDays(
            chats: [...chats, ...pinnedChats],
          ),
        ),
      );
    });
  }

  /// يضيف وسماً إلى رسالة أو يزيله.
  ///
  /// لا عرض متفائل: الخادم يعيد **القائمة كاملة بعد التغيير**، وفيها العدّاد
  /// ومن وسموا — وهي أرقام لا نملك حسابها عندنا، فقد يكون عضوٌ آخر وسم نفس
  /// الرسالة بينما النافذة مفتوحة. فننتظر ونأخذ ما عاد.
  ///
  /// والوسم مشترك لا شخصي، فالخادم يبثّ `UpdatingMessageEvent` إلى بقية
  /// الأعضاء بنفسه — لا عمل علينا هنا تجاه الطرف الآخر.
  FutureOr<void> _onToggleMessageTagEvent(
    ToggleMessageTagEvent event,
    Emitter<ChatState> emit,
  ) async {
    emit(
      state.copyWith(toggleMessageTagStatus: ToggleMessageTagStatus.loading),
    );

    final response = await toggleMessageTagUseCase(
      ToggleMessageTagParams(
        messageId: event.messageId,
        tag: event.tag,
        add: event.add,
      ),
    );

    response.fold(
      (l) => emit(
        state.copyWith(toggleMessageTagStatus: ToggleMessageTagStatus.failure),
      ),
      (r) {
        final List<Chat> chats = _chatsWithTags(
          state.chats,
          channelId: event.channelId,
          messageId: event.messageId,
          tags: r.tags,
        );
        final List<Chat> pinnedChats = _chatsWithTags(
          state.pinnedChats,
          channelId: event.channelId,
          messageId: event.messageId,
          tags: r.tags,
        );

        emit(
          state.copyWith(
            chats: chats,
            pinnedChats: pinnedChats,
            newSortedChatsByDate: groupReceivedMessageOnDays(
              chats: [...chats, ...pinnedChats],
            ),
            toggleMessageTagStatus: ToggleMessageTagStatus.success,
          ),
        );
      },
    );
  }

  /// عدد المحادثات التي تنتظر القراءة — **لا عدد الرسائل**.
  ///
  /// محادثةٌ فيها خمس رسائل غير مقروءة تُحسب واحدة: العدّاد يجيب «كم محادثة
  /// تنتظرك»، لا «كم رسالة وصلتك».
  ///
  /// ويُحسب من القوائم في كل مرّة بدل أن يُجمع ويُطرح. كانت سبعة مواضع
  /// تحرّكه كلٌّ بحسابه الخاص، فيكفي أن يخطئ واحدٌ منها لتنزلق القيمة ولا
  /// تعود — وقد وصلت إلى `-1` فاختفت الشارة عن أيقونة الدردشة. الحساب من
  /// المصدر لا يَعرف الانزلاق.
  ///
  /// والمطابقة بالمعرّف تمنع عدّ محادثة مرّتين لو ظهرت في القائمتين معاً.
  static int unreadChatsCount(List<Chat> chats, List<Chat> pinnedChats) {
    final Set<String> seen = {};
    int count = 0;
    for (final Chat chat in [...chats, ...pinnedChats]) {
      final String? id = chat.id;
      if (id != null && !seen.add(id)) continue;
      if ((chat.totalUnreadMessageCount ?? 0) > 0) count++;
    }
    return count;
  }

  /// نسخةٌ من [incoming] فيها عدّادُ غير المقروء المحلّيُّ متى كان أعلى.
  ///
  /// **عدّادُ المحادثة لا ينزل إلّا بفعلٍ صريح:** فتحُها
  /// (`ReadAllMessagesEvent`)، أو قراءتُها من جهازٍ آخر
  /// (`WatchedMessageFromPusherEvent` باسمي أنا)، أو تعليمُها مقروءةً.
  /// وتحديثُ القائمة ليس واحداً منها.
  ///
  /// وكان ردُّ `my_channels` يحلّ محلَّ القائمة بعدّاداته كما هي: فرسالةٌ وصلت
  /// ورفعت العدّادَ محلّيّاً يَمحوها أوّلُ `GetChatsEvent` — وهو ما يُطلَق
  /// لحظةَ فتح قائمة المحادثات — فتختفي الشارةُ عن الأيقونة ويختفي رقمُ الصفّ،
  /// كأنّ المحادثةَ قُرئت وما فُتحت. وهذا أصلُ الخلل لا المحادثةُ المُصطنَعة
  /// وحدَها.
  ///
  /// و[known] القائمتان معاً: المحادثةُ تنتقل بين المثبَّتة وغيرها.
  static List<Chat> keepLocalUnread(List<Chat> incoming, List<Chat> known) {
    final Map<String, int> local = <String, int>{};
    for (final Chat chat in known) {
      final String? id = chat.id;
      if (id == null) continue;
      final int count = chat.totalUnreadMessageCount ?? 0;
      if (count > 0) local[id] = count;
    }
    if (local.isEmpty) return incoming;
    return incoming.map((Chat chat) {
      final int? mine = local[chat.id];
      if (mine == null) return chat;
      final int theirs = chat.totalUnreadMessageCount ?? 0;
      return theirs >= mine
          ? chat
          : chat.copyWith(totalUnreadMessageCount: mine);
    }).toList();
  }

  /// المحادثةُ بعد تحديثِ قناةٍ من إشعار: خصائصُ الوارد، وما لا يحمله منها.
  ///
  /// `ChannelUpdatedEvent` يحمل **القناة** — أعضاءها واسمها وأعلامها — ولا
  /// يحمل رسائلَها ولا عدّادَ غير المقروء فيها. وكان الوارد يحلّ محلَّ
  /// المحادثة كاملةً، فيسقط الاثنان معاً: يختفي رقمُ الصفّ، ويسقط الصفُّ نفسُه
  /// من العرض — فقائمةُ المحادثات تُخفي ما لا رسالةَ له.
  ///
  /// وقاعدةُ العدّاد هي قاعدةُ [keepLocalUnread]: لا ينزل إلّا بقراءةٍ صريحة.
  static Chat mergeChannelUpdate(Chat local, Chat incoming) {
    final List<Message>? incomingMessages = incoming.messages;
    final int incomingUnread = incoming.totalUnreadMessageCount ?? 0;
    final int localUnread = local.totalUnreadMessageCount ?? 0;
    return incoming.copyWith(
      messages: (incomingMessages == null || incomingMessages.isEmpty)
          ? local.messages
          : incomingMessages,
      totalUnreadMessageCount: incomingUnread >= localUnread
          ? incoming.totalUnreadMessageCount
          : localUnread,
      localId: incoming.localId ?? local.localId,
    );
  }

  /// آخرُ لحظةٍ في المحادثة، أو `null` إن لم تحمل رسالةً مؤرَّخة.
  static DateTime? lastMessageAt(Chat chat) {
    final List<Message>? messages = chat.messages;
    if (messages == null || messages.isEmpty) return null;
    DateTime? newest;
    for (final Message message in messages) {
      final DateTime? at = message.createdAt;
      if (at == null) continue;
      if (newest == null || at.isAfter(newest)) newest = at;
    }
    return newest;
  }

  /// [source] مرتَّبةً بالأحدثِ رسالةً أوّلاً.
  ///
  /// ترتيبُ القائمة **عندنا** لا عند الخادم: الصفُّ الذي وصلته رسالةٌ الآن
  /// يُدرَج في الرأس محلّيّاً، ثمّ كان أوّلُ تحديثٍ يستبدل القائمة بترتيب الردّ
  /// فيعود الصفُّ إلى موضعه القديم — فتبدو الرسالةُ الجديدةُ وكأنّها لم تصل.
  ///
  /// ومَن لا رسالةَ له في الذيل: قائمةُ المحادثات تُخفيه أصلاً، فلا يصحّ أن
  /// يتصدّر.
  ///
  /// والمتساويان يبقيان بترتيبهما الوارد: `List.sort` غيرُ مستقرّ، فبلا
  /// المقارنة بالموضع تتبادل محادثتان بالثانية نفسِها مكانَيهما مع كلّ تحديث.
  static List<Chat> newestFirst(List<Chat> source) {
    final List<MapEntry<int, Chat>> indexed = source.asMap().entries.toList();
    indexed.sort((MapEntry<int, Chat> a, MapEntry<int, Chat> b) {
      final DateTime? x = lastMessageAt(a.value);
      final DateTime? y = lastMessageAt(b.value);
      if (x != null && y != null) {
        final int byTime = y.compareTo(x);
        if (byTime != 0) return byTime;
      } else if (x == null && y != null) {
        return 1;
      } else if (x != null && y == null) {
        return -1;
      }
      return a.key.compareTo(b.key);
    });
    return indexed.map((MapEntry<int, Chat> e) => e.value).toList();
  }

  /// يستبدل وسوم رسالة داخل قناتها بالقائمة التي أعادها الخادم.
  List<Chat> _chatsWithTags(
    List<Chat> source, {
    required String? channelId,
    required String? messageId,
    required List<MessageTag> tags,
  }) {
    if (channelId == null || messageId == null) return source;
    return source.map((chat) {
      if (chat.id != channelId) return chat;
      final List<Message> messages = List.of(chat.messages ?? []);
      final int index = messages.indexWhere(
        (element) => element.id == messageId || element.localId == messageId,
      );
      if (index == -1) return chat;
      messages[index] = messages[index].copyWith(tags: tags);
      return chat.copyWith(messages: messages);
    }).toList();
  }

  /// يضبط تذكيراً على رسالة (أو يغيّر وقت تذكير قائم).
  ///
  /// لا عرض متفائل: النافذة تنتظر ردّ الخادم لأنه هو من يولّد `id` التذكير،
  /// وبدونه لا يمكن إلغاؤه لاحقاً. عند النجاح نعلّق التذكير على الرسالة في
  /// الحالة، فيظهر الجرس، ونضيفه إلى قائمة التذكيرات مرتّبةً بالأقرب.
  FutureOr<void> _onSetMessageReminderEvent(
    SetMessageReminderEvent event,
    Emitter<ChatState> emit,
  ) async {
    emit(
      state.copyWith(
        setMessageReminderStatus: SetMessageReminderStatus.loading,
      ),
    );

    final response = await createMessageReminderUseCase(
      CreateMessageReminderParams(
        messageId: event.messageId,
        remindAt: event.remindAt,
      ),
    );

    response.fold(
      (l) => emit(
        state.copyWith(
          setMessageReminderStatus: SetMessageReminderStatus.failure,
        ),
      ),
      (r) {
        final List<Chat> chats = _chatsWithReminder(
          state.chats,
          channelId: event.channelId,
          messageId: event.messageId,
          reminder: r.reminder,
        );
        final List<Chat> pinnedChats = _chatsWithReminder(
          state.pinnedChats,
          channelId: event.channelId,
          messageId: event.messageId,
          reminder: r.reminder,
        );

        // تذكير الرسالة نفسها يُستبدل لا يُكرَّر: الخادم يحدّث القائم ويبقي
        // معرّفه، فقد يعود بنفس الـ id أو بواحد جديد لنفس الرسالة.
        final List<MessageReminderItem> reminders = List.of(state.reminders)
          ..removeWhere(
            (e) => e.messageId == r.messageId || e.reminder.id == r.reminder.id,
          )
          ..add(r)
          ..sort(_byRemindAt);

        emit(
          state.copyWith(
            chats: chats,
            pinnedChats: pinnedChats,
            reminders: reminders,
            newSortedChatsByDate: groupReceivedMessageOnDays(
              chats: [...chats, ...pinnedChats],
            ),
            setMessageReminderStatus: SetMessageReminderStatus.success,
          ),
        );
      },
    );
  }

  /// يلغي تذكيراً.
  ///
  /// هنا **عرض متفائل**: الجرس يختفي والسطر يُزال فوراً، ويُعادان إن فشل
  /// الطلب. الإلغاء فعل يتوقّع المستخدم أثره في الحال، بعكس الضبط الذي ينتظر
  /// معرّفاً من الخادم.
  FutureOr<void> _onCancelMessageReminderEvent(
    CancelMessageReminderEvent event,
    Emitter<ChatState> emit,
  ) async {
    final List<MessageReminderItem> previous = List.of(state.reminders);
    final List<Chat> previousChats = state.chats;
    final List<Chat> previousPinned = state.pinnedChats;

    final List<Chat> chats = _chatsWithReminder(
      state.chats,
      channelId: event.channelId,
      messageId: event.messageId,
      reminder: null,
    );
    final List<Chat> pinnedChats = _chatsWithReminder(
      state.pinnedChats,
      channelId: event.channelId,
      messageId: event.messageId,
      reminder: null,
    );

    emit(
      state.copyWith(
        chats: chats,
        pinnedChats: pinnedChats,
        reminders: previous
            .where((e) => e.reminder.id != event.reminderId)
            .toList(),
        newSortedChatsByDate: groupReceivedMessageOnDays(
          chats: [...chats, ...pinnedChats],
        ),
        setMessageReminderStatus: SetMessageReminderStatus.loading,
      ),
    );

    final response = await deleteMessageReminderUseCase(
      DeleteMessageReminderParams(reminderId: event.reminderId),
    );

    response.fold(
      (l) => emit(
        state.copyWith(
          chats: previousChats,
          pinnedChats: previousPinned,
          reminders: previous,
          newSortedChatsByDate: groupReceivedMessageOnDays(
            chats: [...previousChats, ...previousPinned],
          ),
          setMessageReminderStatus: SetMessageReminderStatus.failure,
        ),
      ),
      (r) => emit(
        state.copyWith(
          setMessageReminderStatus: SetMessageReminderStatus.success,
        ),
      ),
    );
  }

  FutureOr<void> _onGetMyRemindersEvent(
    GetMyRemindersEvent event,
    Emitter<ChatState> emit,
  ) async {
    emit(state.copyWith(getMyRemindersStatus: GetMyRemindersStatus.loading));

    final response = await getMyRemindersUseCase(NoParams());

    response.fold(
      (l) => emit(
        state.copyWith(getMyRemindersStatus: GetMyRemindersStatus.failure),
      ),
      (r) => emit(
        state.copyWith(
          reminders: List.of(r)..sort(_byRemindAt),
          getMyRemindersStatus: GetMyRemindersStatus.success,
        ),
      ),
    );
  }

  /// الأقرب موعداً أولاً. تذكير بلا وقت يُدفع إلى الآخر بدل أن يتصدّر.
  static int _byRemindAt(MessageReminderItem a, MessageReminderItem b) {
    final DateTime? x = a.reminder.remindAt;
    final DateTime? y = b.reminder.remindAt;
    if (x == null) return 1;
    if (y == null) return -1;
    return x.compareTo(y);
  }

  /// يعلّق تذكيراً على رسالة أو يزيله عنها ([reminder] بـ `null`).
  ///
  /// لا يستعمل [_chatsWithMessageReplaced] لأن `copyWith` لا تستطيع إعادة حقل
  /// إلى `null` — فالإزالة تحتاج بناء الرسالة من جديد.
  List<Chat> _chatsWithReminder(
    List<Chat> source, {
    required String? channelId,
    required String? messageId,
    required MessageReminderInfo? reminder,
  }) {
    if (channelId == null || messageId == null) return source;
    return source.map((chat) {
      if (chat.id != channelId) return chat;
      final List<Message> messages = List.of(chat.messages ?? []);
      final int index = messages.indexWhere(
        (element) => element.id == messageId || element.localId == messageId,
      );
      if (index == -1) return chat;
      messages[index] = messages[index].copyWithReminder(reminder);
      return chat.copyWith(messages: messages);
    }).toList();
  }

  /// يستبدل رسالة داخل قناتها بنسخة جديدة، ويعيد القائمة بعد الاستبدال.
  ///
  /// المطابقة بـ `id` و`localId` معاً: رسالة أُرسلت في هذه الجلسة تحمل معرّف
  /// الخادم في `id` ومعرّفها المحلي في `localId`. ويُحتفظ بـ `localId` القديم
  /// لأن الواجهة تتعرّف به على الرسالة وردّ الخادم لا يحمله.
  ///
  /// تخدم مسارين: تعديلي أنا ([_onUpdateMessageEvent])، وتعديل الطرف الآخر
  /// الواصل بإشعار ([_onMessageUpdatedFromNotificationEvent]).
  List<Chat> _chatsWithMessageReplaced(
    List<Chat> source, {
    required String? channelId,
    required String? messageId,
    required Message replacement,
  }) {
    if (channelId == null || messageId == null) return source;
    return source.map((chat) {
      if (chat.id != channelId) return chat;
      final List<Message> messages = List.of(chat.messages ?? []);
      final int index = messages.indexWhere(
        (element) => element.id == messageId || element.localId == messageId,
      );
      if (index == -1) return chat;
      // `reminder` شخصي ولا يصل في إشعار التحديث، فتُحفظ القيمة المحلية —
      // وإلّا لاختفى الجرس عن رسالة عدّلها الطرف الآخر. و`copyWith` تفضّل
      // المُمرَّر، فتمرير القديم يعني الإبقاء عليه.
      messages[index] = replacement.copyWith(
        localId: messages[index].localId,
        reminder: messages[index].reminder,
      );
      return chat.copyWith(messages: messages);
    }).toList();
  }

  /// رسالة عدّلها الطرف الآخر ووصلنا بها إشعار `UpdatingMessageEvent`.
  ///
  /// صامت بلا إشعار مرئي — تماماً كإشعار الحذف: نستبدل النسخة المحفوظة بما
  /// أرسله الخادم، فيتغيّر النص وتظهر علامة التعديل عند المستقبِل.
  FutureOr<void> _onMessageUpdatedFromNotificationEvent(
    MessageUpdatedFromNotificationEvent event,
    Emitter<ChatState> emit,
  ) {
    final List<Chat> chats = _chatsWithMessageReplaced(
      state.chats,
      channelId: event.message.channelId,
      messageId: event.message.id,
      replacement: event.message,
    );
    final List<Chat> pinnedChats = _chatsWithMessageReplaced(
      state.pinnedChats,
      channelId: event.message.channelId,
      messageId: event.message.id,
      replacement: event.message,
    );

    emit(
      state.copyWith(
        chats: chats,
        pinnedChats: pinnedChats,
        newSortedChatsByDate: groupReceivedMessageOnDays(
          chats: [...chats, ...pinnedChats],
        ),
      ),
    );
  }

  /// تعديل نص رسالة نصية.
  ///
  /// بعكس الإرسال والحذف لا يوجد هنا عرض متفائل: النافذة تبقى مفتوحة وزرّها
  /// يعرض shimmer حتى يردّ الخادم، فلا معنى لتغيير النص في المحادثة ثم التراجع
  /// عنه أمام المستخدم. عند النجاح نستبدل الرسالة **بما أعاده الخادم** كاملاً،
  /// فتصل معها الحقول التي يضيفها (`updated_at`، `is_edited`) بلا عمل إضافي.
  ///
  /// المطابقة تتم بـ `id` و`localId` معاً: رسالة أُرسلت في هذه الجلسة تحمل
  /// معرّف الخادم في `id` ومعرّفها المحلي في `localId`، ولا يجوز أن يفلت
  /// استبدالها.
  FutureOr<void> _onUpdateMessageEvent(
    UpdateMessageEvent event,
    Emitter<ChatState> emit,
  ) async {
    emit(state.copyWith(updateMessageStatus: UpdateMessageStatus.loading));

    final response = await updateMessageUseCase(
      UpdateMessageParams(messageId: event.messageId, content: event.content),
    );

    response.fold(
      (l) {
        emit(state.copyWith(updateMessageStatus: UpdateMessageStatus.failure));
      },
      (r) {
        final List<Chat> chats = _chatsWithMessageReplaced(
          state.chats,
          channelId: event.channelId,
          messageId: event.messageId,
          replacement: r,
        );
        final List<Chat> pinnedChats = _chatsWithMessageReplaced(
          state.pinnedChats,
          channelId: event.channelId,
          messageId: event.messageId,
          replacement: r,
        );

        emit(
          state.copyWith(
            chats: chats,
            pinnedChats: pinnedChats,
            newSortedChatsByDate: groupReceivedMessageOnDays(
              chats: [...chats, ...pinnedChats],
            ),
            updateMessageStatus: UpdateMessageStatus.success,
          ),
        );
      },
    );
  }

  FutureOr<void> _onSendMessageEvent(
    SendMessageEvent event,
    Emitter<ChatState> emit,
  ) async {
    //todo waiting messages and not sent yet

    List<String> ids = List.of(state.currentMessage);
    List<Message> messages;
    bool fromPinned = false;
    List<Chat> pinnedChats = List.of(state.pinnedChats);
    List<Chat> chats = List.of(state.chats);
    String? parentMessageId;
    if (kDebugMode)
      if (kDebugMode)
        devLog(
          "DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD******///${chats[0].id}",
        );
    if (kDebugMode)
      if (kDebugMode)
        devLog(
          "DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD****////${event.channelId}",
        );

    //todo ---if-----
    //todo check if the channel exist and get the messages of this channel
    if (chats.any((e) => e.id == event.channelId)) {
      messages = List.of(
        chats.firstWhere((element) => element.id == event.channelId).messages ??
            [],
      );
    }
    //todo the same but from the pinned channels
    else {
      fromPinned = true;
      messages = List.of(
        pinnedChats
                .firstWhere((element) => element.id == event.channelId)
                .messages ??
            [],
      );
    }

    //todo just add the message to the waiting list and give it the local info like localParentMessageId
    if (!ids.contains(event.messageId)) {
      ids.add(event.messageId);

      //todo check if the message has a parentMessage an get it
      int index = messages.indexWhere(
        (element) =>
            element.localId == event.parentMessageId &&
            event.parentMessageId != null,
      );
      parentMessageId = event.parentMessageId;
      //
      if (index != -1) {
        parentMessageId = messages[index].id;
      }

      messages.insert(
        0,
        Message(
          channelId: event.channelId,
          id: event.messageId,
          localId: event.messageId,
          createdAt: DateTime.now(),
          receiverUserId: event.receiverUserId,
          messageContent: event.messageType == 'TextMessage'
              ? MessageContent(
                  messageId: event.messageId,
                  content: event.content,
                )
              : null,
          senderUserId: _prefsRepository.myChatId,
          messageType: MessageType(name: event.messageType),
          isForward: (event.isForward ?? false) ? 1 : 0,
          parentMessageId: parentMessageId,
          localParentMessageId: event.parentMessageId,
          authMessageStatus: MessageStatus(isDeleted: 0, deleteForAll: false),
          mediaMessageContent: event.messageType != 'TextMessage'
              ? [
                  MediaMessageContent(
                    filePath: event.mediaContent?[0]['file_path'],
                    titleMedium: event.mediaContent?[0]['titleMedium'],
                  ),
                ]
              : null,
          parentMessage: parentMessageId != null
              ? Message(
                  file: event.file,
                  senderUserId: index != -1
                      ? messages[index].senderUserId
                      : event.senderParentMessageId,
                  messageContent: MessageContent(
                    content: event.parentMessageContent,
                  ),
                )
              : null,
        ),
      );
      //todo insert the new message in the first of the list
    }

    if (event.messageType != 'TextMessage') {
      int index = messages.indexWhere(
        (element) =>
            element.localId == event.parentMessageId &&
            event.parentMessageId != null,
      );
      parentMessageId = event.parentMessageId;
      if (index != -1) {
        parentMessageId = messages[index].id;
      }
    }

    //todo remove the chat  and reinsert it in the first of the List<Chat>
    if (fromPinned) {
      pinnedChats = sortChats(pinnedChats, event.channelId, messages);
    } else {
      chats = sortChats(chats, event.channelId, messages);
    }

    //todo  createAnewChat  so if the condition true that's mean the message from the local
    emit(
      state.copyWith(
        sendMessageStatus: SendMessageStatus.loading,
        currentMessage: ids,
        createAnewChat: int.tryParse(event.channelId) == null,
        newSortedChatsByDate: groupReceivedMessageOnDays(
          chats: [...chats, ...pinnedChats],
        ),
        pinnedChats: pinnedChats,
        chats: chats,

        channelId: event.channelId,
      ),
    );

    final response = await sendMessageUseCase(
      SendMessageParams(
        content: event.content,
        orderChatParticipantId: state.chatOrderParticipantId,
        extraFields: event.extraFields,
        isForward: event.isForward,
        channelId: event.channelId,
        mediaContent: event.mediaContent,
        messageType: event.messageType,
        parentMessageId: parentMessageId,
        receiverUserId: event.receiverUserId,
      ),
    );
    response.fold(
      (l) {
        // فشل الإرسال: إن كان السبب انقطاع الشبكة تظهر نفس رسالة الانقطاع
        // التي يعرضها مراقب الشبكة. بلا `await` — المستخدم لا ينتظر تنبيهاً.
        showNoInternetMessageIfOffline();
        List<String> currentFailedMessage = List.of(state.currentFailedMessage);
        ids.remove(event.messageId);
        currentFailedMessage.add(event.messageId);
        emit(
          state.copyWith(
            sendMessageStatus: SendMessageStatus.failure,
            currentMessage: ids,
            currentFailedMessage: currentFailedMessage,
          ),
        );
      },
      (r) {
        if (currentOpenedChatId == event.channelId) {
          currentOpenedChatId = r.channel!.id;
        }

        ids.remove(event.messageId);

        List<Chat> pinnedChats = state.pinnedChats.map((e) {
          if (e.localId == event.channelId &&
              int.tryParse(event.channelId) == null) {
            return r.channel!.copyWith(
              localId: event.channelId,
              channelMembers: state.pinnedChats
                  .firstWhere((element) => element.id == event.channelId)
                  .channelMembers,
              messages: e.messages?.map((e) {
                if (e.localId == event.messageId) {
                  return r.copyWith(localId: e.localId);
                }
                return e;
              }).toList(),
            );
          } else if (e.id == event.channelId) {
            List<Message> messages = List.of(e.messages ?? []);
            int index = messages.indexWhere(
              (element) =>
                  (element.id == event.messageId ||
                  element.localId == event.messageId),
            );
            messages[index] = r.copyWith(
              file: event.file,
              localId: event.messageId,
            );

            return e.copyWith(messages: messages);
          }
          return e;
        }).toList();
        List<Chat> chats = state.chats.map((e) {
          if (e.localId == event.channelId &&
              int.tryParse(event.channelId) == null) {
            return r.channel!.copyWith(
              localId: event.channelId,
              channelMembers: state.chats
                  .firstWhere((element) => element.id == event.channelId)
                  .channelMembers,
              messages: e.messages?.map((e) {
                if (e.localId == event.messageId) {
                  return r.copyWith(localId: e.localId);
                }
                return e;
              }).toList(),
            );
          } else if (e.id == event.channelId) {
            List<Message> messages = List.of(e.messages ?? []);

            int index = messages.indexWhere(
              (element) => (element.localId == event.messageId),
            );

            messages[index] = r.copyWith(
              file: event.file,
              localId: event.messageId,
            );

            return e.copyWith(messages: messages);
          }
          return e;
        }).toList();

        if (event.file != null) {
          _prefsRepository.setAFilePathExist(
            event.mediaContent![0]['file_path'] + ' ' + event.file!.path,
            r.channel!.id!,
          );
        }
        emit(
          state.copyWith(
            chats: chats,
            createAnewChat: false,
            sendMessageStatus: SendMessageStatus.success,
            pinnedChats: pinnedChats,
            newSortedChatsByDate: groupReceivedMessageOnDays(
              chats: [...chats, ...pinnedChats],
            ),
            currentMessage: ids,
          ),
        );
        if (kDebugMode)
          if (kDebugMode)
            devLog(
              "222222222222222222222222ddddddddddddddddddddddddddddddddd${state.currentMessage}",
            );

        //  add(IncreaseFileImageVideoCounterEvent(r.messageType!.name!));
      },
    );
  }

  FutureOr<void> _onShareProductWithContactsOrChannelsEvent(
    ShareProductWithContactsOrChannelsEvent event,
    Emitter<ChatState> emit,
  ) async {
    //todo waiting messages and not sent yet
    final String messageId = const Uuid().v4();
    List<Chat> chats = List.of(state.chats);
    List<Chat> pinnedChats = List.of(state.pinnedChats);
    List<String> ids = List.of(state.currentMessage);
    Map<String, List<Message>> messagesPerChannel = {};
    Map<String, int?> receivers = {};

    // load messages of channels
    for (int i = 0; i < chats.length; i++) {
      if (event.channelIds.contains(chats[i].id)) {
        messagesPerChannel[chats[i].id!] = chats[i].messages ?? [];
        receivers[chats[i].id!] = chats[i].channelMembers!
            .firstWhere((member) => member.userId != _prefsRepository.myChatId)
            .userId;
      }
    }

    for (int i = 0; i < pinnedChats.length; i++) {
      if (event.channelIds.contains(pinnedChats[i].id)) {
        messagesPerChannel[pinnedChats[i].id!] = pinnedChats[i].messages ?? [];
        receivers[chats[i].id!] = chats[i].channelMembers!
            .firstWhere((member) => member.userId != _prefsRepository.myChatId)
            .userId;
      }
    }

    if (!ids.contains(messageId)) {
      ids.add(messageId);

      //todo insert the new message in the first of the list
      messagesPerChannel.forEach((key, value) {
        value.insert(
          0,
          Message(
            channelId: key,
            id: messageId,
            localId: messageId,
            createdAt: DateTime.now(),
            receiverUserId: receivers[key],
            messageContent: MessageContent(
              messageId: messageId,
              content: event.productImageUrl,
            ),
            senderUserId: _prefsRepository.myChatId,
            messageType: MessageType(name: 'SharedProductMessage'),
            isForward: 0,
            authMessageStatus: MessageStatus(isDeleted: 0, deleteForAll: false),
            // mediaMessageContent: event.messageType != 'TextMessage'
            //     ? [
            //   MediaMessageContent(
            //       filePath: event.mediaContent?[0]['file_path'],
            //       titleMedium: event.mediaContent?[0]['titleMedium'])
            // ]
            //     : null,
          ),
        );
      });
    }

    //todo remove the chat  and reinsert it in the first of the List<Chat>
    for (int i = 0; i < chats.length; i++) {
      if (event.channelIds.contains(chats[i].id)) {
        chats = sortChats(
          chats,
          chats[i].id,
          messagesPerChannel[chats[i].id!]!,
        );
      }
    }
    for (int i = 0; i < pinnedChats.length; i++) {
      if (event.channelIds.contains(pinnedChats[i].id)) {
        pinnedChats = sortChats(
          pinnedChats,
          pinnedChats[i].id,
          messagesPerChannel[pinnedChats[i].id!]!,
        );
      }
    }
    //todo  createAnewChat  so if the condition true that's mean the message from the local
    emit(
      state.copyWith(
        sendMessageStatus: SendMessageStatus.loading,
        currentMessage: ids,
        //createAnewChat: int.tryParse(event.channelId) == null,
        newSortedChatsByDate: groupReceivedMessageOnDays(
          chats: [...chats, ...pinnedChats],
        ),
        chats: chats,
        pinnedChats: pinnedChats,
        // channelId: event.channelId
      ),
    );
    List<int?> receiverIds = [];
    receivers.forEach((key, value) {
      //if(int.tryParse(key) == null){
      receiverIds.add(value);
      //}
    });
    final response = await shareProductWithContactsOrChannelsUsecase(
      ShareProductWithContactsOrChannelsParams(
        //channelIds: [], // event.channelIds,
        receiverIds: receiverIds,
        productId: event.productId,
        productDescription: event.productDescription,
        productImageUrl: event.productImageUrl,
        productName: event.productName,
        productSlug: event.productSlug,
        productImageWidth: event.originalImageWidth,
        productImageHeight: event.originalImageHeight,
      ),
    );
    response.fold(
      (l) {
        showNoInternetMessageIfOffline();
        List<String> currentFailedMessage = List.of(state.currentFailedMessage);
        ids.remove(messageId);
        currentFailedMessage.add(messageId);
        emit(
          state.copyWith(
            sendMessageStatus: SendMessageStatus.failure,
            currentMessage: ids,
            currentFailedMessage: currentFailedMessage,
          ),
        );
      },
      (r) {
        GetIt.I<HomeBloc>().add(
          IncreaseCountShareOfProductEvent(
            productId: event.productId,
            socialMediaName: "Share_in_chat",
            product: event.product,
          ),
        );
        ids.remove(messageId);
        pinnedChats = state.pinnedChats.map((e) {
          if (event.channelIds.contains(e.localId) &&
              int.tryParse(e.localId!) == null) {
            return r.channel!.copyWith(
              localId: e.localId,
              channelMembers: state.pinnedChats
                  .firstWhere((element) => element.id == e.localId)
                  .channelMembers,
              messages: e.messages?.map((e) {
                if (e.localId == messageId) {
                  return r.copyWith(localId: e.localId);
                }
                return e;
              }).toList(),
            );
          } else if (event.channelIds.contains(e.id)) {
            List<Message> messages = List.of(e.messages ?? []);
            int index = messages.indexWhere(
              (element) =>
                  (element.id == messageId || element.localId == messageId),
            );
            messages[index] = r.copyWith(localId: messageId);

            return e.copyWith(messages: messages);
          }
          return e;
        }).toList();
        chats = state.chats.map((e) {
          if (event.channelIds.contains(e.localId) &&
              int.tryParse(e.localId!) == null) {
            return r.channel!.copyWith(
              localId: e.localId,
              channelMembers: state.pinnedChats
                  .firstWhere((element) => element.id == e.localId)
                  .channelMembers,
              messages: e.messages?.map((e) {
                if (e.localId == messageId) {
                  return r.copyWith(localId: e.localId);
                }
                return e;
              }).toList(),
            );
          } else if (event.channelIds.contains(e.id)) {
            List<Message> messages = List.of(e.messages ?? []);
            int index = messages.indexWhere(
              (element) =>
                  (element.id == messageId || element.localId == messageId),
            );
            messages[index] = r.copyWith(localId: messageId);

            return e.copyWith(messages: messages);
          }
          return e;
        }).toList();
        emit(
          state.copyWith(
            chats: chats,
            createAnewChat: false,
            pinnedChats: pinnedChats,
            sendMessageStatus: SendMessageStatus.success,
            newSortedChatsByDate: groupReceivedMessageOnDays(
              chats: [...chats, ...pinnedChats],
            ),
            currentMessage: ids,
          ),
        );
      },
    );
  }

  /// يضيف جهةً واحدة ثم يُحدِّث القائمة.
  ///
  /// بطرف `save_contacts` نفسه — فهو يقبل قائمةً أيّاً كان طولها — وبشكل
  /// الخريطة نفسه الذي تُرسله مزامنةُ الدفتر: `mobile_phone` و`name`. ثم
  /// [GetContactsEvent] لتظهر الجهة في النافذة من غير أن يُغلقها المستخدم.
  FutureOr<void> _onAddContactEvent(
    AddContactEvent event,
    Emitter<ChatState> emit,
  ) async {
    final String name = event.name.trim();
    // رقمٌ بصيغة الخادم: أرقامٌ و«+» البادئة وحدها، كما يُرسل دفترُ الهاتف.
    String phone = event.phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (phone.startsWith('00')) phone = '+${phone.substring(2)}';
    if (phone.isEmpty) {
      devLog('AddContactEvent: رقمٌ فارغ بعد التنظيف — لا طلب');
      return;
    }

    devLog('AddContactEvent → save_contacts  name="$name"  phone=$phone');
    emit(state.copyWith(saveContactsStatus: SaveContactsStatus.loading));
    final response = await saveContactsUseCase(
      SaveContactsParams(
        contacts: [
          {'mobile_phone': phone, 'name': name},
        ],
      ),
    );
    response.fold(
      (l) {
        devLog('AddContactEvent ✗ ${l.statusCode} ${l.message}');
        emit(state.copyWith(saveContactsStatus: SaveContactsStatus.failure));
      },
      (r) {
        devLog('AddContactEvent ✓ — طلبُ GetContactsEvent لتحديث القائمة');
        emit(state.copyWith(saveContactsStatus: SaveContactsStatus.success));
        add(const GetContactsEvent());
      },
    );
  }

  FutureOr<void> _onSaveContactsEvent(
    SaveContactsEvent event,
    Emitter<ChatState> emit,
  ) async {
    /*   if (apisMustNotToRequest.contains('SaveContactsEvent')) {
      return;
    }
    apisMustNotToRequest.add('SaveContactsEvent');*/
    emit(state.copyWith(saveContactsStatus: SaveContactsStatus.loading));

    List<Map<String, dynamic>> contacts =
        await HelperFunctions.getContactsFromDevice();

    final response = await saveContactsUseCase(
      SaveContactsParams(contacts: contacts),
    );
    response.fold(
      (l) {
        if (ErrorManager.shouldRetry('SaveContactsEvent', l.statusCode)) {
          add(const SaveContactsEvent());
          ErrorManager.incrementRetry('SaveContactsEvent');
        }
        apisMustNotToRequest.remove('SaveContactsEvent');
        emit(state.copyWith(saveContactsStatus: SaveContactsStatus.failure));
      },
      (r) {
        ErrorManager.resetRetry('SaveContactsEvent');
        emit(state.copyWith(saveContactsStatus: SaveContactsStatus.success));
        getContactsAfterSavingItAndGettingChannels();
      },
    );
  }

  FutureOr<void> _onGetChatsEvent(
    GetChatsEvent event,
    Emitter<ChatState> emit,
  ) async {
    if (kDebugMode)
      if (kDebugMode)
        devLog(
          "HHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHH8${state.getChatsStatus}${(_prefsRepository.chatToken?.length ?? 0) < 10}${event.getWithPagination ?? false}888",
        );
    if (state.getChatsStatus == GetChatsStatus.loading ||
        (_prefsRepository.chatToken?.length ?? 0) < 10 ||
        ((event.getWithPagination ?? false) && (state.getAllChat ?? false))) {
      // وجلبٌ لا يجوز إسقاطه يُعاد بعد الجاري — انظر [GetChatsEvent.forced].
      // فالردُّ الجاري قد يكون انطلق **قبل** التبدّل فلا يحمله.
      if (event.forced && state.getChatsStatus == GetChatsStatus.loading) {
        _refreshAgainWhenDone = true;
      }
      return;
    }
    if (kDebugMode)
      if (kDebugMode)
        devLog(
          "HHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHH822",
        );
    emit(
      state.copyWith(
        getChatsStatus: GetChatsStatus.loading,
        chatOrderParticipantId: "",
        firstRequestForGetChats: !(event.getWithPagination ?? false),
      ),
    );
    final response = await getMyChatsUseCase(
      GetMyChatsParams(
        limit: event.limit,
        messagesLimit: event.messagesLimit,
        timeStamp: !(event.getWithPagination ?? false)
            ? null
            : state.chats.isNotEmpty
            ? state.chats[state.chats.length - 1].updatedAt
            : state.pinnedChats.isNotEmpty
            ? state.chats[state.chats.length - 1].updatedAt
            : null,
      ),
    );
    response.fold(
      (l) {
        emit(state.copyWith(getChatsStatus: GetChatsStatus.failure));
        // الجلبُ المؤجَّل يُعاد هنا أيضاً: فشلُ هذا الطلب لا يُسقط خبراً
        // ينتظره — انظر [GetChatsEvent.forced].
        if (_resumePendingRefresh()) return;
        if (ErrorManager.shouldRetry('GetChatsEvent', l.statusCode)) {
          add(const GetChatsEvent(limit: 10));
          ErrorManager.incrementRetry('GetChatsEvent');
        }
      },
      (r) {
        try {
          if (kDebugMode)
            if (kDebugMode)
              devLog(
                "HHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHH866622${state.sendMessageStatus}${state.receiveMessageStatus}",
              );
          // ويُهمَل الردُّ كلُّه إن كانت رسالةٌ تُرسَل أو تَرِد — كي لا يُكتب
          // فوق قائمةٍ تتحرّك. وهذا لا يصحّ لجلبٍ **مطلوبٍ لخبرٍ بعينه**:
          // تبدّلُ عضويّة قناةٍ (حظرٌ أو فكُّه) لا يأتي مرّتين، فإهمالُ ردّه
          // يُبقي حقلَ الكتابة مفتوحاً أمام من حظرك.
          if (!event.forced &&
              (state.sendMessageStatus == SendMessageStatus.loading ||
                  state.receiveMessageStatus == ReceiveMessageStatus.loading)) {
            emit(state.copyWith(getChatsStatus: GetChatsStatus.success));
            // **والمؤجَّلُ يُعاد من هنا أيضاً.**
            //
            // فجلبٌ عاديٌّ يخرج من هذا الباب، وكان المؤجَّلُ يُفحص في آخر
            // الدالّة وحدَها — فيضيع. وهذا أرجحُ ما يقع داخل محادثةٍ مفتوحة:
            // رسالةٌ تُرسَل أو تَرِد، فيخرج الجلبُ الجاري من هنا، ويبقى خبرُ
            // الحظر منتظراً أوّلَ تحديثٍ تالٍ — فلا يتبدّل حقلُ الكتابة
            // لحظةَ الإشعار.
            _resumePendingRefresh();
            return;
          }
          if (kDebugMode)
            if (kDebugMode)
              devLog(
                "HHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHH82772",
              );
          enableRequestGetChats = false;
          /* if (r.data!.missedFcmToken) {
            GetIt.I<AuthBloc>().add(StoreFcmTokenEvent(
                userId: _prefsRepository.myChatId!,
                serverName: ServerName.chat,
                fcmToken: NotificationProcess.myFcmToken!));
          }*/

          ErrorManager.resetRetry('GetChatsEvent');
          // هذا الردّ يحمل غير المؤرشفة وحدها (الخادم يستثنيها)، فهذا عددٌ
          // **جزئي**. يكمله `GetArchivedChatsEvent` أدناه بإعادة الحساب على
          // القوائم بعد دمج المؤرشفة — فالمؤرشفة تُحتسب في غير المقروء مثل أي
          // محادثة، وتظهر على أيقونة الدردشة في الصفحة الرئيسية.
          // List<Chat> newChats = List.of(state.chats.isEmpty
          //     ? r.data!.chats!
          //     : MergeOldMessageWithNew(
          //         newChats: r.data!.chats!, previousChats: state.chats));
          // List<Chat> newPinnedChats = List.of(state.pinnedChats.isEmpty
          //     ? r.data!.pinnedChats!
          //     : MergeOldMessageWithNew(
          //         newChats: r.data!.pinnedChats!,
          //         previousChats: state.pinnedChats));
          List<Chat> newChats = [];
          List<Chat> newPinnedChats = [];
          if (event.getWithPagination ?? false) {
            newChats = mergeChatsFromPagination(
              newChats: List.of(r.data?.chats ?? []),
              previousChats: List.of(state.chats),
            );
            newPinnedChats = mergeChatsFromPagination(
              newChats: List.of(r.data?.pinnedChats ?? []),
              previousChats: List.of(state.pinnedChats),
            );
          } else {
            newChats = List.of(r.data?.chats ?? []);
            newChats.addAll(
              List.of(
                (state.chats
                    .where((element) => element.isPrivate ?? false)
                    .toList()),
              ),
            );
            // والمؤرشفة كذلك — بنفس منطق `isPrivate` أعلاه.
            //
            // هذا الردّ يستثنيها (الخادم يفلترها)، فاستبدال القائمة به كان
            // يمحوها من الحالة: يختفي صفّ «المؤرشفة» عند كل عودة إلى الشاشة،
            // ثم يعود بعد ثانية حين يردّ `GetArchivedChatsEvent`. الإبقاء
            // عليها هنا يزيل الوميض، ويجعل الطلب الثاني **تحديثاً** لا
            // **إحياءً**.
            final Set<String?> incomingIds = newChats.map((e) => e.id).toSet();
            newChats.addAll(
              state.chats.where(
                (element) =>
                    element.isArchivedForMe(_prefsRepository.myChatId) &&
                    !incomingIds.contains(element.id),
              ),
            );
            newPinnedChats = List.of(r.data?.pinnedChats ?? []);
          }

          // ما نعرفه محلّيّاً عن غير المقروء يبقى، وترتيبُ القائمة ترتيبُنا.
          //
          // انظر [keepLocalUnread] و[newestFirst]: الأوّلُ يمنع التحديثَ من
          // تصفير عدّادٍ لم يُقرأ، والثاني يُبقي مَن وصلته رسالةٌ في الرأس.
          final List<Chat> knownBefore = <Chat>[
            ...state.chats,
            ...state.pinnedChats,
          ];
          newChats = newestFirst(keepLocalUnread(newChats, knownBefore));
          newPinnedChats = newestFirst(
            keepLocalUnread(newPinnedChats, knownBefore),
          );

          emit(
            state.copyWith(
              getChatsStatus: GetChatsStatus.success,
              chatToNavigateFromTerminated: event.chatToNavigateFromTerminated,
              senderInfo: event.senderInfo,
              chats: newChats,
              getAllChat:
                  (event.getWithPagination ?? false) &&
                  ((r.data?.chats?.length ?? 0) < 10 &&
                      (r.data?.pinnedChats?.length ?? 0) < 10),
              pinnedChats: newPinnedChats,
              newSortedChatsByDate: groupReceivedMessageOnDays(
                chats: [...newChats, ...newPinnedChats],
              ),
              unReadMessagesFromAllChats: unreadChatsCount(
                newChats,
                newPinnedChats,
              ),
            ),
          );
          if (kDebugMode)
            if (kDebugMode)
              devLog(
                "FFFFFFFFFFFFFFFFFFFFFFFFFFFFF/////////****${state.getAllChat}",
              );
        } catch (e, st) {
          devLog(e);
          devLog(st);
        }
        // المؤرشفة تأتي بطلب ثانٍ لأن هذا الردّ لا يحويها. بلا هذا تختفي من
        // الحالة بعد أوّل تحديث، فتنكسر أي رسالة تصل إليها ويبقى عدّاد
        // «المؤرشفة» صفراً وإن وُجدت.
        add(const GetArchivedChatsEvent());
        // وجلبٌ وصل والجلبُ مشغولٌ يُعاد الآن — انظر [GetChatsEvent.forced].
        _resumePendingRefresh();
        getContactsAfterSavingItAndGettingChannels();
      },
    );
  }

  FutureOr<void> _onGetContactsEvent(
    GetContactsEvent event,
    Emitter<ChatState> emit,
  ) async {
    /*  if (apisMustNotToRequest.contains('GetContactsEvent')) return;
    apisMustNotToRequest.add('GetContactsEvent');*/
    emit(state.copyWith(getContactsStatus: GetContactsStatus.loading));
    final response = await getContactsUseCase(NoParams());
    response.fold(
      (l) {
        // apisMustNotToRequest.remove('GetContactsEvent');

        if (ErrorManager.shouldRetry('GetContactsEvent', l.statusCode)) {
          add(const GetContactsEvent());
          ErrorManager.incrementRetry('GetContactsEvent');
        }
        emit(state.copyWith(getContactsStatus: GetContactsStatus.failure));
      },
      (r) {
        //   apisMustNotToRequest.add('GetContactsEvent');
        ErrorManager.resetRetry('GetContactsEvent');
        List<Chat> newChats = List.of(state.chats);
        bool changed = false;
        List<Chat> chats = List.of(state.chats);
        chats.addAll(state.pinnedChats);
        //        debugPrint('long : ${r.contacts?.length}');
        for (int i = 0; i < (r.contacts?.length ?? 0); i++) {
          Contact contact = r.contacts![i];
          if (contact.contactUserId == null) {
            break;
          }
          int index = chats.indexWhere(
            (element) =>
                element.channelMembers
                    ?.firstWhere(
                      (element) => element.userId == contact.contactUserId,
                      orElse: () => ChannelMember(userId: -1),
                    )
                    .userId !=
                -1,
          );
          debugPrint('index : $index');
          if (index == -1) {
            debugPrint('new chat');
            changed = true;
            String uuid = const Uuid().v4();
            newChats.insert(
              0,
              Chat(
                id: uuid,
                localId: uuid,
                messages: [],
                channelName: contact.name,
                channelMembers: [
                  ChannelMember(
                    userId: contact.contactUserId,
                    user: User(id: contact.contactUserId, name: contact.name),
                  ),
                  ChannelMember(
                    userId: _prefsRepository.myChatId,
                    user: User(
                      id: _prefsRepository.myChatId,
                      name: _prefsRepository.myChatName,
                    ),
                  ),
                ],
              ),
            );
          }
        }
        emit(
          state.copyWith(
            chats: changed ? newChats : state.chats,
            newSortedChatsByDate: groupReceivedMessageOnDays(
              chats: [
                ...(changed ? newChats : state.chats),
                ...state.pinnedChats,
              ],
            ),
            getContactsStatus: GetContactsStatus.success,
            contacts: r.contacts,
          ),
        );
      },
    );
  }

  FutureOr<void> _onGetOrderRecipientIdEvent(
    GetOrderRecipientIdEvent event,
    Emitter<ChatState> emit,
  ) async {
    if (event.changeStatusToInit) {
      emit(
        state.copyWith(
          getOrderRecipientIdStatus: GetOrderRecipientIdStatus.init,
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        getOrderRecipientIdStatus: GetOrderRecipientIdStatus.loading,
      ),
    );
    final response = await getOrderRecipientIdUseCase(
      GetOrderRecipientIdParams(
        orderId: event.orderId,
        originalUserId: event.originalUserId,
        parentOrderId: event.parentOrderId,
      ),
    );
    response.fold(
      (l) {
        if (ErrorManager.shouldRetry(
          'GetOrderRecipientIdEvent',
          l.statusCode,
        )) {
          add(
            GetOrderRecipientIdEvent(
              orderId: event.orderId,
              originalUserId: event.originalUserId,
              parentOrderId: event.parentOrderId,
            ),
          );
          ErrorManager.incrementRetry('GetOrderRecipientIdEvent');
        }
        emit(
          state.copyWith(
            getOrderRecipientIdStatus: GetOrderRecipientIdStatus.failure,
          ),
        );
      },
      (r) {
        ErrorManager.resetRetry('GetOrderRecipientIdEvent');
        List<Chat> newChats = state.chats;
        newChats.removeWhere((element) => (element.isPrivate ?? false));

        //bool changed = false;
        /*  List<Chat> chats = List.of(state.chats);
        chats.addAll(state.pinnedChats);
//        debugPrint('long : ${r.contacts?.length}');

        int index = chats.indexWhere((element) =>
            element.channelMembers
                ?.firstWhere(
                    (element) =>
                        element.userId == r.data?.recipient?.id.toString(),
                    orElse: () => ChannelMember(userId: -1))
                .userId !=
            -1);
        debugPrint('index : $index');*/
        // if (index == -1) {
        //   debugPrint('new chat');
        //  changed = true;
        String uuid = const Uuid().v4();
        newChats.insert(
          0,
          r.data?.chat != null
              ? r.data!.chat!.copyWith(isPrivate: true)
              : Chat(
                  isPrivate: true,
                  id: uuid,
                  localId: uuid,
                  messages: [],
                  channelName: "recipient",
                  channelMembers: [
                    ChannelMember(
                      userId: r.data?.recipient?.id,
                      user: User(id: r.data?.recipient?.id, name: "recipient"),
                    ),
                    ChannelMember(
                      userId: _prefsRepository.myChatId,
                      user: User(
                        id: _prefsRepository.myChatId,
                        name: _prefsRepository.myChatName,
                      ),
                    ),
                  ],
                ),
        );
        //}

        emit(
          state.copyWith(
            recipientUserId: r.data?.recipient?.id.toString(),
            chatOrderParticipantId: r.data?.chatParticipant?.id.toString(),
            chats: newChats, // changed ? newChats : state.chats,
            newSortedChatsByDate: groupReceivedMessageOnDays(
              chats: [
                ...( /*changed ?*/ newChats /*: state.chats*/ ),
                ...state.pinnedChats,
              ],
            ),
            getOrderRecipientIdStatus: GetOrderRecipientIdStatus.success,
          ),
        );
      },
    );
  }

  /// الحدّ الأعلى لحجم مرفق الدردشة على نقطة النهاية المُقيَّدة
  /// `POST /gated/chat/upload_file` — الخادم يردّ بـ 413 لما يتجاوزه.
  static const int _chatAttachmentMaxBytes = 25 * 1024 * 1024;

  FutureOr<void> _onUploadFileEvent(
    UploadFileEvent event,
    Emitter<ChatState> emit,
  ) async {
    // فحص الحجم قبل أي عمل: نقطة الاختناق الوحيدة التي تمرّ بها كل مرفقات
    // الدردشة (صورة، فيديو، صوت، مستند) مهما كان مصدر الاختيار.
    // بدونه تُبنى رسالة مؤقّتة ثم يفشل الرفع بـ 413 بلا سبب مفهوم للمستخدم.
    final int fileSize = await event.file.length();
    if (fileSize > _chatAttachmentMaxBytes) {
      showMessage(LocaleKeys.chat_attachment_size_limit.tr(), hasError: true);
      return;
    }

    List<String> ids = List.of(state.currentMessage);
    ids.add(event.messageId);
    List<Message> messages;
    String? parentMessageId;
    bool fromPinned = false;
    if (state.chats.any((e) => e.id == event.channelId)) {
      messages = List.of(
        state.chats
                .firstWhere((element) => element.id == event.channelId)
                .messages ??
            [],
      );
    } else {
      fromPinned = true;
      messages = List.of(
        state.pinnedChats
                .firstWhere((element) => element.id == event.channelId)
                .messages ??
            [],
      );
    }
    int index = messages.indexWhere(
      (element) =>
          element.localId == event.parentMessageId &&
          event.parentMessageId != null,
    );
    //    debugPrint('index $index');
    parentMessageId = event.parentMessageId;
    if (index != -1) {
      debugPrint(messages[index].id);
      parentMessageId = messages[index].id;
    }
    messages.insert(
      0,
      Message(
        channelId: event.channelId,
        id: event.messageId,
        localId: event.messageId,
        file: event.file,
        createdAt: DateTime.now(),
        receiverUserId: event.receiverUserId,
        senderUserId: _prefsRepository.myChatId,
        messageType: MessageType(name: event.messageType),
        isForward: (event.isForward ?? false) ? 1 : 0,
        parentMessageId: parentMessageId,
        authMessageStatus: MessageStatus(isDeleted: 0, deleteForAll: false),
        parentMessage: parentMessageId != null
            ? Message(
                file: event.file,
                senderUserId: index != -1
                    ? messages[index].senderUserId
                    : event.senderParentMessageId,
                messageContent: MessageContent(
                  content: event.parentMessageContent,
                ),
              )
            : null,
      ),
    );

    List<Chat> chats;
    if (fromPinned) {
      chats = sortChats(state.pinnedChats, event.channelId, messages);
    } else {
      chats = sortChats(state.chats, event.channelId, messages);
    }

    emit(
      state.copyWith(
        sendMessageStatus: SendMessageStatus.loading,
        currentMessage: ids,
        newSortedChatsByDate: groupReceivedMessageOnDays(
          chats: [...chats, ...(fromPinned ? state.chats : state.pinnedChats)],
        ),

        channelId: event.channelId,
        pinnedChats: fromPinned ? chats : state.pinnedChats,
        chats: fromPinned ? state.chats : chats,
      ),
    );
    // تنبيه: شكل الاستجابة هنا مقترن بقراءتها في fold أدناه
    // (imageWidth/imageHeight/file_path). عند إعادة تفعيل Cloudinary يجب
    // تعديل الموضعين معاً — فصلهما كان يقرأ r.width من
    // UploadFileResponseModel فيرمي NoSuchMethodError وقت التشغيل،
    // و'response' ضمنياً dynamic فلا يمنعه المترجم.
    final response;
    /* if (event.useCloudinaryToUpload) {
      response = await uploadFileCloudinaryUseCase(
        UploadFileCloudinaryParams(
          file: event.file,
          usingSendProgressFunction: false,
          usingOnUploadingFinishedFunction: false,
        ),
      );
    } else {*/
    response = await uploadFileUseCase(
      UploadFileParams(event.file, event.filePath),
    );
    // }
    response.fold(
      (l) {
        showNoInternetMessageIfOffline();
        List<String> currentFailedMessage = List.of(state.currentFailedMessage);
        List<String> currentFailedMediaMessage = List.of(
          state.currentFailedMediaMessage,
        );
        ids.remove(event.messageId);
        currentFailedMessage.add(event.messageId);
        currentFailedMediaMessage.add(event.messageId);
        emit(
          state.copyWith(
            sendMessageStatus: SendMessageStatus.failure,
            currentFailedMessage: currentFailedMessage,
            currentFailedMediaMessage: currentFailedMediaMessage,
          ),
        );
      },
      (r) {
        add(
          SendMessageEvent(
            isMedia: true,
            messageId: event.messageId,
            extraFields: event.extraFields,
            isForward: event.isForward,
            channelId: event.channelId,
            senderParentMessageId: event.senderParentMessageId,
            file: event.file,
            parentMessageContent: event.parentMessageContent,
            mediaContent: [
              {
                'file_path': r.data!.filePath!,
                'file_name': event.fileName,
                'titleMedium': 'test image',
              },
            ],
            messageType: event.messageType,
            parentMessageId: event.parentMessageId,
            receiverUserId: event.receiverUserId,
          ),
        );
      },
    );
  }

  FutureOr<void> _onAddDurationToMessageCallEvent(
    AddDurationToMessageCallEvent event,
    Emitter<ChatState> emit,
  ) async {
    emit(state.copyWith(receiveMessageStatus: ReceiveMessageStatus.loading));
    try {
      List<Message> messages = [];
      bool fromPinned = false;
      List<Chat> chats;
      if (state.chats.any((e) => e.id == event.channelId)) {
        chats = List.of(state.chats);
      } else {
        fromPinned = true;
        chats = List.of(state.pinnedChats);
      }
      Chat chat = chats.firstWhere(
        (element) => element.id == event.channelId,
        orElse: () => Chat(id: '-1'),
      );

      chats.removeWhere((element) => element.id == chat.id);
      chats.insert(0, chat);
      messages = List.of(chat.messages ?? []);
      Message message = messages.firstWhere(
        (element) => element.id == event.messageId,
        orElse: () => Message(id: '-1'),
      );
      message = message.copyWith(durationInSeconds: event.duration);
      int index = messages.indexWhere((element) => element.id == message.id);
      if (index != -1) {
        messages.removeAt(index);
        messages.insert(index, message);
      }

      chats[0] = chats[0].copyWith(messages: messages);
      emit(
        state.copyWith(
          receiveMessageStatus: ReceiveMessageStatus.success,
          newSortedChatsByDate: groupReceivedMessageOnDays(
            chats: [
              ...chats,
              ...(fromPinned ? state.chats : state.pinnedChats),
            ],
          ),
          currentChannelReceivedMessage: chat.localId ?? chat.id,
          channelId: event.channelId,
          chats: fromPinned ? state.chats : chats,
          pinnedChats: !fromPinned ? state.pinnedChats : chats,
        ),
      );
      // add(IncreaseFileImageVideoCounterEvent(event.message.messageType!.name!));
    } catch (e) {
      emit(state.copyWith(receiveMessageStatus: ReceiveMessageStatus.failure));
    }
  }

  FutureOr<void> _onReceiveMessageEvent(
    ReceiveMessageEvent event,
    Emitter<ChatState> emit,
  ) async {
    if (kDebugMode)
      if (kDebugMode)
        devLog(
          '_onReceiveMessageEvent_onReceiveMessageEvent${event.prevMessageId}  ${event.message.id}',
        );

    emit(state.copyWith(receiveMessageStatus: ReceiveMessageStatus.loading));
    try {
      List<Message> messages = [];
      bool fromPinned = false;
      List<Chat> chats;
      final String? channelId = event.message.channelId;
      final bool inChats = state.chats.any((e) => e.id == channelId);
      final bool inPinned = state.pinnedChats.any((e) => e.id == channelId);

      // ── رسالةٌ من محادثةٍ ليست في القائمتين ────────────────────────────
      //
      // وهي أوّلُ رسالةٍ من محادثةٍ جديدة. وكان يُصطنع لها
      // `Chat(id: '-1')`، فتُدسُّ في **المثبَّتة** — لأنّ الشرط أدناه يقع في
      // فرع `else` — بعدّادٍ = 1. فيرتفع عدّادُ أيقونة الدردشة ولا محادثةَ
      // حقيقيّةً تحته.
      //
      // ثمّ يُستبدل `pinnedChats` كاملاً مع أوّل `GetChatsEvent` — وذاك ما
      // يقع لحظةَ فتح قائمة المحادثات — فتزول الوهميّةُ ويزول الرقمُ معها،
      // كأنّ المحادثةَ قُرئت وما فُتحت.
      //
      // فتُطلب القائمةُ بدلَ الاصطناع: تصل المحادثةُ الحقيقيّةُ بعدّادها من
      // الخادم، فيصير الرقمُ مسنوداً إلى محادثةٍ تُفتح وتُقرأ — ولا ينقص إلّا
      // بطلب `watched` لها.
      if (!inChats && !inPinned) {
        add(const GetChatsEvent(limit: 10));
        emit(
          state.copyWith(receiveMessageStatus: ReceiveMessageStatus.success),
        );
        return;
      }

      if (inChats) {
        chats = List.of(state.chats);
      } else {
        fromPinned = true;
        chats = List.of(state.pinnedChats);
      }
      // وهي موجودةٌ قطعاً بعد الفحص أعلاه، فلا حاجة إلى بديلٍ مُصطنَع.
      Chat chat = chats.firstWhere((element) => element.id == channelId);
      if (chat.messages?.any((element) => element.id == event.message.id) ??
          false) {
        return;
      }
      chats.removeWhere((element) => element.id == chat.id);
      chats.insert(
        0,
        chat.copyWith(
          isPrivate: event.isPrivate,
          totalUnreadMessageCount: event.increaseUnReadMessages
              ? ((chat.totalUnreadMessageCount ?? 0) +
                    (event.message.senderUserId! != _prefsRepository.myChatId
                        ? 1
                        : 0))
              : chat.totalUnreadMessageCount,
        ),
      );
      messages = List.of(chat.messages ?? []);
      messages.insert(0, event.message);
      int index = messages.indexWhere(
        (element) => element.id == event.prevMessageId,
      );
      chats[0] = chats[0].copyWith(messages: messages);
      final List<Chat> nextChats = fromPinned ? state.chats : chats;
      final List<Chat> nextPinned = !fromPinned ? state.pinnedChats : chats;
      emit(
        state.copyWith(
          receiveMessageStatus: ReceiveMessageStatus.success,
          // عدّاد المحادثات: الرسالة الثانية من نفس المحادثة لا تزيده، لأن
          // عدّادها الخاص ارتفع أعلاه وهي محسوبةٌ أصلاً.
          unReadMessagesFromAllChats: unreadChatsCount(nextChats, nextPinned),
          newSortedChatsByDate: groupReceivedMessageOnDays(
            chats: [
              ...chats,
              ...(fromPinned ? state.chats : state.pinnedChats),
            ],
          ),
          currentChannelReceivedMessage: chat.localId ?? chat.id,
          channelId: event.message.channelId,
          chats: nextChats,
          pinnedChats: nextPinned,
        ),
      );
      // add(IncreaseFileImageVideoCounterEvent(event.message.messageType!.name!));

      if (index == -1 && event.prevMessageId != null) {
        if (kDebugMode)
          if (kDebugMode)
            devLog(
              'get all messages between ${event.prevMessageId} and ${event.message.id}',
            );
        add(
          GetAllMessagesBetweenEvent(
            firstMessageId: event.prevMessageId!,
            secondMessageId: event.message.id.toString(),
            scrollToParentMessage: false,
            channelId: event.message.channelId.toString(),
          ),
        );
      }
    } catch (e) {
      emit(state.copyWith(receiveMessageStatus: ReceiveMessageStatus.failure));
    }
  }

  FutureOr<void> _onReceiveMissCallEvent(
    ReceiveMissCallEvent event,
    Emitter<ChatState> emit,
  ) async {
    bool fromPinned = false;
    List<Chat> chats;
    final bool inChats = state.chats.any((e) => e.id == event.channelId);
    final bool inPinned = state.pinnedChats.any((e) => e.id == event.channelId);

    // مكالمةٌ فائتةٌ من محادثةٍ ليست في القائمتين — النسخةُ الثانية من
    // المحادثة المُصطنَعة في [_onReceiveMessageEvent]، وأثرُها هو هو: عدّادٌ
    // يرتفع بلا محادثةٍ تحته، ثمّ يزول مع أوّل جلبٍ للقائمة.
    if (!inChats && !inPinned) {
      add(const GetChatsEvent(limit: 10));
      return;
    }

    if (inChats) {
      chats = List.of(state.chats);
    } else {
      fromPinned = true;
      chats = List.of(state.pinnedChats);
    }
    Chat chat = chats.firstWhere((element) => element.id == event.channelId);

    chats.removeWhere((element) => element.id == chat.id);
    chats.insert(
      0,
      chat.copyWith(
        totalUnreadMessageCount: event.increaseUnReadMessages
            ? ((chat.totalUnreadMessageCount ?? 0) + 1)
            : chat.totalUnreadMessageCount,
      ),
    );

    final List<Chat> nextChats = fromPinned ? state.chats : chats;
    final List<Chat> nextPinned = !fromPinned ? state.pinnedChats : chats;
    emit(
      state.copyWith(
        unReadMessagesFromAllChats: unreadChatsCount(nextChats, nextPinned),
        newSortedChatsByDate: groupReceivedMessageOnDays(
          chats: [...chats, ...(fromPinned ? state.chats : state.pinnedChats)],
        ),
        currentChannelReceivedMessage: chat.localId ?? chat.id,
        channelId: event.channelId,
        chats: nextChats,
        pinnedChats: nextPinned,
      ),
    );
  }

  FutureOr<void> _onReadAllMessagesEvent(
    ReadAllMessagesEvent event,
    Emitter<ChatState> emit,
  ) async {
    String? id;

    try {
      id = [...state.chats, ...state.pinnedChats]
          .firstWhere(
            (element) =>
                element.localId == event.channelId ||
                element.id == event.channelId,
          )
          .id
          .toString();
    } catch (e) {
      devLog('chat_bloc.dart: ignored error', e);
    }
    if (int.tryParse(id ?? "") == null) return;
    emit(state.copyWith(readMessagesStatus: ResetReadMessagesStatus.loading));
    final response = await readAllMessagesUseCase(
      ReadAllMessagesParams(channelId: id ?? ""),
    );
    response.fold(
      (l) {
        //  showMessage('This Channel was deleted',
        //     hasError: true, showInRelease: true);
        if (ErrorManager.shouldRetry('ReadAllMessagesEvent', l.statusCode)) {
          add(ReadAllMessagesEvent(event.channelId));
          ErrorManager.incrementRetry('ReadAllMessagesEvent');
        }
        emit(
          state.copyWith(readMessagesStatus: ResetReadMessagesStatus.failure),
        );
      },
      (r) {
        ErrorManager.resetRetry('ReadAllMessagesEvent');
        List<Chat> cleared(List<Chat> source) => source
            .map((e) => e.id == id ? e.copyWith(totalUnreadMessageCount: 0) : e)
            .toList();
        final List<Chat> readChats = cleared(state.chats);
        final List<Chat> readPinned = cleared(state.pinnedChats);
        emit(
          state.copyWith(
            readMessagesStatus: ResetReadMessagesStatus.success,
            // تصفير عدّاد هذه المحادثة يُسقطها من العدّ تلقائياً — بلا طرحٍ
            // يدوي كان يَخصم عدد رسائلها فينزلق المجموع.
            unReadMessagesFromAllChats: unreadChatsCount(readChats, readPinned),
            chats: readChats,
            pinnedChats: readPinned,
          ),
        );
      },
    );
  }

  FutureOr<void> _onUpdateProfileInChatEvent(
    UpdateProfileInChatEvent event,
    Emitter<ChatState> emit,
  ) async {
    if (_prefsRepository.chatToken == null ||
        _prefsRepository.chatToken == "") {
      return;
    }
    final response = await updateProfileInChatUseCase(
      UpdateProfileInChatParams(
        userId: event.userId,
        name: event.name,
        phone: event.phone,
        photo: event.photo,
      ),
    );
    response.fold(
      (l) {
        if (ErrorManager.shouldRetry(
          'UpdateProfileInChatEvent',
          l.statusCode,
        )) {
          add(
            UpdateProfileInChatEvent(
              name: event.name,
              phone: event.phone,
              photo: event.photo,
              userId: event.userId,
            ),
          );
          ErrorManager.incrementRetry('UpdateProfileInChatEvent');
          return;
        }
        GetIt.I<HomeBloc>().add(
          UpdateProfileEvent(image: GetIt.I<PrefsRepository>().myChatPhoto),
        );
      },
      (r) {
        _prefsRepository.setMyChatName(event.name);
        _prefsRepository.setMyChatPhoto(event.photo);
        ErrorManager.resetRetry('UpdateProfileInChatEvent');
      },
    );
  }

  FutureOr<void> _onNotifyThatIReceivedMessageEvent(
    NotifyThatIReceivedMessageEvent event,
    Emitter<ChatState> emit,
  ) async {
    final response = await receiveMessageUseCase(
      ReceiveMessageParams(channelId: event.channelId),
    );
    response.fold(
      (l) {
        if (ErrorManager.shouldRetry(
          'NotifyThatIReceivedMessageEvent',
          l.statusCode,
        )) {
          add(NotifyThatIReceivedMessageEvent(channelId: event.channelId));
          ErrorManager.incrementRetry('NotifyThatIReceivedMessageEvent');
          return;
        }
        emit(
          state.copyWith(
            notifyThatIReceivedMessageStatus:
                NotifyThatIReceivedMessageStatus.failure,
          ),
        );
      },
      (r) {
        ErrorManager.resetRetry('NotifyThatIReceivedMessageEvent');
        emit(
          state.copyWith(
            notifyThatIReceivedMessageStatus:
                NotifyThatIReceivedMessageStatus.success,
          ),
        );
      },
    );
  }

  FutureOr<void> _onDeleteChatEvent(
    DeleteChatEvent event,
    Emitter<ChatState> emit,
  ) async {
    bool fromPinned = false;
    List<Chat> chats;
    if (state.chats.any((element) => element.id == event.channelId)) {
      chats = List.of(state.chats);
    } else {
      fromPinned = true;
      chats = List.of(state.pinnedChats);
    }
    String uuid = const Uuid().v4();
    int index = chats.indexWhere((element) => element.id == event.channelId);
    Chat removedChat = chats[index];
    chats[index] = chats[index].copyWith(id: uuid, localId: uuid, messages: []);
    emit(
      state.copyWith(
        chats: fromPinned ? state.chats : chats,
        deleteChatStatus: DeleteChatStatus.loading,
        newSortedChatsByDate: groupReceivedMessageOnDays(
          chats: [...chats, ...(fromPinned ? state.chats : state.pinnedChats)],
        ),
        pinnedChats: !fromPinned ? state.pinnedChats : chats,
      ),
    );
    final response = await deleteChatUseCase(
      DeleteChatParams(channelId: removedChat.id.toString()),
    );
    response.fold(
      (l) {
        int index = chats.indexWhere((element) => element.id == uuid);
        chats.insert(index, removedChat);
        emit(
          state.copyWith(
            chats: fromPinned ? state.chats : chats,
            deleteChatStatus: DeleteChatStatus.failure,
            newSortedChatsByDate: groupReceivedMessageOnDays(
              chats: [
                ...chats,
                ...(fromPinned ? state.chats : state.pinnedChats),
              ],
            ),
            pinnedChats: !fromPinned ? state.pinnedChats : chats,
          ),
        );
      },
      (r) {
        _prefsRepository.removeAllFilePathExistInChat(event.channelId);
        emit(
          (state.copyWith(
            deleteChatStatus: DeleteChatStatus.success,
            chats: fromPinned ? state.chats : chats,
            newSortedChatsByDate: groupReceivedMessageOnDays(
              chats: [
                ...chats,
                ...(fromPinned ? state.chats : state.pinnedChats),
              ],
            ),
            pinnedChats: !fromPinned ? state.pinnedChats : chats,
          )),
        );
      },
    );
  }

  /// نسخةٌ من [source] فيها أعضاءُ المحادثة [id] مستبدلون بـ[members].
  ///
  /// **في موضعها** — فتغييرُ علامةٍ على عضوٍ ليس سبباً لإعادة ترتيب القائمة.
  static List<Chat> chatsWithMembers(
    List<Chat> source,
    String? id,
    List<ChannelMember>? members,
  ) => source
      .map((Chat e) => e.id == id ? e.copyWith(channelMembers: members) : e)
      .toList();

  FutureOr<void> _onChangeChatPropertyEvent(
    ChangeChatPropertyEvent event,
    Emitter<ChatState> emit,
  ) async {
    List<Chat> chats = List.of(state.chats);
    List<Chat> pinnedChats = List.of(state.pinnedChats);
    Chat changedChat;
    List<ChannelMember> members;
    if (event.pin != null) {
      if (event.pin == 0) {
        changedChat = pinnedChats.firstWhere(
          (element) => element.id == event.channelId,
        );
        pinnedChats.removeWhere((e) => e.id == changedChat.id);
        members = changedChat.channelMembers!;
        members = members.map((e) {
          if (e.userId == _prefsRepository.myChatId) {
            return e.copyWith(pin: 0);
          }
          return e;
        }).toList();
        chats.add(changedChat.copyWith(channelMembers: members));
        chats = sortChatsByTime(chats);
      } else {
        changedChat = chats.firstWhere(
          (element) => element.id == event.channelId,
        );
        members = changedChat.channelMembers!;
        members = members.map((e) {
          if (e.userId == _prefsRepository.myChatId) {
            return e.copyWith(pin: 1);
          }
          return e;
        }).toList();
        chats.removeWhere((e) => e.id == changedChat.id);
        pinnedChats.insert(0, changedChat.copyWith(channelMembers: members));
        pinnedChats = sortChatsByTime(pinnedChats);
      }
    } else {
      changedChat = chats.firstWhere(
        (element) => element.id == event.channelId,
        orElse: () =>
            pinnedChats.firstWhere((element) => element.id == event.channelId),
      );
      members = changedChat.channelMembers!;
      members = members.map((e) {
        if (e.userId == _prefsRepository.myChatId) {
          return e.copyWith(
            mute: event.mute ?? e.mute,
            archived: event.archive ?? e.archived,
          );
        }
        return e;
      }).toList();
      // **الكتمُ والأرشفةُ لا يُعيدان الترتيب.**
      //
      // فهما علامتان على عضو القناة لا غير. وكان هنا حذفٌ وإدراجٌ في الرأس
      // (`removeWhere` ثمّ `insert(0, …)`)، فتقفز المحادثةُ إلى أعلى القائمة
      // بمجرّد كتمها — والمستخدمُ لم يطلب نقلَها، بل أن تسكت.
      //
      // والتثبيتُ وحدَه يُعيد الترتيب، وله فرعُه أعلاه: فهو ينقل المحادثةَ
      // بين القائمتين، فلا مفرّ. ومسارُ التراجع أدناه يستبدلها **في موضعها**
      // أصلاً — فهذا يوافقه.
      if (chats.any((Chat e) => e.id == changedChat.id)) {
        chats = chatsWithMembers(chats, changedChat.id, members);
      } else {
        pinnedChats = chatsWithMembers(pinnedChats, changedChat.id, members);
      }
    }
    emit(
      state.copyWith(
        chats: chats,
        pinnedChats: pinnedChats,
        changeChatPropertyStatus: ChangeChatPropertyStatus.loading,
      ),
    );
    final response = await changeChatPropertyUseCase(
      ChangeChatPropertyParams(
        channelId: event.channelId,
        memberId: event.memberId,
        mute: event.mute,
        userId: event.userId,
        pin: event.pin,
        archive: event.archive,
      ),
    );
    response.fold(
      (l) {
        chats = state.chats;
        pinnedChats = state.pinnedChats;
        if (event.pin != null) {
          members = changedChat.channelMembers!;
          members = members.map((e) {
            if (e.userId == _prefsRepository.myChatId) {
              return e.copyWith(pin: 1 - event.pin!);
            }
            return e;
          }).toList();
          if (event.pin == 1) {
            pinnedChats.removeWhere((e) => e.id == changedChat.id);
            chats.add(changedChat.copyWith(channelMembers: members));
            chats = sortChatsByTime(chats);
          } else {
            chats.removeWhere((e) => e.id == changedChat.id);
            pinnedChats.add(changedChat.copyWith(channelMembers: members));
            pinnedChats = sortChatsByTime(pinnedChats);
          }
        } else {
          // التراجعُ عن كتمٍ أو أرشفةٍ فشلت: تُعاد المحادثةُ كما كانت —
          // و`changedChat` هي نسختُها **قبل** التغيير، فيكفي وضعُها مكانها.
          //
          // وكان هنا قلبٌ للعلامتين (`1 - e.mute!` و`1 - e.archived!`) على
          // قيمتها **الأصليّة** لا على المعدَّلة، فيُنتج عكسَ المطلوب:
          // محادثةٌ كانت غيرَ مكتومةٍ تبقى مكتومةً بعد فشل الكتم. وكان يقلب
          // **كلتيهما** وإن لم يُرسَل إلّا واحدة، فيُفسد الأرشفةَ مع كتمٍ
          // فاشل.
          //
          // و`indexOf(changedChat)` كان يبحث بالتساوي البنيويّ على كائنٍ
          // تبدّلت نسختُه في القائمة، فيعود `-1` ويرفع الإسنادُ استثناءً.
          if (chats.any((Chat e) => e.id == changedChat.id)) {
            chats = chatsWithMembers(
              chats,
              changedChat.id,
              changedChat.channelMembers,
            );
          } else {
            pinnedChats = chatsWithMembers(
              pinnedChats,
              changedChat.id,
              changedChat.channelMembers,
            );
          }
        }
        emit(
          state.copyWith(
            chats: chats,
            pinnedChats: pinnedChats,
            changeChatPropertyStatus: ChangeChatPropertyStatus.failure,
          ),
        );
      },
      (r) {
        emit(
          state.copyWith(
            changeChatPropertyStatus: ChangeChatPropertyStatus.success,
          ),
        );
      },
    );
  }

  List<Chat> sortChats(
    List<Chat> unSortedChats,
    String? channelId,
    List<Message> messages,
  ) {
    List<Chat> chats = List.of(unSortedChats);
    Chat chat = chats.firstWhere((element) => element.id == channelId);
    chats.removeWhere((e) => e.id == chat.id);
    chat = chat.copyWith(messages: messages);
    chats.insert(0, chat);
    return chats;
  }

  /// ترتيبُ قائمةٍ بالأحدثِ أوّلاً — هو [newestFirst] نفسُه.
  ///
  /// وكانت تُرتّب تنازليّاً ثمّ تُعيد `reversed`: فالناتجُ **تصاعديٌّ** —
  /// الأقدمُ في الرأس. ويُنادى من مسار التثبيت ومن دمج المؤرشفة، فكانت
  /// المثبَّتةُ معروضةً بالمقلوب.
  ///
  /// وكانت `messages!.first.createdAt!` ترفع استثناءً **داخل المقارنة** على
  /// رسالةٍ بلا تاريخ.
  List<Chat> sortChatsByTime(List<Chat> unSortedChats) =>
      newestFirst(unSortedChats);

  FutureOr<void> _onReceiveMessageFromPusherEvent(
    ReceiveMessageFromPusherEvent event,
    Emitter<ChatState> emit,
  ) {
    emit(
      state.copyWith(
        changeMessageStateFromPusherStatus:
            ChangeMessageStateFromPusherStatus.init,
      ),
    );
    List<Chat> chats = getChatsAfterEditPropertyOfMessage(
      state.chats,
      1,
      null,
      event.channelId,
      event.lastMessageId,
      event.userId,
      event.receivedAt,
      null,
    );
    List<Chat> pinnedChats = getChatsAfterEditPropertyOfMessage(
      state.pinnedChats,
      1,
      null,
      event.channelId,
      event.lastMessageId,
      event.userId,
      event.receivedAt,
      null,
    );
    emit(
      state.copyWith(
        chats: chats,
        newSortedChatsByDate: groupReceivedMessageOnDays(
          chats: [...chats, ...pinnedChats],
        ),
        changeMessageStateFromPusherStatus:
            ChangeMessageStateFromPusherStatus.received,
        pinnedChats: pinnedChats,
      ),
    );
  }

  FutureOr<void> _onWatchedMessageFromPusherEvent(
    WatchedMessageFromPusherEvent event,
    Emitter<ChatState> emit,
  ) {
    emit(
      state.copyWith(
        changeMessageStateFromPusherStatus:
            ChangeMessageStateFromPusherStatus.init,
      ),
    );
    List<Chat> chats = getChatsAfterEditPropertyOfMessage(
      state.chats,
      null,
      true,
      event.channelId,
      event.lastMessageId,
      event.userId,
      null,
      event.watchedAt,
    );
    List<Chat> pinnedChats = getChatsAfterEditPropertyOfMessage(
      state.pinnedChats,
      null,
      true,
      event.channelId,
      event.lastMessageId,
      event.userId,
      null,
      event.watchedAt,
    );
    // `ChannelWatchedEvent` يصل في حالتين مختلفتين تماماً:
    //
    // * **الطرف الآخر قرأ رسالتي** — لا علاقة لذلك بما ينتظرني أنا.
    // * **أنا قرأتها من جهاز آخر** — هنا تُصبح المحادثة مقروءة.
    //
    // التمييز بينهما يتمّ في [getChatsAfterEditPropertyOfMessage] على عدّاد
    // المحادثة نفسها، فيكفي أن نشتقّ العدد من القوائم بعده. وهذا وحده يُغلق
    // الخلل القديم: كان كل إشعار قراءة يَخصم واحداً من العدّاد العام فينزلق
    // إلى السالب، ثم ترفعه رسالةٌ جديدة من `-1` إلى `0` — وشرط عرض الشارة
    // `> 0` فلا يظهر شيء. والقيمة المشتقّة لا تكون سالبة أصلاً.
    emit(
      state.copyWith(
        unReadMessagesFromAllChats: unreadChatsCount(chats, pinnedChats),
        chats: chats,
        newSortedChatsByDate: groupReceivedMessageOnDays(
          chats: [...chats, ...pinnedChats],
        ),
        changeMessageStateFromPusherStatus:
            ChangeMessageStateFromPusherStatus.watched,
        pinnedChats: pinnedChats,
      ),
    );
  }

  List<Chat> getChatsAfterEditPropertyOfMessage(
    List<Chat> chats,
    int? received,
    bool? watched,
    String channelId,
    int lastMessageId,
    int userId,
    DateTime? receivedAt,
    DateTime? watchedAt,
  ) {
    return chats
                .firstWhere(
                  (element) => element.id == channelId,
                  orElse: () => Chat(id: "-1"),
                )
                .id !=
            "-1"
        ? chats.map((e) {
            if (e.id == channelId) {
              // نفس قاعدة العدّاد العام أعلاه: لا يُنقَص إلّا إذا كان القارئ
              // أنا (من جهاز آخر)، ولا ينزل تحت الصفر أبداً.
              final int currentUnread = e.totalUnreadMessageCount ?? 0;
              final bool watchedByMe =
                  watched != null && userId == _prefsRepository.myChatId;
              return e.copyWith(
                totalUnreadMessageCount: watchedByMe
                    ? (currentUnread > 0 ? currentUnread - 1 : 0)
                    : (currentUnread > 0 ? currentUnread : 0),
                messages: (e.messages ?? []).map((m) {
                  return m.copyWith(
                    messageStatus: (m.messageStatus ?? []).map((s) {
                      return s.copyWith(
                        isWatched: watched ?? s.isWatched,
                        receivedAt: receivedAt,
                        isReceived: received,
                        watchedAt: watchedAt,
                      );
                    }).toList(),
                  );
                }).toList(),
              );
            }
            return e;
          }).toList()
        : chats;
  }

  _onGetMessagesForChatEvent(
    GetMessagesForChatEvent event,
    Emitter<ChatState> emit,
  ) async {
    bool fromPinned = false;
    Chat chat;
    //todo check if the  chat is pinned Chat or not
    chat = state.chats.firstWhere(
      (element) => element.id.toString() == event.channelId,
      orElse: () => Chat(id: "-1"),
    );
    if (chat.id == "-1") {
      fromPinned = true;
      // بلا `orElse` كانت ترمي `StateError` حين لا تكون المحادثة في أيّ من
      // القائمتين — وهي حالةٌ تقع مع المؤرشفة.
      chat = state.pinnedChats.firstWhere(
        (element) => element.id == event.channelId,
        orElse: () => Chat(id: "-1"),
      );
      if (chat.id == "-1") return;
    }

    if (chat.hasReachedMax || chat.isLoading) {
      return;
    }

    // لا رسائل بعدُ فلا مؤشّر للصفحة السابقة. وكان `messages!.last.id!` يرمي
    // على قائمةٍ فارغة أو على رسالةٍ محليّة لم يؤكّدها الخادم بعد.
    final String? lastMessageId = chat.messages?.isNotEmpty == true
        ? chat.messages!.last.id
        : null;
    if (lastMessageId == null || int.tryParse(lastMessageId) == null) {
      return;
    }
    chat = chat.copyWith(paginationStatus: PaginationStatus.loading);
    emit(
      state.copyWith(
        chats: fromPinned
            ? state.chats
            : state.chats.map((e) {
                if (e.id == event.channelId) {
                  return chat;
                }
                return e;
              }).toList(),
        pinnedChats: !fromPinned
            ? state.pinnedChats
            : state.pinnedChats.map((e) {
                if (e.id == event.channelId) {
                  return chat;
                }
                return e;
              }).toList(),
      ),
    );
    final response = await getMessagesForChatUseCase(
      GetMessagesForChatParams(
        lastMessageId: int.parse(lastMessageId),
        limit: event.limit,
        channelId: event.channelId,
      ),
    );

    response.fold(
      (l) {
        chat = chat.copyWith(paginationStatus: PaginationStatus.failure);
        emit(
          state.copyWith(
            chats: fromPinned
                ? state.chats
                : state.chats.map((e) {
                    if (e.id == event.channelId) {
                      return chat;
                    }
                    return e;
                  }).toList(),
            pinnedChats: !fromPinned
                ? state.pinnedChats
                : state.pinnedChats.map((e) {
                    if (e.id == event.channelId) {
                      return chat;
                    }
                    return e;
                  }).toList(),
          ),
        );
      },
      (r) {
        List<Message> messages = List.of(chat.messages ?? []);
        messages.addAll(r);
        chat = chat.copyWith(
          messages: messages,
          // النهاية صفحةٌ **فارغة**، لا صفحةٌ أقصر من المطلوب.
          //
          // كان الشرط `r.length < event.limit`، وهو يفترض أن الخادم يملأ كل
          // صفحة حتى آخر رسالة. وهو لا يفعل: طلبُ عشرٍ يعيد خمساً أحياناً
          // (يرشّح المحذوف بعد القصّ)، فكانت أوّل صفحةٍ قصيرة توقف التحميل
          // إلى الأبد — فتبقى 15 رسالة من 40 خارج المتناول مهما سُحبت
          // القائمة.
          hasReachedMax: r.isEmpty,
          paginationStatus: PaginationStatus.success,
        );

        List<Chat> pinnedChat = state.pinnedChats.map((e) {
          if (e.id == event.channelId) {
            return chat;
          }
          return e;
        }).toList();
        List<Chat> chats = state.chats.map((e) {
          if (e.id == event.channelId) {
            return chat;
          }
          return e;
        }).toList();
        emit(
          state.copyWith(
            chats: chats,
            newSortedChatsByDate: groupReceivedMessageOnDays(
              chats: [...chats, ...pinnedChat],
            ),
            pinnedChats: pinnedChat,
          ),
        );
      },
    );
  }

  FutureOr<void> _onGetAllMessagesBetweenEvent(
    GetAllMessagesBetweenEvent event,
    Emitter<ChatState> emit,
  ) async {
    debugPrint('ssssssssss ${state.getMessagesBetweenStatus}');
    if (state.getMessagesBetweenStatus == GetMessagesBetweenStatus.loading) {
      return;
    }
    emit(
      state.copyWith(
        getMessagesBetweenStatus: GetMessagesBetweenStatus.loading,
      ),
    );
    bool fromPinned = false;
    Chat chat;
    chat = state.chats.firstWhere(
      (element) => element.id.toString() == event.channelId,
      orElse: () => Chat(id: "-1"),
    );
    if (chat.id == "-1") {
      fromPinned = true;
      chat = state.pinnedChats.firstWhere(
        (element) => element.id == event.channelId,
      );
    }
    final response = await getMessagesBetweenUseCase(
      GetMessagesBetweenParams(
        firstMessageId: event.firstMessageId,
        secondMessageId: event.secondMessageId,
        channelId: event.channelId,
      ),
    );

    response.fold(
      (l) {
        emit(
          state.copyWith(
            getMessagesBetweenStatus: GetMessagesBetweenStatus.failure,
          ),
        );
      },
      (r) {
        List<Message> messages = List.of(chat.messages ?? []);
        int index = messages.indexWhere(
          (element) => element.id == event.secondMessageId,
        );
        for (int i = 0; i < r.length; i++) {
          if (index < messages.length && r[i].id == messages[index].id) {
            index++;
            continue;
          }
          messages.insert(index, r[i]);
          index++;
        }
        chat = chat.copyWith(messages: messages);
        List<Chat> chats = fromPinned
            ? state.chats
            : state.chats.map((e) {
                if (e.id == event.channelId) {
                  return chat;
                }
                return e;
              }).toList();
        List<Chat> pinnedChats = !fromPinned
            ? state.pinnedChats
            : state.pinnedChats.map((e) {
                if (e.id == event.channelId) {
                  return chat;
                }
                return e;
              }).toList();
        List<String> listResultSearchTextInChat = List.of(
          state.resultOfSearchTextInChat?.items ?? [],
        );
        emit(
          state.copyWith(
            resultOfSearchTextInChat: state.resultOfSearchTextInChat?.copyWith(
              paginationStatus: PaginationStatus.initial,
            ),
          ),
        );
        r.forEach((element) {
          if (element.authMessageStatus?.isDeleted == 1) {
            listResultSearchTextInChat.removeWhere(
              (elements) => elements == element.id,
            );
          }
        });
        PaginationModel<String>? resultOfSearchTextInChat = state
            .resultOfSearchTextInChat
            ?.copyWith(
              items: listResultSearchTextInChat,
              paginationStatus: PaginationStatus.success,
            );
        emit(
          state.copyWith(
            chats: chats,
            resultOfSearchTextInChat: resultOfSearchTextInChat,
            getMessagesBetweenStatus: GetMessagesBetweenStatus.success,
            firstMessageId: event.firstMessageId,
            newSortedChatsByDate: groupReceivedMessageOnDays(
              chats: [...chats, ...pinnedChats],
            ),
            secondMessageId: event.secondMessageId,
            scrollToParentMessage: event.scrollToParentMessage,
            pinnedChats: pinnedChats,
          ),
        );
      },
    );
  }

  getContactsAfterSavingItAndGettingChannels() {
    if (state.getChatsStatus == GetChatsStatus.success &&
        state.saveContactsStatus == SaveContactsStatus.success) {
      add(const GetContactsEvent());
    }
  }

  @override
  ChatState? fromJson(Map<String, dynamic> json) {
    final ChatState restored = ChatState.fromJson(json);

    // اشتقاق الرسائل الفاشلة عند **القراءة** لا عند الكتابة.
    //
    // كان هذا المسح يقع في toJson، أي مع كل انبعاث حالة (٨٨ موضعاً في هذا
    // البلوك) — حلقة O(محادثات × رسائل) على الخيط الرئيسي. وهو يُحسب مرّة
    // واحدة عند الإقلاع فحسب، فموضعه الصحيح هنا.
    //
    // وكان يُراكم تكراراً عبر التشغيلات: الناتج يُكتب، ثم يُقرأ، ثم تُضاف
    // عليه المعرّفات نفسها من جديد — فتتضاعف القائمة مع كل إقلاع. المجموعات
    // هنا تمنع ذلك وتنظّف ما تراكم سابقاً.
    final Set<String> failed = restored.currentFailedMessage.toSet();
    final Set<String> failedMedia = restored.currentFailedMediaMessage.toSet();
    for (final Chat chat in restored.chats) {
      for (final Message message in chat.messages ?? const <Message>[]) {
        final String id = message.id.toString();
        // معرّف غير رقمي = رسالة محلية لم يؤكّدها الخادم.
        if (int.tryParse(id) != null) continue;
        if (message.mediaMessageContent.isNullOrEmpty) {
          failed.add(id);
        } else {
          failedMedia.add(id);
        }
      }
    }

    return restored.copyWith(
      currentFailedMessage: failed.toList(),
      currentFailedMediaMessage: failedMedia.toList(),
    );
  }

  /// أقصى عدد رسائل يُحفظ لكل محادثة — **الأحدث** منها.
  ///
  /// كانت المحادثات تُحفظ بكل رسائلها بلا سقف، وتُعاد تسلسلتها كاملةً مع كل
  /// انبعاث حالة. الرسائل مخزَّنة بترتيب الأقدم أولاً، فذيل القائمة هو الأحدث.
  static const int _maxPersistedMessagesPerChat = 20;

  List<Chat> _trimPersistedMessages(List<Chat> chats) {
    return chats.map((Chat chat) {
      final List<Message>? messages = chat.messages;
      if (messages == null || messages.length <= _maxPersistedMessagesPerChat) {
        return chat;
      }
      return chat.copyWith(
        messages: messages.sublist(
          messages.length - _maxPersistedMessagesPerChat,
        ),
      );
    }).toList();
  }

  @override
  Map<String, dynamic>? toJson(ChatState state) {
    // لا مسح للرسائل الفاشلة هنا — نُقل إلى fromJson (يُحسب مرّة عند الإقلاع
    // بدل ٨٨ مرّة في الجلسة، ودون تراكم تكرار عبر التشغيلات).
    return state
        .copyWith(
          chats: _trimPersistedMessages(state.chats),
          pinnedChats: _trimPersistedMessages(state.pinnedChats),
          receiveMessageStatus: ReceiveMessageStatus.init,
          readMessagesStatus: ResetReadMessagesStatus.init,
          firstRequestForGetChats: true,
          getOrderRecipientIdStatus: GetOrderRecipientIdStatus.init,
          getSharedProductCountStatus: GetSharedProductCountStatus.init,
          changeChatPropertyStatus: ChangeChatPropertyStatus.init,
          changeMessageStateFromPusherStatus:
              ChangeMessageStateFromPusherStatus.init,
          deleteChatStatus: DeleteChatStatus.init,
          getChatsStatus: GetChatsStatus.init,
          getContactsStatus: GetContactsStatus.init,
          getMediaCountStatus: GetMediaCountStatus.init,
          getMessagesBetweenStatus: GetMessagesBetweenStatus.init,
          notifyThatIReceivedMessageStatus:
              NotifyThatIReceivedMessageStatus.init,
          saveContactsStatus: SaveContactsStatus.init,
          sendMessageStatus: SendMessageStatus.init,
          updateMessageStatus: UpdateMessageStatus.init,
          setMessageReminderStatus: SetMessageReminderStatus.init,
          getMyRemindersStatus: GetMyRemindersStatus.init,
          archiveChatStatus: ArchiveChatStatus.init,
        )
        .toJson();
  }

  FutureOr<void> _onAddAMessageToAChannel(
    AddAMessageToAChannel event,
    Emitter<ChatState> emit,
  ) {
    bool fromPinned = false;
    List<Chat> chats;
    int index = state.chats.indexWhere(
      (element) => element.id.toString() == event.localChannelId,
    );
    if (index != -1) {
      chats = List.of(state.chats);
    } else {
      fromPinned = true;
      chats = List.of(state.pinnedChats);
      index = state.pinnedChats.indexWhere(
        (element) => element.id.toString() == event.localChannelId,
      );
    }
    chats[index] = event.message.channel!.copyWith(
      totalUnreadMessageCount: 0,
      localId: event.localChannelId,
      messages: [event.message],
    );
    emit(
      state.copyWith(
        chats: fromPinned ? state.chats : chats,
        createAnewChat: true,
        newSortedChatsByDate: groupReceivedMessageOnDays(
          chats: [...chats, ...(fromPinned ? state.chats : state.pinnedChats)],
        ),
        pinnedChats: !fromPinned ? state.pinnedChats : chats,
      ),
    );
  }

  _onAddChannelToChannels(AddChannelToChannels event, Emitter<ChatState> emit) {
    Chat chat = event.message.channel!;
    if (state.chats.isNotEmpty || state.pinnedChats.isNotEmpty) {
      if (state.chats
              .firstWhere(
                (element) => element.id == chat.id,
                orElse: () => state.pinnedChats.firstWhere(
                  (element) => element.id == chat.id,
                  orElse: () => Chat(id: '-1'),
                ),
              )
              .id !=
          '-1') {
        return;
      }
      int index;
      if ((index = state.chats.indexWhere(
            (element) =>
                element.channelMembers!
                    .firstWhere(
                      (element) => element.userId != _prefsRepository.myChatId,
                    )
                    .userId ==
                chat.channelMembers!
                    .firstWhere(
                      (element) => element.userId != _prefsRepository.myChatId,
                    )
                    .userId,
          )) !=
          -1) {
        String localChannelId = state.chats[index].id.toString();
        emit(
          state.copyWith(
            chats: state.chats.map((e) {
              if (index == 0) {
                index--;
                return chat.copyWith(localId: localChannelId);
              }
              index--;
              return e;
            }).toList(),
          ),
        );
        return;
      }
      if ((index = state.pinnedChats.indexWhere(
            (element) =>
                element.channelMembers!
                    .firstWhere(
                      (element) => element.userId != _prefsRepository.myChatId,
                    )
                    .userId ==
                chat.channelMembers!
                    .firstWhere(
                      (element) => element.userId != _prefsRepository.myChatId,
                    )
                    .userId,
          )) !=
          -1) {
        String localChannelId = state.chats[index].id.toString();
        emit(
          state.copyWith(
            pinnedChats: state.pinnedChats.map((e) {
              if (index == 0) {
                index--;
                return chat.copyWith(localId: localChannelId);
              }
              index--;
              return e;
            }).toList(),
          ),
        );
        return;
      }
    }
    bool isPinned =
        chat.channelMembers!
            .firstWhere(
              (element) => element.userId == _prefsRepository.myChatId,
            )
            .pin ==
        1;
    emit(
      state.copyWith(
        chats: isPinned
            ? state.chats
            : [chat.copyWith(isPrivate: event.isPrivate), ...state.chats],
        pinnedChats: !isPinned
            ? state.pinnedChats
            : [chat.copyWith(isPrivate: event.isPrivate), ...state.pinnedChats],
      ),
    );
  }

  FutureOr<void> _onChangeGlobalUsedVariablesInBloc(
    ChangeGlobalUsedVariablesInBloc event,
    Emitter<ChatState> emit,
  ) {
    currentOpenedChatId = event.currentOpenedChatId;
  }

  _onIncreaseFileImageVideoCounterEvent(
    IncreaseFileImageVideoCounterEvent event,
    Emitter<ChatState> emit,
  ) {
    if (event.messageType.contains("ImageMessage")) {
      int counter = state.imageCountInEachChat + 1;
      emit(state.copyWith(imageCountInEachChat: counter));
    } else if (event.messageType.contains("FileMessage")) {
      int counter = state.fileCountInEachChat + 1;

      emit(state.copyWith(fileCountInEachChat: counter));
    } else if (event.messageType.contains("VideoMessage")) {
      int counter = state.videoCountInEachChat + 1;
      emit(state.copyWith(videoCountInEachChat: counter));
    }
  }

  /*_onGetSharedProductCountEvent(
      GetSharedProductCountEvent event, Emitter<ChatState> emit) async {
    emit(state.copyWith(
        getSharedProductCountStatus: GetSharedProductCountStatus.loading));
    final response = await getSharedProductCountUseCase(
        GetSharedProductCountParams(productId: event.productId));
    response.fold((l) {
      emit(state.copyWith(
          getSharedProductCountStatus: GetSharedProductCountStatus.failure));
    }, (r) {
      Map<String, String> getSharedProductCount =
          Map.of(state.getSharedProductCount ?? {});
      if (getSharedProductCount.containsKey(event.productId)) {
        getSharedProductCount[event.productId] =
            (r.data?.sharedCount ?? "").toString();
      } else {
        getSharedProductCount
            .addAll({event.productId: (r.data?.sharedCount ?? "").toString()});
      }
      emit(state.copyWith(
          getSharedProductCountStatus: GetSharedProductCountStatus.success,
          getSharedProductCount: getSharedProductCount));
    });
  }*/

  _onChangeSlop(ChangeSlop event, Emitter<ChatState> emit) {
    emit(state.copyWith(slopMessageId: event.messageId));
    state.isSlpoing
        ? emit(state.copyWith(isSlpoing: false))
        : emit(state.copyWith(isSlpoing: true));
  }

  _onResendMessageEvent(ResendMessageEvent event, Emitter<ChatState> emit) {
    emit(state.copyWith(resendMessageStatus: ResendMessageStatus.init));
    List<Message> messages;
    Message message;
    bool fromPinned = false;
    bool faildToUploadeToClodinary = false;
    Chat chat;
    if (state.chats.any((e) => e.id == event.channelId)) {
      chat = state.chats.firstWhere((element) => element.id == event.channelId);
      messages = chat.messages ?? [];
    } else {
      fromPinned = true;
      chat = state.pinnedChats.firstWhere(
        (element) => element.id == event.channelId,
      );
      messages = chat.messages ?? [];
    }
    emit(state.copyWith(resendMessageStatus: ResendMessageStatus.loading));
    List<String> failedMessagesId = List.of(state.currentFailedMessage);
    List<String> failedMediaMessagesId = List.of(
      state.currentFailedMediaMessage,
    );
    failedMessagesId.remove(event.messageId);
    faildToUploadeToClodinary = failedMediaMessagesId.contains(event.messageId);
    if (faildToUploadeToClodinary) {
      failedMediaMessagesId.remove(event.messageId);
    }
    message = messages.firstWhere((element) => element.id == event.messageId);

    messages.removeWhere((element) => element.id == event.messageId);
    chat = chat.copyWith(messages: messages);
    List<Chat> chats = fromPinned
        ? state.chats
        : state.chats.map((e) {
            if (e.id == chat.id) return chat;
            return e;
          }).toList();
    List<Chat> pinnedChats = !fromPinned
        ? state.pinnedChats
        : state.pinnedChats.map((e) {
            if (e.id == chat.id) return chat;
            return e;
          }).toList();
    emit(
      state.copyWith(
        currentFailedMediaMessage: failedMediaMessagesId,
        currentFailedMessage: failedMessagesId,
        channelId: event.channelId,
        newSortedChatsByDate: groupReceivedMessageOnDays(
          chats: [...pinnedChats, ...chats],
        ),
        chats: chats,
        pinnedChats: pinnedChats,
      ),
    );
    String id = const Uuid().v4();

    if (faildToUploadeToClodinary) {
      String mimeStr = lookupMimeType(message.file!.absolute.path) ?? '';
      bool isMediaFile = mimeStr.split('/')[0] != 'application';

      add(
        UploadFileEvent(
          messageType: message.messageType!.name,
          isForward: message.isForward == 1,
          receiverUserId: message.receiverUserId,
          file: message.file!,
          filePath: event.messageType == 'image'
              ? 'images/test'
              : event.messageType == 'file'
              ? 'files/test'
              : event.messageType == 'video'
              ? 'videos/test'
              : 'voices/test',
          fileName: message.file!.path,
          messageId: id,
          parentMessageContent: message.parentMessageId != null
              ? message.parentMessage!.messageContent!.content
              : null,
          parentMessageId: message.parentMessageId != null
              ? message.parentMessageId
              : null,
          senderParentMessageId: message.parentMessageId != null
              ? message.parentMessage!.senderUserId
              : null,
          channelId: event.channelId,
          useCloudinaryToUpload: isMediaFile,
        ),
      );
      emit(state.copyWith(resendMessageStatus: ResendMessageStatus.success));
    } else {
      add(
        SendMessageEvent(
          parentMessageContent: message.parentMessageId != null
              ? message.parentMessage!.messageContent!.content
              : null,
          parentMessageId: message.parentMessageId != null
              ? message.parentMessageId
              : null,
          senderParentMessageId: message.parentMessageId != null
              ? message.parentMessage!.senderUserId
              : null,
          messageId: id,
          content: message.messageContent!.content!,
          isForward: message.isForward == 1,
          messageType: message.messageType!.name,
          receiverUserId: message.receiverUserId,
          channelId: event.channelId,
        ),
      );
    }
  }

  _onDeleteMessageNotificationReceivedInChatsEvent(
    DeleteMessageNotificationReceivedInChatsEvent event,
    Emitter<ChatState> emit,
  ) {
    emit(state.copyWith(deleteMessageStatus: DeleteMessageStatus.loading));

    bool fromPinned = false;

    Chat chat;

    if (state.chats.any((element) => element.id == event.channelId)) {
      chat = state.chats.firstWhere((element) => element.id == event.channelId);
    } else {
      fromPinned = true;
      chat = state.pinnedChats.firstWhere(
        (element) => element.id == event.channelId,
      );
    }
    bool isAFileMessageRemoved = false;

    int index = chat.messages!.indexWhere(
      (element) => element.id == event.messageId,
    );

    isAFileMessageRemoved =
        !chat.messages![index].messageType!.name!.contains('Call') &&
        chat.messages![index].messageType!.name != 'TextMessage';
    chat.messages![index] = chat.messages![index].copyWith(
      deletedByUserId: event.deletedByUserId,
      authMessageStatus: MessageStatus(
        isDeleted: state.currentFailedMessage.contains(event.messageId)
            ? 1
            : event.isDelete,
        deleteForAll: event.deleteForAll,
      ),
    );
    if (!event.deleteForAll) {
      chat.messages?.removeAt(index);
    }
    List<Chat> chats = !fromPinned
        ? state.chats.map((e) {
            if (e.id == event.channelId) {
              return chat;
            }
            return e;
          }).toList()
        : state.chats;
    List<Chat> pinnedChats = fromPinned
        ? state.pinnedChats.map((e) {
            if (e.id == event.channelId) {
              return chat;
            }
            return e;
          }).toList()
        : state.pinnedChats;
    try {
      if (isAFileMessageRemoved) {
        _prefsRepository.removeAFilePathExist(
          chat.messages![index].mediaMessageContent![0].filePath!,
          event.channelId,
        );
      }
    } catch (e) {
      devLog('chat_bloc.dart: ignored error', e);
    }
    emit(
      state.copyWith(
        deleteMessageStatus: DeleteMessageStatus.success,
        /* videoCountInEachChat: isAvideoMessageRemoved
          ? state.videoCountInEachChat - 1
          : state.videoCountInEachChat,
      imageCountInEachChat: isAimageMessageRemoved
          ? state.imageCountInEachChat - 1
          : state.imageCountInEachChat,
      fileCountInEachChat: isAdocumentMessageRemoved
          ? state.fileCountInEachChat - 1
          : state.fileCountInEachChat,*/
        chats: chats,
        newSortedChatsByDate: groupReceivedMessageOnDays(
          chats: [...pinnedChats, ...chats],
        ),
        pinnedChats: pinnedChats,
      ),
    );
  }

  FutureOr<void> _onUpdateChannelObjectFromNotificationEvent(
    UpdateChannelObjectFromNotificationEvent event,
    Emitter<ChatState> emit,
  ) {
    // دمجٌ لا استبدال — انظر [mergeChannelUpdate].
    emit(
      state.copyWith(
        chats: state.chats.map((element) {
          if (element.id == event.chat.id) {
            return mergeChannelUpdate(element, event.chat);
          }
          return element;
        }).toList(),
        pinnedChats: state.pinnedChats.map((element) {
          if (element.id == event.chat.id) {
            return mergeChannelUpdate(element, event.chat);
          }
          return element;
        }).toList(),
      ),
    );
  }

  FutureOr<void> _onDeleteChatFromNotificationEvent(
    DeleteChatFromNotificationEvent event,
    Emitter<ChatState> emit,
  ) {
    bool fromPinned = false;
    List<Chat> chats;
    if (state.chats.any((element) => element.id == event.channelId)) {
      chats = List.of(state.chats);
    } else {
      fromPinned = true;
      chats = List.of(state.pinnedChats);
    }
    String uuid = const Uuid().v4();
    int index = chats.indexWhere((element) => element.id == event.channelId);
    chats[index] = chats[index].copyWith(id: uuid, localId: uuid, messages: []);
    emit(
      state.copyWith(
        chats: fromPinned ? state.chats : chats,
        deleteChatStatus: DeleteChatStatus.loading,
        newSortedChatsByDate: groupReceivedMessageOnDays(
          chats: [...chats, ...(fromPinned ? state.chats : state.pinnedChats)],
        ),
        pinnedChats: !fromPinned ? state.pinnedChats : chats,
      ),
    );
  }

  FutureOr<void> _onAddMediaCountEvent(
    AddMediaCountEvent event,
    Emitter<ChatState> emit,
  ) {
    emit(
      state.copyWith(
        imageCountInEachChat: event.images,
        fileCountInEachChat: event.file,
        videoCountInEachChat: event.videos,
      ),
    );
  }

  FutureOr<void> _onAddUserConntctSatuseEvent(
    AddUserConntctSatuseEvent event,
    Emitter<ChatState> emit,
  ) async {
    // Firebase presence (`onValue`) re-fires with the same connect status while
    // the chat is open, and each duplicate used to emit loading->success —
    // rebuilding the whole chat continuously even while the user is idle. Skip
    // when nothing actually changed.
    if (event.userConnectedStatuse == state.userConnectedStatuse &&
        event.chatId == state.currentOpenedChatId &&
        state.currentOpenedChatIdStatus == CurrentOpenedChatIdStatus.success) {
      return;
    }
    if (event.userConnectedStatuse.length < 3) {
      emit(
        state.copyWith(
          currentOpenedChatIdStatus: CurrentOpenedChatIdStatus.loading,
          userConnectedStatuse: event.userConnectedStatuse,
          currentOpenedChatId: event.chatId,
        ),
      );
      await Future.delayed(const Duration(milliseconds: 300));
    }

    emit(
      state.copyWith(
        currentOpenedChatIdStatus: CurrentOpenedChatIdStatus.success,
        userConnectedStatuse: event.userConnectedStatuse,
        currentOpenedChatId: event.chatId,
      ),
    );
  }

  FutureOr<void> _onGetDateTimeEvent(
    GetDateTimeEvent event,
    Emitter<ChatState> emit,
  ) async {
    if ((_prefsRepository.chatToken?.length ?? 0) < 10) return;
    final response = await getDateTimeUseCase(NoParams());
    response.fold((l) => " ", (r) {
      DateTime? dateServer = DateTime.tryParse(r);
      DateTime dateDevice = DateTime.now().toUtc();

      Duration diff = dateServer!.difference(dateDevice);
      GetIt.I<PrefsRepository>().setServerTime(dateServer);
      GetIt.I<PrefsRepository>().setDuration(diff.inMinutes);
      emit(state.copyWith(duration: diff));
    });
  }

  FutureOr<void> _onSendErrorChatToServerEvent(
    SendErrorChatToServerEvent event,
    Emitter<ChatState> emit,
  ) async {
    final response = await sendErrorToServerUseCase(
      SendErrorParams(error: event.error, pageName: event.lastPage),
    );
    response.fold(
      (l) {
        if (kDebugMode) {
          if (kDebugMode)
            devLog(
              "${event.error.toString().substring(1, 40)}" +
                  "failed to send error to back end" +
                  "544444444444444444444444444444444444444",
            );
        }
      },
      (r) {
        if (kDebugMode)
          if (kDebugMode)
            devLog(
              "${event.error.toString().substring(1, 40)}" +
                  "success to send error to back end" +
                  "2222222222222222222222222222222222222222222222222222222222222222",
            );
      },
    );
  }

  FutureOr<void> _onChangeStatusShareProructToInitialEvent(
    ChangeStatusShareProructToInitialEvent event,
    Emitter<ChatState> emit,
  ) async {
    await Future.delayed(const Duration(seconds: 1));
    emit(
      state.copyWith(
        getSharedProductCountStatus: GetSharedProductCountStatus.init,
      ),
    );
  }

  FutureOr<void> _onIncreaseSharedProductCountOnSocialAppEvent(
    IncreaseSharedProductCountOnSocialAppEvent event,
    Emitter<ChatState> emit,
  ) async {
    emit(
      state.copyWith(
        getSharedProductCountStatus: GetSharedProductCountStatus.loading,
      ),
    );

    final response = await shareProductOnAppsUseCase(
      ShareProductOnAppsParams(
        appName: event.socialMediaName,
        productId: event.productId,
        sharedCount: event.sharedCount,
      ),
    );

    response.fold(
      (l) => emit(
        state.copyWith(
          getSharedProductCountStatus: GetSharedProductCountStatus.failure,
        ),
      ),
      (r) {
        GetIt.I<HomeBloc>().add(
          IncreaseCountShareOfProductEvent(
            productId: event.productId,
            socialMediaName: event.socialMediaName,
            product: event.product,
          ),
        );
        emit(
          state.copyWith(
            // getSharedProductCount: getSharedProductCount,
            getSharedProductCountStatus: GetSharedProductCountStatus.success,
          ),
        );
      },
    );
  }

  FutureOr<void> _onSearchTextInChatEvent(
    SearchTextInChatEvent event,
    Emitter<ChatState> emit,
  ) async {
    PaginationModel<String>? resultOfSearch =
        state.resultOfSearchTextInChat ?? const PaginationModel.init();
    List<String> listOfResultOfSearch = [];
    String currentRequestIdForAvoidPreRequest = const Uuid().v4();
    if (event.clearSearch) {
      emit(
        state.copyWith(resultOfSearchTextInChat: const PaginationModel.init()),
      );
      return;
    }

    if (kDebugMode)
      if (kDebugMode)
        devLog("%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%${resultOfSearch.items}");
    if (event.getWithPagination &&
        (resultOfSearch.hasReachedMax || resultOfSearch.offset == null)) {
      return;
    }
    if (!event.getWithPagination) {
      resultOfSearch = const PaginationModel.init();

      List<Message> messages = List.of(
        state.newSortedChatsByDate![event.channel_id]!,
      ).reversed.toList();
      messages.forEach((element) {
        if (element.messageContent?.content != null &&
            element.messageContent?.content != "") {
          if (element.messageContent!.content!.startsWith(event.searchText) &&
              element.authMessageStatus?.isDeleted != 1) {
            listOfResultOfSearch.add(element.id ?? "");
          }
        }
      });
    }
    if (kDebugMode)
      if (kDebugMode)
        devLog(
          "%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%111111111111111111111111111111${resultOfSearch.items}",
        );

    emit(
      state.copyWith(
        currentRequestIdForAvoidPreRequest: currentRequestIdForAvoidPreRequest,
        resultOfSearchTextInChat: resultOfSearch.copyWith(
          paginationStatus: PaginationStatus.loading,
          items: [...listOfResultOfSearch],
        ),
      ),
    );
    if (kDebugMode)
      if (kDebugMode)
        devLog(
          "%1112222222222222222222222%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%${state.resultOfSearchTextInChat?.items}",
        );
    final response = await searchForMessageTextInChatUseCase(
      SearchForMessageTextInChatParams(
        offset: (event.getWithPagination) ? resultOfSearch.offset ?? "0" : "0",
        searchText: event.searchText,
        channeltId: event.channel_id,
      ),
    );

    response.fold(
      (l) {
        PaginationModel<String>? resultOfSearch =
            state.resultOfSearchTextInChat ?? const PaginationModel.init();
        emit(
          state.copyWith(
            resultOfSearchTextInChat: resultOfSearch.copyWith(
              paginationStatus: PaginationStatus.failure,
            ),
          ),
        );
      },
      (r) {
        if (currentRequestIdForAvoidPreRequest !=
                state.currentRequestIdForAvoidPreRequest &&
            !event.getWithPagination) {
          return;
        }
        List<Message> messages = List.of(
          state.newSortedChatsByDate![event.channel_id]!,
        ).reversed.toList();
        PaginationModel<String>? resultOfSearch =
            state.resultOfSearchTextInChat ?? const PaginationModel.init();
        r.messagesIds?.forEach((element) {
          if (!resultOfSearch.items.contains(element) &&
              messages
                      .firstWhere(
                        (elements) => elements.id == element,
                        orElse: () => Message(
                          authMessageStatus: MessageStatus(isDeleted: 0),
                        ),
                      )
                      .authMessageStatus
                      ?.isDeleted !=
                  1) {
            resultOfSearch.items.add(element);
          }
        });
        emit(
          state.copyWith(
            resultOfSearchTextInChat: resultOfSearch.copyWith(
              paginationStatus: PaginationStatus.success,
              hasReachedMax: (r.messagesIds?.length ?? kPageSize) < kPageSize,
              offset: r.offset,
              items: [...resultOfSearch.items],
            ),
          ),
        );
        if (kDebugMode)
          if (kDebugMode)
            devLog(
              "%3333333333333333333333333333333331112222222222222222222222%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%${state.resultOfSearchTextInChat?.items}",
            );
      },
    );
  }
}
