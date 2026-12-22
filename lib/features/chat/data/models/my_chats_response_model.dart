import 'dart:convert';
import 'dart:io';

import '../../../../core/data/model/pagination_model.dart';
import '../../../../core/utils/json_read.dart';
import 'message_reminder_model.dart';
import 'message_tag_model.dart';

MyChatsResponseModel myChatsResponseModelFromJson(String str) =>
    MyChatsResponseModel.fromJson(json.decode(str));

String myChatsResponseModelToJson(MyChatsResponseModel data) =>
    json.encode(data.toJson());

class MyChatsResponseModel {
  final bool? isSuccessful;
  final bool? hasContent;
  final int? code;
  final String? message;
  final List<dynamic>? detailedError;
  final Data? data;

  MyChatsResponseModel({
    this.isSuccessful,
    this.hasContent,
    this.code,
    this.message,
    this.detailedError,
    this.data,
  });

  factory MyChatsResponseModel.fromJson(Map<String, dynamic> json) =>
      MyChatsResponseModel(
        isSuccessful: json["isSuccessful"],
        hasContent: json["hasContent"],
        code: json["code"],
        message: json["message"],
        detailedError: json["detailed_error"],
        data: json["data"] == null ? null : Data.fromJson(json["data"]),
      );

  Map<String, dynamic> toJson() => {
    "isSuccessful": isSuccessful,
    "hasContent": hasContent,
    "code": code,
    "message": message,
    "detailed_error": detailedError,
    "data": data?.toJson(),
  };
}

class Data {
  final List<Chat>? chats;
  final List<Chat>? pinnedChats;
  final bool missedFcmToken;

  Data({this.chats, this.pinnedChats, required this.missedFcmToken});

  factory Data.fromJson(Map<String, dynamic> json) => Data(
    chats: json["channels"] == null
        ? []
        : List<Chat>.from(json["channels"]!.map((x) => Chat.fromJson(x))),
    pinnedChats: json["pinned_channels"] == null
        ? []
        : List<Chat>.from(
            json["pinned_channels"]!.map((x) => Chat.fromJson(x)),
          ),
    missedFcmToken: json['missed_fcm_token'],
  );

  Map<String, dynamic> toJson() => {
    "channels": chats == null
        ? []
        : List<dynamic>.from(chats!.map((x) => x.toJson())),
    "pinned_channels": pinnedChats == null
        ? []
        : List<dynamic>.from(pinnedChats!.map((x) => x)),
  };
}

class SenderInfo {
  final String? id;
  final String? name;
  final String? photoPath;
  final String? mobilePhone;

  SenderInfo({this.id, this.name, this.photoPath, this.mobilePhone});

  factory SenderInfo.fromJson(Map<String, dynamic> json) => SenderInfo(
    id: json['id'].toString(),
    name: json['name'],
    photoPath: json['photo_path'],
    mobilePhone: json['mobile_phone'],
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'photo_path': photoPath,
    'mobile_phone': mobilePhone,
  };
}

class Message {
  final String? id;
  final String? localId;
  final String? localParentMessageId;
  final int? senderUserId;
  final int? receiverUserId;
  final String? channelId;
  final MessageStatus? authMessageStatus;
  final DateTime? createdAt;
  final MessageType? messageType;
  final String? parentMessageId;
  final int? isForward;

  /// `1` إذا عُدِّل نصّ الرسالة بعد إرسالها. يضعه الخادم في `is_edited`.
  /// الحمولات المحفوظة قبل هذه الميزة لا تحويه، فيصل `null` ويُعامَل كغير
  /// معدَّلة.
  final int? isEdited;

  /// تذكير المستخدم الحالي على هذه الرسالة، إن وُجد. شخصي — لا يراه غيره.
  ///
  /// لا يصل في إشعار `UpdatingMessageEvent`، فعند استبدال رسالة من إشعار
  /// يُحتفظ بالقيمة المحلية بدل مسحها.
  final MessageReminderInfo? reminder;

  /// وسوم هذه الرسالة. تصل مع كل رسالة، وتكون فارغة في أغلبها.
  ///
  /// مشتركة بين الأعضاء في الاسم: السطر الواحد يحمل عدد من وسموا به
  /// ومعرّفاتهم، فحالتي أنا تُعرف بـ `MessageTag.appliedBy(myChatId)`.
  final List<MessageTag> tags;
  final MessageContent? messageContent;
  final ShareProductContent? shareProductContent;
  final List<MediaMessageContent>? mediaMessageContent;
  final List<MessageStatus>? messageStatus;
  final Chat? channel;
  final SenderInfo? senderUser;
  final Message? parentMessage;
  final int? deletedByUserId;
  final int? durationInSeconds;
  final File? file;
  bool? isFirstMessageForThisDay;
  bool? isFirstMessage;
  bool? isPrivate;
  bool? isDateMessage;
  String? dateValue;

  Message({
    this.isFirstMessageForThisDay = false,
    this.isDateMessage = false,
    this.dateValue = '',
    this.senderUser,
    this.durationInSeconds,
    this.isFirstMessage = false,
    this.authMessageStatus,
    this.deletedByUserId,
    this.id,
    this.senderUserId,
    this.isPrivate,
    this.localParentMessageId,
    this.receiverUserId,
    this.channelId,
    this.createdAt,
    this.messageType,
    this.file,
    this.localId,
    this.parentMessageId,
    this.isForward,
    this.isEdited,
    this.reminder,
    this.tags = const [],
    this.shareProductContent,
    this.messageContent,
    this.messageStatus,
    this.mediaMessageContent,
    this.channel,
    this.parentMessage,
  });

  Message copyWith({
    final bool? isFirstMessageForThisDay,
    final bool? isFirstMessage,
    final String? id,
    final String? localId,
    final String? localParentMessageId,
    final bool? isPrivate,
    final int? senderUserId,
    final MessageStatus? authMessageStatus,
    final int? receiverUserId,
    final SenderInfo? senderUser,
    final String? channelId,
    final DateTime? createdAt,
    final MessageType? messageType,
    final String? parentMessageId,
    final int? isForward,
    final int? isEdited,
    final MessageReminderInfo? reminder,
    final List<MessageTag>? tags,
    final int? durationInSeconds,
    int? deletedByUserId,
    final MessageContent? messageContent,
    final ShareProductContent? shareProductContent,
    final List<MediaMessageContent>? mediaMessageContent,
    final List<MessageStatus>? messageStatus,
    final Chat? channel,
    final Message? parentMessage,
    final File? file,
  }) {
    return Message(
      id: id ?? this.id,
      localId: localId ?? this.localId,
      localParentMessageId: localParentMessageId ?? this.localParentMessageId,
      senderUserId: senderUserId ?? this.senderUserId,
      durationInSeconds: durationInSeconds ?? this.durationInSeconds,
      receiverUserId: receiverUserId ?? this.receiverUserId,
      channelId: channelId ?? this.channelId,
      senderUser: senderUser ?? this.senderUser,
      createdAt: createdAt ?? this.createdAt,
      isPrivate: isPrivate ?? this.isPrivate,
      authMessageStatus: authMessageStatus ?? this.authMessageStatus,
      messageType: messageType ?? this.messageType,
      file: file ?? this.file,
      deletedByUserId: deletedByUserId ?? this.deletedByUserId,
      parentMessageId: parentMessageId ?? this.parentMessageId,
      isForward: isForward ?? this.isForward,
      isEdited: isEdited ?? this.isEdited,
      reminder: reminder ?? this.reminder,
      tags: tags ?? this.tags,
      messageContent: messageContent ?? this.messageContent,
      isFirstMessageForThisDay:
          isFirstMessageForThisDay ?? this.isFirstMessageForThisDay,
      isFirstMessage: isFirstMessage ?? this.isFirstMessage,
      messageStatus: messageStatus ?? this.messageStatus,
      mediaMessageContent: mediaMessageContent ?? this.mediaMessageContent,
      shareProductContent: shareProductContent ?? this.shareProductContent,
      channel: channel ?? this.channel,
      parentMessage: parentMessage ?? this.parentMessage,
    );
  }

  /// يضبط التذكير أو **يزيله** بتمرير `null`.
  ///
  /// [copyWith] تستعمل `??` فلا تستطيع إعادة حقل إلى `null` — تمرير `null`
  /// فيها يعني «لا تغيّر». وإلغاء التذكير يحتاج الإزالة فعلاً، فلا بدّ من
  /// طريق ثانٍ.
  Message copyWithReminder(MessageReminderInfo? value) => Message(
    id: id,
    localId: localId,
    localParentMessageId: localParentMessageId,
    senderUserId: senderUserId,
    receiverUserId: receiverUserId,
    channelId: channelId,
    authMessageStatus: authMessageStatus,
    createdAt: createdAt,
    messageType: messageType,
    parentMessageId: parentMessageId,
    isForward: isForward,
    isEdited: isEdited,
    reminder: value,
    tags: tags,
    messageContent: messageContent,
    shareProductContent: shareProductContent,
    mediaMessageContent: mediaMessageContent,
    messageStatus: messageStatus,
    channel: channel,
    senderUser: senderUser,
    parentMessage: parentMessage,
    deletedByUserId: deletedByUserId,
    durationInSeconds: durationInSeconds,
    file: file,
    isFirstMessageForThisDay: isFirstMessageForThisDay,
    isFirstMessage: isFirstMessage,
    isPrivate: isPrivate,
    isDateMessage: isDateMessage,
    dateValue: dateValue,
  );

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json["id"].toString(),
      localId: json["localId"].toString(),
      durationInSeconds: int.tryParse(
        (json["duration_in_seconds"] ?? "0").toString(),
      ),
      localParentMessageId: json["localParentMessageId"].toString(),
      dateValue: json["dateValue"],
      senderUser: json['sender_user'] != null
          ? SenderInfo.fromJson(json['sender_user'])
          : null,
      isDateMessage: json["isDateMessage"] != null
          // ignore: sdk_version_since
          ? bool.parse(json["isDateMessage"])
          : false,
      isFirstMessage: json["isFirstMessage"] != null
          // ignore: sdk_version_since
          ? bool.parse(json["isFirstMessage"])
          : false,
      isFirstMessageForThisDay: json["isFirstMessageForThisDay"] != null
          // ignore: sdk_version_since
          ? bool.parse(json["isFirstMessageForThisDay"])
          : false,
      senderUserId: int.tryParse(json["sender_user_id"].toString()),
      receiverUserId: int.tryParse(json["receiver_user_id"].toString()),
      deletedByUserId: int.tryParse(json["deleted_by_user_id"].toString()),
      channelId: json["channel_id"].toString(),
      authMessageStatus: json["auth_message_status"] == null
          ? null
          : MessageStatus.fromJson(json["auth_message_status"]),
      createdAt: json["created_at"] == null
          ? null
          : DateTime.parse(json["created_at"]),
      messageType: json["message_type"] == null
          ? null
          : json["message_type"] is String
          ? MessageType.fromJson({"name": json["message_type"]})
          : MessageType.fromJson(json["message_type"]),
      parentMessageId: json["parent_message_id"]?.toString(),
      isForward: (json["is_forward"] is bool)
          ? (json["is_forward"] ? 1 : 0)
          : json["is_forward"],
      // يصل رقماً عادةً، وقد يصل منطقياً أو نصّاً — نفس تساهل `is_forward`.
      isEdited: (json["is_edited"] is bool)
          ? (json["is_edited"] ? 1 : 0)
          : int.tryParse(json["is_edited"].toString()),
      reminder: MessageReminderInfo.tryFromJson(json["reminder"]),
      tags: MessageTag.listFrom(json["tags"]),
      mediaMessageContent:
          json['auth_message_status'] != null &&
              json['auth_message_status']['is_deleted'] == 1
          ? null
          : json["message_type"] == null
          ? null
          : json["message_type"]["name"] == "TextMessage" ||
                json["message_type"]["name"] == "ShareProduct"
          ? null
          : json["message_files"] == null
          ? []
          : List<MediaMessageContent>.from(
              json["message_files"]!.map(
                (x) => MediaMessageContent.fromJson(x),
              ),
            ),
      messageContent:
          json['auth_message_status'] != null &&
              json['auth_message_status']['is_deleted'] == 1
          ? null
          : json["message_type"] == null
          ? null
          : json["message_type"]["name"] != "TextMessage" &&
                json["message_type"]["name"] != "ShareProduct"
          ? null
          : json["message_content"] == null
          ? null
          : MessageContent.fromJson(json["message_content"]),
      shareProductContent:
          json['auth_message_status'] != null &&
              json['auth_message_status']['is_deleted'] == 1
          ? null
          : json["message_type"] == null
          ? null
          : json["message_type"]["name"] != "ShareProduct"
          ? null
          : json["message_content"] == null
          ? null
          : ShareProductContent.fromJson(
              jsonDecode(json["message_content"]["content"])[0],
            ),
      messageStatus: json["message_status"] == null
          ? []
          : List<MessageStatus>.from(
              json["message_status"]!.map((x) => MessageStatus.fromJson(x)),
            ),
      channel: json["channel"] == null ? null : Chat.fromJson(json["channel"]),
      parentMessage: json["parent_message"] != null
          ? Message.fromJson(json["parent_message"])
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    "id": id,
    "localId": localId,
    "localParentMessageId": localParentMessageId,
    "isFirstMessageForThisDay": isFirstMessageForThisDay.toString(),
    "dateValue": dateValue,
    "isFirstMessage": isFirstMessage.toString(),
    "sender_user": senderUser?.toJson(),
    "isDateMessage": isDateMessage.toString(),
    "duration_in_seconds": durationInSeconds,
    "sender_user_id": senderUserId,
    "receiver_user_id": receiverUserId,
    "channel_id": channelId,
    "deleted_by_user_id": deletedByUserId,
    "auth_message_status": authMessageStatus?.toJson(),
    "created_at": createdAt?.toIso8601String(),
    "message_type": messageType?.toJson(),
    "parent_message_id": parentMessageId,
    "is_forward": isForward,
    "is_edited": isEdited,
    "reminder": reminder?.toJson(),
    "tags": tags.map((e) => e.toJson()).toList(),
    "message_content": messageType == null ? null : messageContent?.toJson(),
    "message_status": messageStatus == null
        ? []
        : List<dynamic>.from(messageStatus!.map((x) => x.toJson())),
    "channel": channel?.toJson(),
    "parent_message": parentMessage,
    "message_files": mediaMessageContent == null
        ? []
        : List<dynamic>.from(mediaMessageContent!.map((x) => x.toJson())),
  };
}

class Chat {
  final String? id;
  final String? channelName;
  final String? photoPath;
  final String? localId;
  final int? totalUnreadMessageCount;
  final List<ChannelMember>? channelMembers;
  final List<Message>? messages;
  final PaginationStatus paginationStatus;
  final DateTime? updatedAt;

  final bool hasReachedMax;
  final bool? isPrivate;

  /// `1` إذا أرشف المستخدم الحالي هذه المحادثة. شخصي — لا يراه بقيّة الأعضاء.
  ///
  /// يصل من `is_archived` على مستوى القناة. الحمولات المحفوظة قبل هذه الميزة
  /// لا تحويه، فيصل `null` ويُقرأ كـ«غير مؤرشفة».
  ///
  /// المصدر الثاني `channelMembers[me].archived` ما زال موجوداً ويُقرأ عند
  /// غياب هذا — انظر [isArchivedForMe].
  final int? isArchived;
  Chat({
    this.id,
    this.localId,
    this.photoPath,
    this.channelName,
    this.isPrivate = false,
    this.isArchived,
    this.totalUnreadMessageCount,
    this.channelMembers,
    this.messages,
    this.updatedAt,
    this.paginationStatus = PaginationStatus.initial,
    this.hasReachedMax = false,
  });

  Chat copyWith({
    String? id,
    String? localId,
    dynamic photoPath,
    dynamic channelName,
    final PaginationStatus? paginationStatus,
    final bool? hasReachedMax,
    final bool? isPrivate,
    final int? isArchived,
    int? totalUnreadMessageCount,
    final DateTime? updatedAt,
    List<ChannelMember>? channelMembers,
    List<Message>? messages,
  }) => Chat(
    id: id ?? this.id,
    localId: localId ?? this.localId,
    photoPath: photoPath ?? this.photoPath,
    isPrivate: isPrivate ?? this.isPrivate,
    isArchived: isArchived ?? this.isArchived,
    channelName: channelName ?? this.channelName,
    totalUnreadMessageCount:
        totalUnreadMessageCount ?? this.totalUnreadMessageCount,
    channelMembers: channelMembers ?? this.channelMembers,
    updatedAt: updatedAt ?? this.updatedAt,
    messages: messages ?? this.messages,
    paginationStatus: paginationStatus ?? this.paginationStatus,
    hasReachedMax: hasReachedMax ?? this.hasReachedMax,
  );

  bool get isLoading => paginationStatus == PaginationStatus.loading;

  bool get isFailure => paginationStatus == PaginationStatus.failure;

  bool get isSuccess => paginationStatus == PaginationStatus.success;

  /// هل هذه المحادثة مؤرشفة عندي؟
  ///
  /// مصدران: `is_archived` على القناة (الأحدث)، و`archived` على عضويّتي
  /// (الأقدم، وما زال الخادم يرسله). نقرأ الأوّل ونرجع للثاني عند غيابه —
  /// فالرسائل المحفوظة قبل هذه الميزة لا تحوي إلّا الثاني.
  bool isArchivedForMe(int? myChatId) {
    if (isArchived != null) return isArchived == 1;
    final ChannelMember? me = channelMembers
        ?.where((e) => e.userId == myChatId)
        .firstOrNull;
    return me?.archived == 1;
  }

  factory Chat.fromJson(Map<String, dynamic> json) => Chat(
    id: json["id"].toString(),
    photoPath: json["photo_path"],
    channelName: json["channel_name"],
    isArchived: (json["is_archived"] is bool)
        ? (json["is_archived"] ? 1 : 0)
        : int.tryParse(json["is_archived"].toString()),
    totalUnreadMessageCount: json["total_unread_message_count"],
    updatedAt: DateTime.tryParse(json['updated_at'].toString()),
    channelMembers: json["channel_members"] == null
        ? json["members"] == null
              ? []
              : List<ChannelMember>.from(
                  json["members"]!.map((x) => ChannelMember.fromJson(x)),
                )
        : List<ChannelMember>.from(
            json["channel_members"]!.map((x) => ChannelMember.fromJson(x)),
          ),
    messages: json["messages"] == null
        ? []
        : List<Message>.from(json["messages"]!.map((x) => Message.fromJson(x))),
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "channel_name": channelName,
    "photo_path": photoPath,
    "is_archived": isArchived,
    "total_unread_message_count": totalUnreadMessageCount,
    'updated_at': updatedAt?.toIso8601String(),
    "channel_members": channelMembers == null
        ? []
        : List<dynamic>.from(channelMembers!.map((x) => x.toJson())),
    "messages": messages == null
        ? []
        : List<dynamic>.from(messages!.map((x) => x.toJson())),
  };
}

class ShareProductContent {
  final String? productId;
  final String? productSlug;
  final String? productDescription;
  final String? productImageUrl;
  final String? productName;
  final double? imageWidth;
  final double? imageHeight;

  ShareProductContent({
    required this.productId,
    required this.productSlug,
    required this.productDescription,
    required this.productImageUrl,
    required this.productName,
    this.imageWidth,
    this.imageHeight,
  });

  factory ShareProductContent.fromJson(Map<String, dynamic> json) {
    return ShareProductContent(
      productId: json["product_id"].toString(),
      productSlug: json["product_slug"],
      productDescription: json["product_description"],
      productImageUrl: (json["product_image_url"] is Map)
          ? json["product_image_url"]["file_path"]
          : json["product_image_url"],
      productName: json["product_name"],
      imageWidth: double.tryParse(json["product_image_width"].toString()),
      imageHeight: double.tryParse(json["product_image_height"].toString()),
    );
  }

  Map<String, dynamic> toJson() => {
    "product_id": productId,
    "product_slug": productSlug,
    "product_description": productDescription,
    "product_image_url": productImageUrl,
    "product_name": productName,
    "product_image_width": imageWidth,
    "product_image_height": imageHeight,
  };
}

class MediaMessageContent {
  final String? id;
  final String? filePath;
  final String? fileName;
  final String? messageId;
  final String? titleMedium;

  MediaMessageContent({
    this.id,
    this.filePath,
    this.fileName,
    this.messageId,
    this.titleMedium,
  });

  factory MediaMessageContent.fromJson(Map<String, dynamic> json) =>
      MediaMessageContent(
        id: json["id"].toString(),
        filePath: json["file_path"],
        fileName: json["file_name"],
        messageId: json["message_id"].toString(),
        titleMedium: json["titleMedium"],
      );

  Map<String, dynamic> toJson() => {
    "id": id.toString(),
    "file_path": filePath,
    "file_name": fileName,
    "message_id": messageId,
    "titleMedium": titleMedium,
  };
}

class MessageContent {
  final String? messageId;
  final String? content;

  MessageContent({this.messageId, this.content});

  factory MessageContent.fromJson(Map<String, dynamic> json) => MessageContent(
    messageId: json["message_id"].toString(),
    content: json["content"],
  );

  Map<String, dynamic> toJson() => {
    "message_id": messageId,
    "content": content,
  };
}

class MessageStatus {
  final int? id;
  final int? userId;
  final dynamic isSent;
  final int? isReceived;
  final bool? isWatched;
  final DateTime? watchedAt;
  final int? isDeleted;
  final bool? deleteForAll;
  final DateTime? messageDeletedAt;

  final DateTime? receivedAt;
  final DateTime? createdAt;

  MessageStatus({
    this.id,
    this.userId,
    this.isSent,
    this.isReceived,
    this.isWatched,
    this.watchedAt,
    this.receivedAt,
    this.createdAt,
    this.isDeleted,
    this.deleteForAll,
    this.messageDeletedAt,
  });

  MessageStatus copyWith({
    int? id,
    int? userId,
    dynamic isSent,
    int? isReceived,
    bool? isWatched,
    int? isDeleted,
    bool? deleteForAll,
    DateTime? messageDeletedAt,
    DateTime? watchedAt,
    DateTime? receivedAt,
    DateTime? createdAt,
  }) => MessageStatus(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    isDeleted: isDeleted ?? this.isDeleted,
    deleteForAll: deleteForAll ?? this.deleteForAll,
    messageDeletedAt: messageDeletedAt ?? this.messageDeletedAt,
    isSent: isSent ?? this.isSent,
    isReceived: isReceived ?? this.isReceived,
    isWatched: isWatched ?? this.isWatched,
    watchedAt: watchedAt ?? this.watchedAt,
    receivedAt: receivedAt ?? this.receivedAt,
    createdAt: createdAt ?? this.createdAt,
  );

  factory MessageStatus.fromJson(Map<String, dynamic> json) {
    return MessageStatus(
      id: int.tryParse(json["id"].toString()),
      userId: int.tryParse(json["user_id"].toString()),
      isDeleted: int.tryParse(json["is_deleted"].toString()),
      deleteForAll: json["delete_for_all"] == null
          ? false
          : json["delete_for_all"] is int
          ? json["delete_for_all"] == 1
          : json["delete_for_all"],
      messageDeletedAt: json["message_deleted_at"] == null
          ? null
          : DateTime.parse(json["message_deleted_at"]),
      isSent: json["is_sent"],
      isReceived: json["is_received"],
      isWatched: json["is_watched"] == null
          ? false
          : json["is_watched"] is int
          ? json["is_watched"] == 1
          : json["is_watched"],
      watchedAt: json["watched_at"] == null
          ? null
          : DateTime.parse(json["watched_at"]),
      receivedAt: json["received_at"] == null
          ? null
          : DateTime.parse(json["received_at"]),
      createdAt: json["created_at"] == null
          ? null
          : DateTime.parse(json["created_at"]),
    );
  }

  Map<String, dynamic> toJson() => {
    "id": id,
    "user_id": userId,
    "is_sent": isSent,
    "is_received": isReceived,
    "is_watched": isWatched,
    "is_deleted": isDeleted,
    "delete_for_all": deleteForAll,
    "message_deleted_at": messageDeletedAt?.toIso8601String(),
    "watched_at": watchedAt?.toIso8601String(),
    "received_at": receivedAt?.toIso8601String(),
    "created_at": createdAt?.toIso8601String(),
  };
}

class MessageType {
  final String? name;

  MessageType({this.name});

  factory MessageType.fromJson(Map<String, dynamic> json) =>
      MessageType(name: json["name"]);

  Map<String, dynamic> toJson() => {"name": name};
}

class ChannelMember {
  final String? channelId;
  final int? id;
  final int? userId;
  final int? pin;
  final int? archived;
  final int? isBlocked;
  final int? mute;
  final User? user;

  ChannelMember({
    this.channelId,
    this.userId,
    this.id,
    this.pin,
    this.archived,
    this.isBlocked,
    this.mute,
    this.user,
  });

  ChannelMember copyWith({
    String? channelId,
    int? userId,
    int? id,
    int? pin,
    int? archived,
    int? mute,
    int? isBlocked,
    User? user,
  }) => ChannelMember(
    channelId: channelId ?? this.channelId,
    userId: userId ?? this.userId,
    pin: pin ?? this.pin,
    id: id ?? this.id,
    archived: archived ?? this.archived,
    mute: mute ?? this.mute,
    user: user ?? this.user,
    isBlocked: isBlocked ?? this.isBlocked,
  );

  factory ChannelMember.fromJson(Map<String, dynamic> json) => ChannelMember(
    channelId: json["channel_id"].toString(),
    userId: int.tryParse(json["user_id"].toString()),
    pin: json["pin"],
    id: int.tryParse(json["id"].toString()),
    archived: json["archived"],
    mute: json["mute"],
    // `is_blocked` حقلٌ حديثٌ على الخادم، وعليه يُبنى إغلاقُ حقل الكتابة.
    //
    // و`json["is_blocked"]` إسنادٌ ضمنيُّ النوع: يرفع استثناءً يومَ يصل نصّاً
    // أو منطقيّاً أو عشريّاً — **داخل `fromJson`**، فيُسقط تحليلَ ردّ
    // `my_channels` كلِّه، فلا قائمةَ محادثاتٍ أصلاً لا حظرٌ ولا غيره. انظر
    // [jsonInt].
    isBlocked: jsonInt(json["is_blocked"]),
    user: json["user"] == null ? null : User.fromJson(json["user"]),
  );

  Map<String, dynamic> toJson() => {
    "channel_id": channelId,
    "user_id": userId,
    "pin": pin,
    "id": id,
    "archived": archived,
    "is_blocked": isBlocked,
    "mute": mute,
    "user": user?.toJson(),
  };
}

class User {
  final int? id;
  final String? mobilePhone;
  final dynamic photoPath;
  final String? name;

  User({this.id, this.mobilePhone, this.photoPath, this.name});

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: int.tryParse(json["id"].toString()),
    mobilePhone: json["mobile_phone"],
    photoPath: json["photo_path"],
    name: json["name"],
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "mobile_phone": mobilePhone,
    "photo_path": photoPath,
    "name": name,
  };
}
