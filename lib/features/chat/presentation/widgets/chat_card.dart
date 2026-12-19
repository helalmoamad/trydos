import 'package:flutter/foundation.dart' hide Category;
import 'dart:async';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:trydos/common/constant/design/assets_provider.dart';
import 'package:trydos/common/helper/show_message.dart';
import 'package:trydos/common/test_utils/test_var.dart';
import 'package:trydos/config/theme/my_color_scheme.dart';
import 'package:trydos/config/theme/typography.dart';
import 'package:trydos/core/utils/extensions/build_context.dart';
import 'package:trydos/core/utils/extensions/list.dart';
import 'package:trydos/core/utils/responsive_padding.dart';
import 'package:trydos/core/utils/theme_state.dart';
import 'package:trydos/features/app/blocs/app_bloc/app_bloc.dart';
import 'package:trydos/features/app/blocs/app_bloc/app_state.dart';
import 'package:trydos/features/chat/presentation/manager/chat_bloc.dart';
import 'package:trydos/features/chat/presentation/widgets/chat_widgets/no_image_widget.dart';
import 'package:trydos/features/chat/presentation/widgets/delete_chat_confirm_dialog.dart';
import 'package:trydos/features/chat/presentation/pages/chat_list_design.dart';
import 'package:trydos/features/chat/presentation/pages/conversation_design.dart';
import 'package:trydos/features/chat/presentation/widgets/chat_v2/chat_row_v2.dart';
import 'package:trydos/features/chat/presentation/widgets/chat_v2/chat_swipe_row_v2.dart';
import 'package:trydos/generated/locale_keys.g.dart';
import '../../../../common/test_utils/widgets_keys.dart';
import '../../../../common/helper/helper_functions.dart';
import '../../../../core/domin/repositories/prefs_repository.dart';
import '../../../../routes/router.dart';
import '../../../../service/language_service.dart';
import '../../../app/my_cached_network_image.dart';
import '../../../app/my_text_widget.dart';
import '../../data/models/my_chats_response_model.dart';
import '../manager/chat_event.dart';
import '../manager/chat_state.dart';
import 'package:trydos/common/helper/dev_log.dart';

class ChatCard extends StatefulWidget {
  const ChatCard({
    Key? key,
    this.index = 0,
    this.activityDescription,
    required this.chat,
    required this.thereActivity,
    this.onSendForwardMessage,
    required this.messageId,
  }) : super(key: key);
  final int index;
  final Chat chat;
  final String messageId;
  final bool thereActivity;
  final String? activityDescription;
  final Function(int receiverId, String channelId)? onSendForwardMessage;

  /// آخر محادثةٍ فُتحت — إطارُها بنفسجيّ وشريطٌ على حافّتها.
  ///
  /// مُبلِّغٌ خاصٌّ بنا لا `state.currentOpenedChatId`: ذاك يضبطه حدثُ حضورٍ
  /// من Firebase (`AddUserConntctSatuseEvent`) لا فتحُ المحادثة، فيتبدّل
  /// بتبدّل اتصال الطرف الآخر. وما نريده هنا **ما ضغط عليه المستخدم**.
  ///
  /// و`null` تعني أنه لم يفتح شيئاً بعد، فتُعلَّم الأولى افتراضاً.
  static final ValueNotifier<String?> lastOpenedV2 = ValueNotifier<String?>(
    null,
  );

  /// الصفّ المفتوحة خاناتُه الآن، أو `null`.
  ///
  /// **القائمة تملك هذا لا الصفّ**، كما في الملف: سحبُ صفٍّ يُغلق ما قبله.
  /// و`static` لأن القائمة شاشةٌ واحدة، فتمريرُ مُبلِّغٍ عبر كل بانٍ بينها
  /// وبين البطاقة لا يزيد شيئاً.
  static final ValueNotifier<String?> openRowV2 = ValueNotifier<String?>(null);

  @override
  State<ChatCard> createState() => _ChatCardState();
}

class _ChatCardState extends ThemeState<ChatCard> {
  ValueNotifier<int> typingIndicator = ValueNotifier(0);
  Timer? timer;
  final PrefsRepository _prefsRepository = GetIt.I<PrefsRepository>();
  DateTime? chatTime;
  late ChatBloc chatBloc;

  @override
  void initState() {
    chatBloc = BlocProvider.of<ChatBloc>(context);
    super.initState();
  }

  @override
  void dispose() {
    timer?.cancel();
    typingIndicator.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    chatTime = null;
    devLog('dwwdw ${widget.chat.messages}');
    if (!(widget.chat.messages.isNullOrEmpty)) {
      chatTime = widget.chat.messages!
          .firstWhere(
            (element) =>
                element.authMessageStatus!.isDeleted == 0 ||
                element.authMessageStatus!.deleteForAll!,
          )
          .createdAt!;
    }

    User? receiver = !widget.chat.channelMembers.isNullOrEmpty
        ? widget.chat.channelMembers!
              .firstWhere(
                (element) => element.userId != _prefsRepository.myChatId,
              )
              .user
        : null;

    String receiverName = HelperFunctions.getTheFirstTwoLettersOfName(
          widget.chat.channelName ?? LocaleKeys.no_channal_name.tr(),
        ),
        fullReceiverName =
            widget.chat.channelName ?? LocaleKeys.no_channal_name.tr();
    // if (receiver == null) {
    //   receiverName = 'UK';
    //   fullReceiverName = 'Unknown User';
    // } else {
    //   receiverName = receiver.contactUser == null
    //       ? receiver.name == null
    //           ? 'UK'
    //           : HelperFunctions.getTheFirstTwoLettersOfName(receiver.name!)
    //       : receiver.contactUser!.name == null
    //           ? 'UK'
    //           : HelperFunctions.getTheFirstTwoLettersOfName(
    //               receiver.contactUser!.name!);
    //   fullReceiverName = receiver.contactUser?.name ??
    //       receiver.name ??
    //       receiver.mobilePhone ??
    //       'Unknown User';
    // }
    String senderName = HelperFunctions.getTheFirstTwoLettersOfName(
      _prefsRepository.myChatName ?? LocaleKeys.no_channal_name.tr(),
    );
    devLog('meesges ${widget.chat.messages?.length}');
    devLog('meesges ${widget.chat.channelMembers?.length}');
    devLog('meesges ${widget.chat.channelName}');
    if (kDebugMode)
      devLog('_prefsRepository.myChatId ${_prefsRepository.myChatId}');

    ChannelMember? me = !widget.chat.channelMembers.isNullOrEmpty
        ? widget.chat.channelMembers?.firstWhere(
            (element) => element.userId == _prefsRepository.myChatId,
            orElse: () => ChannelMember(),
          )
        : null;
    if (me?.userId == null) {
      me = null;
    }
    // User? sender = me.user;
    // String senderName;
    // if (sender == null) {
    //   senderName = 'UK';
    // } else {
    //   senderName = sender.name == null
    //       ? 'UK'
    //       : HelperFunctions.getTheFirstTwoLettersOfName(sender.name!);
    // }
    if (widget.thereActivity && timer == null) {
      timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (typingIndicator.value == 5) {
          typingIndicator.value = 0;
        } else {
          typingIndicator.value++;
        }
      });
    } else if (!widget.thereActivity && timer != null) {
      // كان يبدأ مع أوّل نشاطٍ ولا يقف إلّا بزوال الصفّ: مؤقّتٌ في الثانية
      // لكلّ صفٍّ مرّ به نشاطٌ يوماً، يبقى يدقّ ما دامت القائمةُ مفتوحة.
      timer?.cancel();
      timer = null;
      typingIndicator.value = 0;
    }
    String messageType = '';
    bool isDeleteForAll = false;
    bool deleteFromMyId = false;
    if (widget.chat.messages?.length != 0) {
      messageType = (widget.chat.messages!.first.messageType?.name).toString();
      if (widget.chat.messages!.first.authMessageStatus!.isDeleted == 1) {
        deleteFromMyId =
            !(widget.chat.messages!.first.authMessageStatus!.deleteForAll ??
                false);
        isDeleteForAll =
            (widget.chat.messages!.first.authMessageStatus!.deleteForAll ??
            false);
      }
    }
    // الصفّ بالتصميم الجديد — [ChatRowFaceV2] فوق [ChatSwipeRowV2].
    //
    // الأفعال الخمسة هي أفعال `Slidable` القديمة نفسها بأحداثها نفسها، ولم
    // يتغيّر منها شيء: الترتيب والكلمات والأرقام وحدها من الملف.
    if (kChatDesignV2) {
      return ValueListenableBuilder<String?>(
        valueListenable: ChatCard.openRowV2,
        builder: (context, openId, _) => ValueListenableBuilder<String?>(
          valueListenable: ChatCard.lastOpenedV2,
          builder: (context, openedId, _) {
            final String id = widget.chat.id.toString();
            return ChatSwipeRowV2(
              active: openId == id,
              onActivate: () => ChatCard.openRowV2.value = id,
              onRelease: () {},
              onRest: () {
                if (ChatCard.openRowV2.value == id) {
                  ChatCard.openRowV2.value = null;
                }
              },
              onOpen: () => _openChatV2(
                receiverName: receiverName,
                fullReceiverName: fullReceiverName,
                senderName: senderName,
                receiver: receiver,
              ),
              onAct: (a) => _actV2(a, me),
              labelOf: (a) => _labelV2(a, me),
              child: ChatRowFaceV2(
                name: fullReceiverName,
                time: chatTime == null
                    ? ''
                    : (!chatTime!.isUtc
                          ? HelperFunctions.getDateInFormat(chatTime!)
                          : HelperFunctions.getZonedDateInFormat(chatTime!)),
                preview: _previewTextV2(
                  messageType: messageType,
                  isDeleteForAll: isDeleteForAll,
                  deleteFromMyId: deleteFromMyId,
                ),
                photo: _photoV2(receiver),
                initials: receiver?.photoPath == null ? receiverName : null,
                selected: (openedId ?? _defaultSelectedIdV2()) == id,
                pinned: me?.pin == 1,
                muted: me?.mute == 1,
                typing: widget.thereActivity,
                typingLabel: widget.activityDescription ?? '',
                unread: widget.chat.totalUnreadMessageCount ?? 0,
                mark: _markV2(),
                sendLines: _sendLinesV2(),
                previewIcon: _previewIconV2(messageType, isDeleteForAll),
              ),
            );
          },
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: widget.index == 0 ? 0 : 0.4,
          color: const Color(0xffC8C7CC),
          margin: HWEdgeInsetsDirectional.only(start: 94),
        ),
        //todo
        SizedBox(
          height: 100.h,
          width: 1.sw,
          child: InkWell(
            onTap: () {
              //                if(state.)
              //todo (future update) call just when The totalUnreadMessage one or more
              // if (widget.onSendForwardMessage != null) {
              //   Navigator.of(context)
              //     ..pop()
              //     ..pop();
              // }
              chatBloc.add(
                ChangeGlobalUsedVariablesInBloc(
                  currentOpenedChatId: widget.chat.id,
                ),
              );
              widget.onSendForwardMessage?.call(
                widget.chat.channelMembers!
                    .firstWhere(
                      (element) =>
                          element.userId != GetIt.I<PrefsRepository>().myChatId,
                    )
                    .userId!,
                widget.chat.id.toString(),
              );
              context.go(
                GRouter.config.applicationRoutes.kSinglePageChatPagePath +
                    '?chatId=${widget.chat.id!.toString()}&data_length=${widget.chat.messages!.length}&receiverName=$receiverName&fullReceiverName=${fullReceiverName}&receiverPhone=${receiver?.mobilePhone ?? 'Uo Number'}&senderName=${senderName}&receiverPhoto=${receiver?.photoPath}&senderPhoto=${_prefsRepository.myChatPhoto}',
              );
            },
            child: Slidable(
              endActionPane: ActionPane(
                extentRatio: 0.645,
                motion: const ScrollMotion(),
                children: [
                  SlidableActionWidget(
                    text: widget.chat.isArchivedForMe(_prefsRepository.myChatId)
                        ? LocaleKeys.un_archive.tr()
                        : LocaleKeys.archive.tr(),
                    onTap: () {
                      chatBloc.add(
                        ArchiveChatEvent(
                          channelId: widget.chat.id!,
                          archived: !widget.chat.isArchivedForMe(
                            _prefsRepository.myChatId,
                          ),
                        ),
                      );
                    },
                    backgroundColor: const Color(0xffF0F0F0),
                    foregroundColor: colorScheme.grey200,
                    iconUrl: AppAssets.archiveSvg,
                  ),
                  SlidableActionWidget(
                    key: TestVariables.kTestMode
                        ? Key(
                            '${WidgetsKeys.deleteChatConversationIconKey}${widget.index}',
                          )
                        : null,
                    text: LocaleKeys.delete.tr(),
                    onTap: () async {
                      if (double.tryParse(widget.chat.id!) == null) {
                        showWarningMessage(
                          context,
                          'You Can\'t remove this Chat at This Time',
                        );
                        return;
                      }
                      // الحذف يمسح الدردشة من السيرفر ولا رجعة فيه.
                      if (!await confirmDeleteChat(context)) return;
                      chatBloc.add(DeleteChatEvent(channelId: widget.chat.id!));
                    },
                    backgroundColor: const Color(0xffFFE8E8),
                    foregroundColor: const Color(0xffFA6868),
                    iconUrl: AppAssets.binSvg,
                  ),
                  SlidableActionWidget(
                    text: me?.mute == 0
                        ? LocaleKeys.mute.tr()
                        : LocaleKeys.un_mute.tr(),
                    onTap: () {
                      chatBloc.add(
                        ChangeChatPropertyEvent(
                          channelId: widget.chat.id!,
                          memberId: me!.id!,
                          userId: _prefsRepository.myChatId!,
                          mute: 1 - (me.mute ?? 0),
                        ),
                      );
                    },
                    backgroundColor: const Color(0xffF6F5FD),
                    foregroundColor: const Color(0xffC4C2C2),
                    iconUrl: me?.mute == 1
                        ? AppAssets.unMuteSvg
                        : AppAssets.muteSvg,
                  ),
                ],
              ),

              // The end action pane is the one at the right or the bottom side.
              startActionPane: ActionPane(
                extentRatio: 0.43,
                motion: const ScrollMotion(),
                children: [
                  // زرّ واحد يقلب الحالتين، كجيرانه (تثبيت/كتم/أرشفة): محادثة
                  // فيها غير مقروء تُقرأ، ومقروءة تُعلَّم كغير مقروءة.
                  SlidableActionWidget(
                    text: (widget.chat.totalUnreadMessageCount ?? 0) > 0
                        ? LocaleKeys.read.tr()
                        : LocaleKeys.mark_as_unread.tr(),
                    onTap: () {
                      final String channelId = widget.chat.id!.toString();
                      if ((widget.chat.totalUnreadMessageCount ?? 0) > 0) {
                        chatBloc.add(ReadAllMessagesEvent(channelId));
                      } else {
                        chatBloc.add(MarkChatUnreadEvent(channelId: channelId));
                      }
                    },
                    backgroundColor: const Color(0xffFCF6EF),
                    foregroundColor: colorScheme.grey200,
                    iconUrl: AppAssets.unreadSvg,
                  ),
                  SlidableActionWidget(
                    text: me?.pin == 0
                        ? LocaleKeys.pin.tr()
                        : LocaleKeys.un_pin.tr(),
                    onTap: () {
                      if (chatBloc.state.pinnedChats.length == 3 &&
                          me?.pin == 0) {
                        showWarningMessage(
                          context,
                          LocaleKeys.you_can_have_at_most_3_pinned.tr(),
                        );
                        return;
                      }
                      chatBloc.add(
                        ChangeChatPropertyEvent(
                          channelId: widget.chat.id!,
                          pin: 1 - (me?.pin ?? 0),
                          userId: _prefsRepository.myChatId!,
                          memberId: me!.id!,
                        ),
                      );
                    },
                    backgroundColor: const Color(0xffEFF8FF),
                    foregroundColor: colorScheme.grey200,
                    iconUrl: AppAssets.pinSvg,
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Container(
                    padding: HWEdgeInsets.only(left: 15.w, right: 10.w),
                    color: colorScheme.white,
                    child: Row(
                      children: [
                        receiver?.photoPath != null
                            ? BlocBuilder<AppBloc, AppState>(
                                builder: (context, state) {
                                  return Container(
                                    decoration: BoxDecoration(
                                      boxShadow: widget.thereActivity
                                          ? [
                                              BoxShadow(
                                                color: const Color(0xff007CFF)
                                                    // ignore: deprecated_member_use
                                                    .withOpacity(0.16),
                                                offset: const Offset(0, 3),
                                                blurRadius: 6,
                                              ),
                                            ]
                                          : null,
                                      border: widget.thereActivity
                                          ? Border.all(
                                              color: const Color(0xff007CFF),
                                            )
                                          : null,
                                      borderRadius: BorderRadius.circular(12.0),
                                    ),
                                    child: MyCachedNetworkImage(
                                      imageUrl:
                                          ("${dotenv.env['Media_S3_Server']}" +
                                          receiver?.photoPath),
                                      imageFit: BoxFit.cover,
                                      height: 80.h,
                                      width: 60.w,
                                    ),
                                  );
                                },
                              )
                            : NoImageWidget(
                                width: 60.w,
                                height: 80.h,
                                textStyle: context.textTheme.bodyMedium?.bq
                                    .copyWith(
                                      color: const Color(0xff6638FF),
                                      letterSpacing: 0.18,
                                      height: 1.33,
                                    ),
                                thereActivity: widget.thereActivity,
                                name: receiverName,
                              ),
                        18.horizontalSpace,
                        Flexible(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Row(
                                  children: [
                                    MyTextWidget(
                                      fullReceiverName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.bodyMedium?.rq.copyWith(
                                        height: 1.33,
                                        color: const Color(0xff505050),
                                      ),
                                    ),
                                    const Spacer(),
                                    if (chatTime == null)
                                      const SizedBox.shrink()
                                    else
                                      BlocConsumer<ChatBloc, ChatState>(
                                        listener: (context, state) {},
                                        builder: (context, state) {
                                          return MyTextWidget(
                                            !chatTime!.isUtc
                                                ? HelperFunctions.getDateInFormat(
                                                    chatTime!,
                                                  )
                                                : HelperFunctions.getZonedDateInFormat(
                                                    chatTime!,
                                                  ),
                                            maxLines: 1,
                                            style: textTheme.titleSmall?.lq
                                                .copyWith(
                                                  fontSize: 12,
                                                  height: 1.1,
                                                  color: colorScheme.grey200,
                                                ),
                                          );
                                        },
                                      ),
                                    30.horizontalSpace,
                                  ],
                                ),
                              ),
                              7.verticalSpace,
                              Flexible(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (widget.thereActivity) ...{
                                      //                                        Transform.translate(
                                      //                                          offset: const Offset(0, 3),
                                      //                                          child: Transform(
                                      //                                            alignment: Alignment.center,
                                      //                                            transform: (Matrix4.identity()
                                      //                                              ..scale(
                                      //                                                  LanguageService.languageCode ==
                                      //                                                          'ar'
                                      //                                                      ? -1.0
                                      //                                                      : 1.0,
                                      //                                                  1.0,
                                      //                                                  1.0)),
                                      //                                            child:
                                      SvgPicture.asset(
                                        AppAssets.messageReadArrowSvg,
                                        height: 12.h,
                                        width: 12.w,
                                      ),
                                      //                                            ,
                                      //                                          ),
                                      //                                        )
                                      7.horizontalSpace,
                                    },
                                    Flexible(
                                      child: SizedBox(
                                        height: widget.thereActivity ? 33 : 51,
                                        child:
                                            (widget.chat.messages?.isEmpty ??
                                                true &&
                                                    widget.chat.messages !=
                                                        null)
                                            ? const SizedBox.shrink()
                                            : Row(
                                                children: [
                                                  if (widget
                                                              .chat
                                                              .messages!
                                                              .first
                                                              .messageType
                                                              ?.name !=
                                                          'VoiceCall' &&
                                                      widget
                                                              .chat
                                                              .messages!
                                                              .first
                                                              .messageType
                                                              ?.name !=
                                                          'VideoCall')
                                                    BlocBuilder<
                                                      ChatBloc,
                                                      ChatState
                                                    >(
                                                      builder: (context, state) {
                                                        if (widget
                                                                .chat
                                                                .messages!
                                                                .first
                                                                .senderUserId ==
                                                            _prefsRepository
                                                                .myChatId) {
                                                          Message lastMessage =
                                                              [
                                                                    ...state
                                                                        .chats,
                                                                    ...state
                                                                        .pinnedChats,
                                                                  ]
                                                                  .firstWhere(
                                                                    (element) =>
                                                                        element
                                                                            .id ==
                                                                        widget
                                                                            .chat
                                                                            .id,
                                                                    orElse: () =>
                                                                        Chat(
                                                                          messages:
                                                                              [],
                                                                        ),
                                                                  )
                                                                  .messages!
                                                                  .firstWhere(
                                                                    (element) =>
                                                                        element.authMessageStatus!.isDeleted ==
                                                                            0 ||
                                                                        element
                                                                            .authMessageStatus!
                                                                            .deleteForAll!,
                                                                    orElse: () =>
                                                                        Message(
                                                                          id: '-1',
                                                                        ),
                                                                  );
                                                          if (lastMessage.id ==
                                                              '-1') {
                                                            return const SizedBox.shrink();
                                                          }
                                                          MessageStatus? status;
                                                          if (int.tryParse(
                                                                lastMessage.id
                                                                    .toString(),
                                                              ) !=
                                                              null) {
                                                            status = lastMessage
                                                                .messageStatus!
                                                                .firstWhere(
                                                                  (element) =>
                                                                      element
                                                                          .userId !=
                                                                      _prefsRepository
                                                                          .myChatId,
                                                                );
                                                          }
                                                          return lastMessage
                                                                  .authMessageStatus!
                                                                  .deleteForAll!
                                                              ? const SizedBox.shrink()
                                                              : SvgPicture.asset(
                                                                  (state.currentMessage.contains(
                                                                        lastMessage
                                                                            .id,
                                                                      ))
                                                                      ? AppAssets
                                                                            .sandClockSvg
                                                                      : (state
                                                                            .currentFailedMessage
                                                                            .contains(
                                                                              lastMessage.id,
                                                                            ))
                                                                      ? AppAssets
                                                                            .messageFailedSvg
                                                                      : status?.isWatched ??
                                                                            false
                                                                      ? AppAssets
                                                                            .messageReadArrowSvg
                                                                      : status?.isReceived ==
                                                                            1
                                                                      ? AppAssets
                                                                            .messageDeliveredArrowSvg
                                                                      : AppAssets
                                                                            .messageSentArrowSvg,
                                                                  width: 10.sp,
                                                                  height: 10.sp,
                                                                );
                                                        } else
                                                          return const SizedBox.shrink();
                                                      },
                                                    ),
                                                  const Padding(
                                                    padding: EdgeInsets.only(
                                                      left: 5,
                                                    ),
                                                  ),
                                                  if ((widget.chat.messages
                                                              ?.firstWhere(
                                                                (element) =>
                                                                    element
                                                                            .authMessageStatus!
                                                                            .isDeleted ==
                                                                        0 ||
                                                                    element
                                                                        .authMessageStatus!
                                                                        .deleteForAll!,
                                                              )
                                                              .mediaMessageContent
                                                              ?.isNotEmpty ??
                                                          false) ||
                                                      (widget.chat.messages
                                                              ?.firstWhere(
                                                                (element) =>
                                                                    element
                                                                            .authMessageStatus!
                                                                            .isDeleted ==
                                                                        0 ||
                                                                    element
                                                                        .authMessageStatus!
                                                                        .deleteForAll!,
                                                              )
                                                              .file !=
                                                          null) ||
                                                      messageType.contains(
                                                        'Call',
                                                      )) ...{
                                                    isDeleteForAll
                                                        ? const SizedBox.shrink()
                                                        : SvgPicture.asset(
                                                            messageType ==
                                                                    'ImageMessage'
                                                                ? AppAssets
                                                                      .lastMessageImageSvg
                                                                : messageType ==
                                                                      'VideoMessage'
                                                                ? AppAssets
                                                                      .lastMessageVideoSvg
                                                                : messageType ==
                                                                      'FileMessage'
                                                                ? AppAssets
                                                                      .documentSvg
                                                                : messageType ==
                                                                      'VoiceCall'
                                                                ? AppAssets
                                                                      .missedCallInChatSvg
                                                                : messageType ==
                                                                      'VideoCall'
                                                                ? AppAssets
                                                                      .missedVideoCallInChatSvg
                                                                : AppAssets
                                                                      .lastMessageAudioSvg,
                                                            width: 20.w,
                                                            height: 20.h,
                                                            // ignore: deprecated_member_use
                                                            color:
                                                                messageType
                                                                    .contains(
                                                                      'Call',
                                                                    )
                                                                ? colorScheme.grey200
                                                                  // ignore: deprecated_member_use
                                                                  .withOpacity(
                                                                    0.6,
                                                                  )
                                                                : null,
                                                          ),
                                                    !isDeleteForAll
                                                        ? 10.horizontalSpace
                                                        : const SizedBox.shrink(),
                                                  },
                                                  Flexible(
                                                    flex: 2,
                                                    child: MyTextWidget(
                                                      isDeleteForAll
                                                          ? deleteFromMyId
                                                                ? LocaleKeys
                                                                      .you_have_deleted_this_message
                                                                      .tr()
                                                                : LocaleKeys
                                                                      .this_message_has_been_deleted
                                                                      .tr()
                                                          : messageType !=
                                                                'TextMessage'
                                                          ? messageType !=
                                                                    'ShareProduct'
                                                                ? (messageType ==
                                                                          'ImageMessage'
                                                                      ? LocaleKeys
                                                                            .photo
                                                                            .tr()
                                                                      : messageType ==
                                                                            'VideoMessage'
                                                                      ? LocaleKeys
                                                                            .vvideo
                                                                            .tr()
                                                                      : messageType ==
                                                                            'FileMessage'
                                                                      ? LocaleKeys
                                                                            .file
                                                                            .tr()
                                                                      : messageType ==
                                                                            'VoiceCall'
                                                                      ? LocaleKeys
                                                                            .voice_call
                                                                            .tr()
                                                                      : messageType ==
                                                                            'VideoCall'
                                                                      ? LocaleKeys
                                                                            .video_call
                                                                            .tr()
                                                                      : LocaleKeys
                                                                            .voice
                                                                            .tr())
                                                                : widget
                                                                          .chat
                                                                          .messages
                                                                          ?.firstWhere(
                                                                            (
                                                                              element,
                                                                            ) =>
                                                                                element.authMessageStatus?.isDeleted ==
                                                                                0,
                                                                          )
                                                                          .shareProductContent
                                                                          ?.productName ??
                                                                      ""
                                                          : widget
                                                                .chat
                                                                .messages!
                                                                .firstWhere(
                                                                  (element) =>
                                                                      element
                                                                          .authMessageStatus!
                                                                          .isDeleted ==
                                                                      0,
                                                                )
                                                                .messageContent!
                                                                .content
                                                                .toString(),
                                                      maxLines:
                                                          widget.thereActivity
                                                          ? 1
                                                          : 3,
                                                      textAlign:
                                                          TextAlign.start,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: textTheme
                                                          .titleSmall
                                                          ?.lq
                                                          .copyWith(
                                                            fontSize: 12,
                                                            height: 1.1,
                                                            color: colorScheme
                                                                .grey200,
                                                          ),
                                                    ),
                                                  ),
                                                  const Spacer(),
                                                ],
                                              ),
                                      ),
                                    ),
                                    28.horizontalSpace,
                                    Row(
                                      children: [
                                        if (((widget
                                                        .chat
                                                        .totalUnreadMessageCount ??
                                                    0)) >
                                                0 &&
                                            widget
                                                    .chat
                                                    .totalUnreadMessageCount !=
                                                null) ...{
                                          SvgPicture.asset(
                                            AppAssets.singleChatFilledActiveSvg,
                                            height: 15.h,
                                            width: 15.w,
                                          ),
                                          10.horizontalSpace,
                                          MyTextWidget(
                                            (widget
                                                    .chat
                                                    .totalUnreadMessageCount!)
                                                .toString(),
                                            maxLines: 1,
                                            style: textTheme.titleMedium?.rq
                                                .copyWith(
                                                  color: const Color(
                                                    0xff007CFF,
                                                  ),
                                                ),
                                          ),
                                        },
                                        25.horizontalSpace,
                                        Transform(
                                          alignment: Alignment.center,
                                          transform: (Matrix4.identity()
                                            // ignore: deprecated_member_use
                                            ..scale(
                                              LanguageService.languageCode ==
                                                      'ar'
                                                  ? -1.0
                                                  : 1.0,
                                              1.0,
                                              1.0,
                                            )),
                                          child: SvgPicture.asset(
                                            AppAssets.forwardArrowRight,
                                            width: 3.w,
                                            height: 12.h,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              if (widget.thereActivity) ...{
                                Row(
                                  children: [
                                    MyTextWidget(
                                      widget.activityDescription!.substring(
                                        0,
                                        widget.activityDescription!.length - 3,
                                      ),
                                      maxLines: 1,
                                      style: textTheme.titleMedium?.rq.copyWith(
                                        color: const Color(0xff007CFF),
                                      ),
                                    ),
                                    8.horizontalSpace,
                                    //                                      Transform.translate(
                                    //                                        offset: const Offset(0, 1),
                                    //                                        child:
                                    //                                        ,
                                    //                                      )
                                    ValueListenableBuilder<int>(
                                      valueListenable: typingIndicator,
                                      builder: (context, activeIndex, _) {
                                        return SizedBox(
                                          width: 50.w,
                                          height: 5.h,
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: List.generate(
                                              6,
                                              (index) => Container(
                                                width: 5,
                                                height: 5,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: activeIndex == index
                                                      ? const Color(0xff007cff)
                                                      : colorScheme.white,
                                                  border: Border.all(
                                                    color: const Color(
                                                      0xff007cff,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              },
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    right: LanguageService.languageCode != 'ar' ? 10.sp : null,
                    left: LanguageService.languageCode == 'ar' ? 10.sp : null,
                    bottom: 10.sp,
                    child: Row(
                      children: [
                        if (me?.pin == 1) ...{
                          SvgPicture.asset(
                            AppAssets.pinSvg,
                            width: 20.w,
                            height: 20.h,
                          ),
                        },
                        if (me?.mute == 1) ...{
                          10.horizontalSpace,
                          SvgPicture.asset(
                            AppAssets.muteSvg,
                            width: 20.w,
                            height: 20.h,
                          ),
                        },
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// علامةُ التسليم أوّلَ المعاينة — وهي **لآخر رسالةٍ أرسلتُها أنا** وحدها.
  ///
  /// > المعاينة تبدأ بـ`|` ثخينة (أُرسلت، والمعاينة رمادية)، أو `||` (وصلت)،
  /// > أو `||` زرقاء (قُرئت).
  ///
  /// وآخرُ رسالةٍ من المحادث لا علامةَ لها: لستُ أنا من ينتظر تسليمها.
  ChatRowMarkV2? _markV2() {
    final Message? last = widget.chat.messages
        ?.where((e) => e.authMessageStatus?.isDeleted == 0)
        .firstOrNull;
    if (last == null) return null;
    if (last.senderUserId != _prefsRepository.myChatId) return null;

    final MessageStatus? st = last.authMessageStatus;
    if (st?.isWatched ?? false) return ChatRowMarkV2.read;
    if ((st?.isReceived ?? 0) == 1) return ChatRowMarkV2.delivered;
    return ChatRowMarkV2.sent;
  }

  /// أسطر «أرسِل …» — لمحادثةٍ لا رسالة فيها بعد.
  ///
  /// > «Send Photo» بعلامتها 15 عند (90، 36)، ومن x=227 أسطرُ الصوت والفيديو
  /// > والملفّ والموقع — **حتى تصير للمحادثة رسالةٌ تُعايَن**.
  ///
  /// فمتى وصلت أوّل رسالة حلّت معاينتُها محلَّها، وهو ما يفعله الملف بشرطه
  /// `row.attachments && row.preview === undefined`.
  List<ChatSendLineV2> _sendLinesV2() {
    final bool hasMessage =
        widget.chat.messages?.any((e) => e.authMessageStatus?.isDeleted == 0) ??
        false;
    if (hasMessage) return const [];
    return [
      (icon: 'chatSendPhoto', label: LocaleKeys.send_photo.tr()),
      (icon: 'chatSendVoice', label: LocaleKeys.send_voice.tr()),
      (icon: 'chatSendVideo', label: LocaleKeys.send_video.tr()),
      (icon: 'chatSendFile', label: LocaleKeys.send_file.tr()),
      (icon: 'chatSendLocation', label: LocaleKeys.send_location.tr()),
    ];
  }

  /// علامةُ نوع المعاينة حين تكون آخرُ رسالةٍ وسيطاً.
  ///
  /// هي علامات أسطر «أرسِل …» نفسها — فنوعُ الرسالة واحدٌ في الحالين، ولا
  /// معنى لعلامتين لشيءٍ واحد. ونصٌّ أو منتجٌ أو رسالةٌ محذوفة: لا علامة.
  String? _previewIconV2(String messageType, bool isDeleteForAll) {
    if (isDeleteForAll) return null;
    return switch (messageType) {
      'ImageMessage' => 'chatSendPhoto',
      'VideoMessage' => 'chatSendVideo',
      'FileMessage' => 'chatSendFile',
      'VoiceMessage' => 'chatSendVoice',
      'LocationMessage' => 'chatSendLocation',
      _ => null,
    };
  }

  /// المحادثة المعلَّمة حين لم يفتح المستخدم شيئاً بعد: **الأولى**.
  ///
  /// المثبَّتة أوّلاً إن وُجدت، وإلّا أوّل المحادثات — أي أوّل صفٍّ يراه
  /// المستخدم على الشاشة. ومعرّفٌ واحد لا `index == 0`: القائمتان منفصلتان
  /// وكلتاهما تبدأ بصفرٍ، فيُعلَّم صفّان.
  String? _defaultSelectedIdV2() {
    final ChatState s = chatBloc.state;
    final List<Chat> first = s.pinnedChats.isNotEmpty ? s.pinnedChats : s.chats;
    return first.isEmpty ? null : first.first.id?.toString();
  }

  /// صورة المحادث في الصفّ. وبلا صورةٍ يرسم [RowPhotoV2] حرفَي اسمه.
  Widget _photoV2(User? receiver) {
    final String? path = receiver?.photoPath;
    if (path == null) return const SizedBox.shrink();
    return MyCachedNetworkImage(
      imageUrl: path.contains('media_server')
          ? path
          : '${dotenv.env['Media_S3_Server']}$path',
      imageFit: BoxFit.cover,
      width: ChatListDesign.photoW.w,
      height: ChatListDesign.photoH.h,
      // بلا تدويرٍ داخليّ: [RowPhotoV2] يقصّ بنصف قطر 15، وتدويران مختلفان
      // يتركان فجواتٍ بيضاء عند الأطراف.
      radius: 0,
    );
  }

  /// كلمات المعاينة — نفس سلسلة شروط الصفّ القديم، مستخرجةً لأن
  /// [ChatRowFaceV2] يأخذ نصّاً لا شجرة ودجات.
  String _previewTextV2({
    required String messageType,
    required bool isDeleteForAll,
    required bool deleteFromMyId,
  }) {
    if (isDeleteForAll) {
      return deleteFromMyId
          ? LocaleKeys.you_have_deleted_this_message.tr()
          : LocaleKeys.this_message_has_been_deleted.tr();
    }
    final Message? last = widget.chat.messages
        ?.where((e) => e.authMessageStatus?.isDeleted == 0)
        .firstOrNull;
    if (messageType == 'TextMessage') {
      return last?.messageContent?.content?.toString() ?? '';
    }
    if (messageType == 'ShareProduct') {
      return last?.shareProductContent?.productName ?? '';
    }
    return switch (messageType) {
      'ImageMessage' => LocaleKeys.photo.tr(),
      'VideoMessage' => LocaleKeys.vvideo.tr(),
      'FileMessage' => LocaleKeys.file.tr(),
      'VoiceCall' => LocaleKeys.voice_call.tr(),
      'VideoCall' => LocaleKeys.video_call.tr(),
      _ => LocaleKeys.voice.tr(),
    };
  }

  /// كلمة الخانة — تنقلب بحالة المحادثة كما في الصفّ القديم.
  String _labelV2(ChatSwipeActionV2 a, ChannelMember? me) => switch (a) {
    ChatSwipeActionV2.mute =>
      me?.mute == 0 ? LocaleKeys.mute.tr() : LocaleKeys.un_mute.tr(),
    ChatSwipeActionV2.delete => LocaleKeys.delete.tr(),
    ChatSwipeActionV2.archive =>
      widget.chat.isArchivedForMe(_prefsRepository.myChatId)
          ? LocaleKeys.un_archive.tr()
          : LocaleKeys.archive.tr(),
    ChatSwipeActionV2.unread =>
      (widget.chat.totalUnreadMessageCount ?? 0) > 0
          ? LocaleKeys.read.tr()
          : LocaleKeys.mark_as_unread.tr(),
    ChatSwipeActionV2.pin =>
      me?.pin == 0 ? LocaleKeys.pin.tr() : LocaleKeys.un_pin.tr(),
  };

  /// الأفعال الخمسة بأحداثها — هي أحداث `Slidable` القديمة بلا تغيير.
  void _actV2(ChatSwipeActionV2 a, ChannelMember? me) {
    switch (a) {
      case ChatSwipeActionV2.archive:
        chatBloc.add(
          ArchiveChatEvent(
            channelId: widget.chat.id!,
            archived: !widget.chat.isArchivedForMe(_prefsRepository.myChatId),
          ),
        );
      case ChatSwipeActionV2.delete:
        chatBloc.add(DeleteChatEvent(channelId: widget.chat.id!));
      case ChatSwipeActionV2.mute:
        if (me?.id == null) return;
        chatBloc.add(
          ChangeChatPropertyEvent(
            channelId: widget.chat.id!,
            memberId: me!.id!,
            userId: _prefsRepository.myChatId!,
            mute: 1 - (me.mute ?? 0),
          ),
        );
      case ChatSwipeActionV2.unread:
        // فيها غير مقروء تُقرأ، ومقروءة تُعلَّم كغير مقروءة — حدثان لا واحد.
        final String channelId = widget.chat.id.toString();
        if ((widget.chat.totalUnreadMessageCount ?? 0) > 0) {
          chatBloc.add(ReadAllMessagesEvent(channelId));
        } else {
          chatBloc.add(MarkChatUnreadEvent(channelId: channelId));
        }
      case ChatSwipeActionV2.pin:
        // ثلاثُ مثبَّتاتٍ على الأكثر — الحدّ نفسه الذي يحرسه الصفّ القديم.
        if (chatBloc.state.pinnedChats.length == 3 && me?.pin == 0) {
          showWarningMessage(
            context,
            LocaleKeys.you_can_have_at_most_3_pinned.tr(),
          );
          return;
        }
        if (me?.id == null) return;
        chatBloc.add(
          ChangeChatPropertyEvent(
            channelId: widget.chat.id!,
            memberId: me!.id!,
            userId: _prefsRepository.myChatId!,
            pin: 1 - (me.pin ?? 0),
          ),
        );
    }
  }

  /// فتح المحادثة — نفس مسار النقر القديم حرفاً بحرف.
  void _openChatV2({
    required String receiverName,
    required String fullReceiverName,
    required String senderName,
    required User? receiver,
  }) {
    ChatCard.lastOpenedV2.value = widget.chat.id.toString();
    chatBloc.add(
      ChangeGlobalUsedVariablesInBloc(currentOpenedChatId: widget.chat.id),
    );
    widget.onSendForwardMessage?.call(
      widget.chat.channelMembers!
          .firstWhere((e) => e.userId != GetIt.I<PrefsRepository>().myChatId)
          .userId!,
      widget.chat.id.toString(),
    );
    context.go(
      '${GRouter.config.applicationRoutes.kSinglePageChatPagePath}'
      '?chatId=${widget.chat.id}'
      '&data_length=${widget.chat.messages?.length ?? 0}'
      '&receiverName=$receiverName'
      '&fullReceiverName=$fullReceiverName'
      '&receiverPhone=${receiver?.mobilePhone ?? 'Uo Number'}'
      '&senderName=$senderName'
      '&receiverPhoto=${receiver?.photoPath}'
      '&senderPhoto=${_prefsRepository.myChatPhoto}',
    );
  }
}

class SlidableActionWidget extends StatelessWidget {
  const SlidableActionWidget({
    Key? key,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.iconUrl,
    required this.onTap,
    required this.text,
  }) : super(key: key);
  final Color backgroundColor;
  final Color foregroundColor;
  final String iconUrl;
  final String text;
  final void Function() onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        onTap.call();
        Slidable.of(context)?.close();
      },
      child: Container(
        width: 85.w,
        height: 92.h,
        margin: HWEdgeInsets.all(4.r),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(20.0),
          border: Border.all(width: 0.5, color: const Color(0xffd3d3d3)),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset(iconUrl, width: 25.h, height: 25.h),
              8.verticalSpace,
              MyTextWidget(
                text,
                style: context.textTheme.titleMedium?.rq.copyWith(
                  color: foregroundColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
