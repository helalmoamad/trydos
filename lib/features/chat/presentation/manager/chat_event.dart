import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:trydos/features/home/data/models/get_product_listing_without_filters_model.dart';

import '../../data/models/my_chats_response_model.dart';

abstract class ChatEvent extends Equatable {
  const ChatEvent();
}

class LoadWidthAndHeightForImage extends ChatEvent {
  final File file;
  final int message_id;
  final int channel_id;

  LoadWidthAndHeightForImage({
    required this.channel_id,
    required this.message_id,
    required this.file,
  });

  @override
  // TODO: implement props
  List<Object?> get props => [];
}

class SearchTextInChatEvent extends ChatEvent {
  final String searchText;
  final String channel_id;
  final bool getWithPagination;
  final bool clearSearch;
  SearchTextInChatEvent({
    required this.channel_id,
    required this.searchText,
    this.clearSearch = false,
    this.getWithPagination = false,
  });

  @override
  // TODO: implement props
  List<Object?> get props => [];
}

class ClearChatEvent extends ChatEvent {
  const ClearChatEvent();
  @override
  // TODO: implement props
  List<Object?> get props => [];
}

class CreateUserEvent extends ChatEvent {
  final String? name;
  final String? mobilePhone;
  final String? password;

  const CreateUserEvent({this.name, this.mobilePhone, this.password});

  @override
  // TODO: implement props
  List<Object?> get props => [name, mobilePhone, password];
}

class LoginEvent extends ChatEvent {
  final String? mobilePhone;
  final String? password;

  const LoginEvent({this.mobilePhone, this.password});

  @override
  // TODO: implement props
  List<Object?> get props => [mobilePhone, password];
}

class GetContactsEvent extends ChatEvent {
  const GetContactsEvent();

  @override
  // TODO: implement props
  List<Object?> get props => [];
}

class ReadAllMessagesEvent extends ChatEvent {
  final String channelId;

  const ReadAllMessagesEvent(this.channelId);

  @override
  // TODO: implement props
  List<Object?> get props => [channelId];
}

class GetOrderRecipientIdEvent extends ChatEvent {
  final String originalUserId;
  final String orderId;
  final bool changeStatusToInit;
  final String? parentOrderId;
  const GetOrderRecipientIdEvent({
    required this.originalUserId,
    required this.orderId,
    this.parentOrderId,
    this.changeStatusToInit = false,
  });

  @override
  // TODO: implement props
  List<Object?> get props => [originalUserId, orderId, changeStatusToInit];
}

class UpdateProfileInChatEvent extends ChatEvent {
  final String userId;
  final String phone;
  final String photo;
  final String name;

  const UpdateProfileInChatEvent({
    required this.userId,
    required this.name,
    required this.phone,
    required this.photo,
  });

  @override
  // TODO: implement props
  List<Object?> get props => [userId, photo, phone, name];
}

class GetChatsEvent extends ChatEvent {
  final Chat? chatToNavigateFromTerminated;
  final SenderInfo? senderInfo;
  final DateTime? timeStamp;
  final int? limit;
  final bool? getWithPagination;
  final int? messagesLimit;

  /// تحديثٌ **لا يجوز إسقاطه** — يُطلب لأنّ شيئاً تبدّل عند الخادم.
  ///
  /// ولجلب المحادثات حارسان يُسقطان الطلبَ في حالتين: أن يكون جلبٌ آخرُ
  /// جارياً، وأن تكون رسالةٌ تُرسَل أو تَرِد فيُهمَل الردُّ كلُّه. وهما
  /// مقبولان لتحديثٍ دوريٍّ يُعوَّض بما بعده، ولا يصحّان لحدثٍ يحمل خبراً لا
  /// يأتي غيرُه — كتبدّل عضويّة قناة (حظرٌ أو فكُّه).
  ///
  /// فمع [forced] لا يُهمَل الردّ، والجلبُ الجاري يُتبَع بآخرَ بعده.
  final bool forced;

  const GetChatsEvent({
    this.chatToNavigateFromTerminated,
    this.timeStamp,
    this.senderInfo,
    this.getWithPagination,
    this.limit,
    this.messagesLimit,
    this.forced = false,
  });
  @override
  // TODO: implement props
  List<Object?> get props => [];
}

class SendMessageEvent extends ChatEvent {
  final int? receiverUserId;
  final String? content;
  final List<Map<String, dynamic>>? mediaContent;
  final String? parentMessageId;
  final String? messageType;
  final bool? isForward;
  final Map<String, dynamic>? extraFields;
  final String messageId;
  final String? parentMessageContent;
  final String channelId;
  final File? file;
  final int? senderParentMessageId;
  final bool createNewChat;
  final bool isMedia;
  final double? imageWidth;
  final double? imageHeight;

  const SendMessageEvent({
    this.receiverUserId,
    this.content,
    required this.messageId,
    this.mediaContent,
    this.isMedia = false,
    this.parentMessageId,
    this.file,
    this.imageWidth,
    this.imageHeight,
    this.senderParentMessageId,
    this.messageType,
    this.parentMessageContent,
    this.isForward,
    this.createNewChat = false,
    this.extraFields,
    required this.channelId,
  });

  @override
  // TODO: implement props
  List<Object?> get props => [
    receiverUserId,
    content,
    mediaContent,
    parentMessageId,
    isMedia,
    file,
    messageType,
    parentMessageContent,
    isForward,
    extraFields,
    channelId,
    messageId,
  ];
}

class BlockOrDeleteBlockUserEvent extends ChatEvent {
  final String? receiverUserId;
  final bool? isBlock;
  final String channelId;
  const BlockOrDeleteBlockUserEvent({
    required this.receiverUserId,
    required this.isBlock,
    required this.channelId,
  });

  @override
  // TODO: implement props
  List<Object?> get props => [receiverUserId, channelId, isBlock];
}

class UploadFileEvent extends ChatEvent {
  final File file;
  final String filePath;
  final String fileName;
  final String messageId;
  final int? receiverUserId;
  final String? content;
  final List<Map<String, dynamic>>? mediaContent;
  final String? parentMessageId;
  final String? messageType;
  final String? parentMessageContent;
  final bool? isForward;
  final String channelId;
  final int? senderParentMessageId;
  final Map<String, dynamic>? extraFields;
  final bool useCloudinaryToUpload;

  const UploadFileEvent({
    required this.file,
    required this.filePath,
    required this.fileName,
    required this.messageId,
    required this.channelId,
    required this.useCloudinaryToUpload,
    this.receiverUserId,
    this.content,
    this.senderParentMessageId,
    this.mediaContent,
    this.parentMessageContent,
    this.parentMessageId,
    this.messageType,
    this.isForward,
    this.extraFields,
  });

  @override
  // TODO: implement props
  List<Object?> get props => [
    filePath,
    file,
    receiverUserId,
    content,
    mediaContent,
    parentMessageId,
    messageType,
    isForward,
    extraFields,
    fileName,
    parentMessageContent,
    messageId,
    channelId,
  ];
}

class SaveContactsEvent extends ChatEvent {
  const SaveContactsEvent();

  @override
  // TODO: implement props
  List<Object?> get props => [];
}

/// إضافة جهة اتصالٍ واحدة من نافذة «محادثة جديدة».
///
/// تمرّ بطرف `save_contacts` نفسه الذي تمرّ به مزامنةُ دفتر الهاتف، لكن
/// بجهةٍ واحدة بدل الدفتر كلّه — فالطرف يقبل قائمةً أيّاً كان طولها.
///
/// والويب لا يملك طرفاً لهذا: عنده `my_contacts` و`search` فقط
/// (`utils/endpointConfig.tsx`)، فالمصدر تطبيقُنا لا الملف.
class AddContactEvent extends ChatEvent {
  const AddContactEvent({required this.name, required this.phone});

  final String name;

  /// الرقم كما كتبه المستخدم — يُنظَّف قبل الإرسال.
  final String phone;

  @override
  List<Object?> get props => [name, phone];
}

class ReceiveMessageEvent extends ChatEvent {
  final Message message;
  final String? prevMessageId;
  final bool increaseUnReadMessages;
  final bool isPrivate;
  const ReceiveMessageEvent({
    required this.message,
    this.prevMessageId,
    this.increaseUnReadMessages = true,
    this.isPrivate = false,
  });

  @override
  // TODO: implement props
  List<Object?> get props => [message, prevMessageId, increaseUnReadMessages];
}

class ReceiveMessageFromPusherEvent extends ChatEvent {
  final String channelId;
  final int userId;
  final int lastMessageId;
  final DateTime receivedAt;

  const ReceiveMessageFromPusherEvent(
    this.channelId,
    this.userId,
    this.lastMessageId,
    this.receivedAt,
  );

  @override
  // TODO: implement props
  List<Object?> get props => [channelId, userId, lastMessageId];
}

class IncreaseFileImageVideoCounterEvent extends ChatEvent {
  final String messageType;

  const IncreaseFileImageVideoCounterEvent(this.messageType);

  @override
  // TODO: implement props
  List<Object?> get props => [messageType];
}

class WatchedMessageFromPusherEvent extends ChatEvent {
  final DateTime watchedAt;

  final String channelId;
  final int userId;
  final int lastMessageId;

  const WatchedMessageFromPusherEvent(
    this.channelId,
    this.userId,
    this.lastMessageId,
    this.watchedAt,
  );

  @override
  // TODO: implement props
  List<Object?> get props => [channelId, userId, lastMessageId];
}

class NotifyThatIReceivedMessageEvent extends ChatEvent {
  final String channelId;

  const NotifyThatIReceivedMessageEvent({required this.channelId});

  @override
  // TODO: implement props
  List<Object?> get props => [channelId];
}

class DeleteChatEvent extends ChatEvent {
  final String channelId;

  const DeleteChatEvent({required this.channelId});

  @override
  // TODO: implement props
  List<Object?> get props => [channelId];
}

class AddUserConntctSatuseEvent extends ChatEvent {
  final String userConnectedStatuse;
  final String chatId;
  const AddUserConntctSatuseEvent({
    required this.userConnectedStatuse,
    required this.chatId,
  });

  @override
  // TODO: implement props
  List<Object?> get props => [userConnectedStatuse];
}

class ReceiveMissCallEvent extends ChatEvent {
  final String channelId;
  final bool increaseUnReadMessages;
  const ReceiveMissCallEvent(
    this.increaseUnReadMessages, {
    required this.channelId,
  });

  @override
  // TODO: implement props
  List<Object?> get props => [channelId];
}

class ChangeChatPropertyEvent extends ChatEvent {
  final String channelId;
  final int memberId;
  final int userId;
  final int? mute;
  final int? pin;
  final int? archive;

  const ChangeChatPropertyEvent({
    required this.channelId,
    required this.userId,
    this.archive,
    this.mute,
    this.pin,
    required this.memberId,
  });

  @override
  // TODO: implement props
  List<Object?> get props => [channelId, memberId, userId, archive, mute, pin];
}

class GetMessagesForChatEvent extends ChatEvent {
  final int limit;
  final String channelId;

  const GetMessagesForChatEvent({required this.channelId, this.limit = 10});

  @override
  // TODO: implement props
  List<Object?> get props => [limit, channelId];
}

class GetAllMessagesBetweenEvent extends ChatEvent {
  final String channelId;
  final String firstMessageId;
  final String secondMessageId;
  final bool scrollToParentMessage;

  const GetAllMessagesBetweenEvent({
    required this.firstMessageId,
    required this.secondMessageId,
    required this.scrollToParentMessage,
    required this.channelId,
  });

  @override
  // TODO: implement props
  List<Object?> get props => [
    firstMessageId,
    secondMessageId,
    channelId,
    scrollToParentMessage,
  ];
}

class AddAMessageToAChannel extends ChatEvent {
  final Message message;
  final String localChannelId;

  const AddAMessageToAChannel({
    required this.message,
    required this.localChannelId,
  });
  @override
  // TODO: implement props
  List<Object?> get props => [message, localChannelId];
}

class GetMediaCountEvent extends ChatEvent {
  final String channelId;

  const GetMediaCountEvent({required this.channelId});

  @override
  // TODO: implement props
  List<Object?> get props => [channelId];
}

class AddDurationToMessageCallEvent extends ChatEvent {
  final String channelId;
  final String messageId;
  final int duration;

  const AddDurationToMessageCallEvent({
    required this.channelId,
    required this.messageId,
    required this.duration,
  });

  @override
  // TODO: implement props
  List<Object?> get props => [channelId, messageId, duration];
}

class IncreaseSharedProductCountOnSocialAppEvent extends ChatEvent {
  final String productId;
  final Products product;
  final String socialMediaName;
  final int sharedCount;

  const IncreaseSharedProductCountOnSocialAppEvent({
    required this.socialMediaName,
    required this.productId,
    required this.product,
    required this.sharedCount,
  });

  @override
  // TODO: implement props
  List<Object?> get props => [sharedCount, productId, socialMediaName];
}

class ChangeStatusShareProructToInitialEvent extends ChatEvent {
  const ChangeStatusShareProructToInitialEvent();

  @override
  // TODO: implement props
  List<Object?> get props => [];
}

/*class GetSharedProductCountEvent extends ChatEvent {
  final String productId;

  const GetSharedProductCountEvent({required this.productId});

  @override
  // TODO: implement props
  List<Object?> get props => [productId];
}*/

class AddMediaCountEvent extends ChatEvent {
  final int images;
  final int videos;

  final int file;

  AddMediaCountEvent({
    required this.images,
    required this.videos,
    required this.file,
  });

  @override
  // TODO: implement props
  List<Object?> get props => [images, videos, file];
}

class ChangeSlop extends ChatEvent {
  final String messageId;

  ChangeSlop({required this.messageId});
  @override
  // TODO: implement props
  List<Object?> get props => throw UnimplementedError();
}

class AddChannelToChannels extends ChatEvent {
  final Message message;
  final bool isPrivate;
  const AddChannelToChannels({required this.message, this.isPrivate = false});
  @override
  // TODO: implement props
  List<Object?> get props => [message, isPrivate];
}

class UpdateChannelObjectFromNotificationEvent extends ChatEvent {
  final Chat chat;
  const UpdateChannelObjectFromNotificationEvent({required this.chat});
  @override
  // TODO: implement props
  List<Object?> get props => [chat];
}

class ChangeGlobalUsedVariablesInBloc extends ChatEvent {
  final String? currentOpenedChatId;
  const ChangeGlobalUsedVariablesInBloc({this.currentOpenedChatId});
  @override
  // TODO: implement props
  List<Object?> get props => [currentOpenedChatId];
}

class ResendMessageEvent extends ChatEvent {
  final String messageId;
  final String channelId;
  final String? messageType;
  ResendMessageEvent({
    required this.messageId,
    required this.channelId,
    this.messageType,
  });
  @override
  // TODO: implement props
  List<Object?> get props => [messageId, channelId];
}

/// تعديل نص رسالة نصية سبق إرسالها.
///
/// [messageId] هو معرّف الخادم لا المعرّف المحلي — رسالة لم يؤكّدها الخادم بعد
/// لا يمكن تعديلها.
class UpdateMessageEvent extends ChatEvent {
  final String messageId;
  final String channelId;
  final String content;

  const UpdateMessageEvent({
    required this.messageId,
    required this.channelId,
    required this.content,
  });

  @override
  List<Object?> get props => [messageId, channelId, content];
}

/// يعلّم محادثة كغير مقروءة.
///
/// عكسه `ReadAllMessagesEvent` القائم — الزرّ نفسه يقلب بينهما.
class MarkChatUnreadEvent extends ChatEvent {
  final String channelId;

  const MarkChatUnreadEvent({required this.channelId});

  @override
  List<Object?> get props => [channelId];
}

/// يؤرشف محادثة أو يلغي أرشفتها.
///
/// المحادثة المؤرشفة **تبقى في `state.chats`** بعلم `isArchived` وتُخفى في
/// طبقة العرض فقط — تماماً كما يُخفى `isPrivate`. لو وُضعت في قائمة ثالثة
/// لانكسر كل ما يبحث عنها: فتح المحادثة، البحث، ووصول رسالة جديدة إليها.
class ArchiveChatEvent extends ChatEvent {
  final String channelId;
  final bool archived;

  const ArchiveChatEvent({required this.channelId, required this.archived});

  @override
  List<Object?> get props => [channelId, archived];
}

/// يجلب المحادثات المؤرشفة ويدمجها في نفس قوائم الحالة.
///
/// طلب منفصل لأن `my_channels` يستثني المؤرشفة افتراضياً.
class GetArchivedChatsEvent extends ChatEvent {
  const GetArchivedChatsEvent();

  @override
  List<Object?> get props => [];
}

/// يضيف وسماً إلى رسالة أو يزيله.
///
/// [channelId] للعثور على الرسالة في الحالة المحلية؛ الخادم يكتفي
/// بـ[messageId].
class ToggleMessageTagEvent extends ChatEvent {
  final String messageId;
  final String channelId;
  final String tag;

  /// `true` إضافة، `false` إزالة.
  final bool add;

  const ToggleMessageTagEvent({
    required this.messageId,
    required this.channelId,
    required this.tag,
    required this.add,
  });

  @override
  List<Object?> get props => [messageId, channelId, tag, add];
}

/// يضبط تذكيراً على رسالة، أو يغيّر وقت تذكير قائم عليها.
class SetMessageReminderEvent extends ChatEvent {
  final String messageId;
  final String channelId;
  final DateTime remindAt;

  const SetMessageReminderEvent({
    required this.messageId,
    required this.channelId,
    required this.remindAt,
  });

  @override
  List<Object?> get props => [messageId, channelId, remindAt];
}

/// يلغي تذكيراً.
///
/// [messageId] و[channelId] ليسا للخادم — هو يكتفي بـ [reminderId] — بل
/// لإزالة جرس التذكير عن الرسالة في الحالة المحلية.
class CancelMessageReminderEvent extends ChatEvent {
  final String reminderId;
  final String? messageId;
  final String? channelId;

  const CancelMessageReminderEvent({
    required this.reminderId,
    this.messageId,
    this.channelId,
  });

  @override
  List<Object?> get props => [reminderId, messageId, channelId];
}

/// يجلب قائمة تذكيراتي التي لم يحن وقتها.
class GetMyRemindersEvent extends ChatEvent {
  const GetMyRemindersEvent();

  @override
  List<Object?> get props => [];
}

/// وصل إشعار `UpdatingMessageEvent` بتعديل رسالة من الطرف الآخر.
///
/// الخادم يرسل الرسالة كاملة بعد التعديل، فنستبدل بها المحفوظة بدل تركيب
/// التغيير يدوياً. نفس الحدث يصل أيضاً عند تغيير وسم، وكلاهما «استبدل الرسالة».
class MessageUpdatedFromNotificationEvent extends ChatEvent {
  final Message message;

  const MessageUpdatedFromNotificationEvent({required this.message});

  @override
  List<Object?> get props => [message.id, message.channelId];
}

class DeleteMessageNotificationReceivedInChatsEvent extends ChatEvent {
  final String messageId;
  final String channelId;
  final bool deleteForAll;
  final int isDelete;
  final int deletedByUserId;
  DeleteMessageNotificationReceivedInChatsEvent({
    required this.messageId,
    required this.deletedByUserId,
    required this.channelId,
    required this.deleteForAll,
    required this.isDelete,
  });
  @override
  // TODO: implement props
  List<Object?> get props => [messageId, channelId, deleteForAll];
}

class DeleteChatFromNotificationEvent extends ChatEvent {
  final String channelId;
  DeleteChatFromNotificationEvent({required this.channelId});
  @override
  // TODO: implement props
  List<Object?> get props => [channelId];
}

class GetDateTimeEvent extends ChatEvent {
  @override
  // TODO: implement props
  List<Object?> get props => [];
}

class SendErrorChatToServerEvent extends ChatEvent {
  final String error;
  final String lastPage;
  SendErrorChatToServerEvent({required this.error, required this.lastPage});
  @override
  // TODO: implement props
  List<Object?> get props => [error, lastPage];
}

class ShareProductWithContactsOrChannelsEvent extends ChatEvent {
  final String productId;
  final String productName;
  final String productSlug;
  final String productDescription;
  final Products product;
  final String productImageUrl;
  final String? originalImageWidth;
  final String? originalImageHeight;
  final List<String> channelIds;

  ShareProductWithContactsOrChannelsEvent({
    required this.productId,
    required this.product,
    required this.productName,
    required this.productSlug,
    required this.productDescription,
    required this.productImageUrl,
    required this.channelIds,
    this.originalImageWidth,
    this.originalImageHeight,
  });

  @override
  // TODO: implement props
  List<Object?> get props => [
    productId,
    productSlug,
    productName,
    productDescription,
    productImageUrl,
    channelIds,
    originalImageWidth,
    originalImageHeight,
  ];
}
