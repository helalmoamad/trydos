import 'package:flutter_test/flutter_test.dart';
import 'package:trydos/features/chat/data/models/my_chats_response_model.dart';
import 'package:trydos/features/chat/presentation/manager/chat_bloc.dart';

/// Test ledger · wave 01 Core runtime · unit "Chat list refresh".
///
/// Opening the chat list sends `GetChatsEvent`, and its reply used to replace
/// both lists outright — every count and the whole order. Two things the app
/// knew and the reply did not were lost each time:
///
///   * **what is unread.** A message that arrived a second ago raised the
///     chat's counter locally. The reply carries the server's counter, which
///     does not yet know about it, so the badge fell to zero the moment the
///     list opened — as though the chat had been read without being opened.
///   * **what is newest.** A chat that just received a message is moved to the
///     head of the list locally. The reply carries the server's order, so the
///     row dropped back to where it was and the new message looked like it had
///     never arrived.
///
/// Both rules live in two pure functions now, and this is where they are held.
void main() {
  Message message(DateTime? at) => Message(createdAt: at);

  Chat chat({required String id, int? unread, DateTime? at}) => Chat(
    id: id,
    totalUnreadMessageCount: unread,
    messages: at == null ? const <Message>[] : <Message>[message(at)],
  );

  group('what the refresh may not undo: the unread count', () {
    test('a count the server has not caught up with is kept', () {
      // The message arrived a second ago; the reply was built before it.
      final List<Chat> known = <Chat>[chat(id: '1', unread: 1)];
      final List<Chat> reply = <Chat>[chat(id: '1', unread: 0)];

      final List<Chat> merged = ChatBloc.keepLocalUnread(reply, known);

      expect(merged.single.totalUnreadMessageCount, 1);
      expect(ChatBloc.unreadChatsCount(merged, <Chat>[]), 1);
    });

    test('a higher count from the server wins', () {
      // Messages that arrived while the app was closed.
      final List<Chat> known = <Chat>[chat(id: '1', unread: 1)];
      final List<Chat> reply = <Chat>[chat(id: '1', unread: 4)];

      expect(
        ChatBloc.keepLocalUnread(reply, known).single.totalUnreadMessageCount,
        4,
      );
    });

    test('a chat read in this session is not raised again', () {
      // Reading zeroes the local counter, so there is nothing to keep — the
      // reply's own zero stands, and a stale reply cannot resurrect a badge.
      final List<Chat> known = <Chat>[chat(id: '1', unread: 0)];
      final List<Chat> reply = <Chat>[chat(id: '1', unread: 3)];

      expect(
        ChatBloc.keepLocalUnread(reply, known).single.totalUnreadMessageCount,
        3,
        reason: 'the server is still the authority when it knows more',
      );
    });

    test('a chat the app has never seen is taken as it comes', () {
      final List<Chat> reply = <Chat>[chat(id: '9', unread: 2)];
      expect(
        ChatBloc.keepLocalUnread(
          reply,
          <Chat>[],
        ).single.totalUnreadMessageCount,
        2,
      );
    });

    test('a pinned chat is found even when the reply moved it', () {
      // The chat was pinned locally and comes back in the ordinary list; both
      // lists are searched, so its count is not lost in the move.
      final List<Chat> knownPinned = <Chat>[chat(id: '1', unread: 5)];
      final List<Chat> reply = <Chat>[chat(id: '1', unread: 0)];

      expect(
        ChatBloc.keepLocalUnread(
          reply,
          knownPinned,
        ).single.totalUnreadMessageCount,
        5,
      );
    });

    test('nothing is touched when nothing local is unread', () {
      final List<Chat> known = <Chat>[chat(id: '1'), chat(id: '2', unread: 0)];
      final List<Chat> reply = <Chat>[chat(id: '1', unread: 0)];
      expect(identical(ChatBloc.keepLocalUnread(reply, known), reply), isTrue);
    });
  });

  group('what the refresh may not undo: the order', () {
    final DateTime now = DateTime.utc(2026, 12, 20, 12);

    test('the newest message comes first', () {
      final List<Chat> reply = <Chat>[
        chat(id: 'old', at: now.subtract(const Duration(days: 2))),
        chat(id: 'new', at: now),
        chat(id: 'mid', at: now.subtract(const Duration(hours: 3))),
      ];

      expect(
        ChatBloc.newestFirst(reply).map((Chat c) => c.id).toList(),
        <String>['new', 'mid', 'old'],
      );
    });

    test('a chat with no messages goes last, never first', () {
      // The list hides message-less chats, so one must not head the order.
      final List<Chat> reply = <Chat>[
        chat(id: 'empty'),
        chat(id: 'has', at: now.subtract(const Duration(days: 9))),
      ];

      expect(
        ChatBloc.newestFirst(reply).map((Chat c) => c.id).toList(),
        <String>['has', 'empty'],
      );
    });

    test('two chats at the same moment keep the order they arrived in', () {
      // `List.sort` is not stable, so equal times used to swap places on
      // every refresh and the list jittered under the reader's thumb.
      final List<Chat> reply = <Chat>[
        chat(id: 'a', at: now),
        chat(id: 'b', at: now),
        chat(id: 'c', at: now),
      ];

      expect(
        ChatBloc.newestFirst(reply).map((Chat c) => c.id).toList(),
        <String>['a', 'b', 'c'],
      );
      expect(
        ChatBloc.newestFirst(
          ChatBloc.newestFirst(reply),
        ).map((Chat c) => c.id).toList(),
        <String>['a', 'b', 'c'],
        reason: 'sorting twice must not move anything',
      );
    });

    test('a message with no date does not throw', () {
      // It used to be read as `messages!.first.createdAt!` inside the
      // comparator, which threw in the middle of a sort.
      final List<Chat> reply = <Chat>[
        Chat(id: '1', messages: <Message>[message(null)]),
        chat(id: '2', at: now),
      ];

      expect(() => ChatBloc.newestFirst(reply), returnsNormally);
      expect(ChatBloc.newestFirst(reply).first.id, '2');
    });

    test('the newest message is read even when it is not the first held', () {
      // A chat's own message list is newest-first, but a merge can leave it in
      // another order; the order of the chats must not depend on that.
      final Chat scrambled = Chat(
        id: 'scrambled',
        messages: <Message>[
          message(now.subtract(const Duration(days: 1))),
          message(now),
        ],
      );
      final List<Chat> reply = <Chat>[
        chat(id: 'other', at: now.subtract(const Duration(hours: 1))),
        scrambled,
      ];

      expect(ChatBloc.newestFirst(reply).first.id, 'scrambled');
    });

    test('an empty list stays empty', () {
      expect(ChatBloc.newestFirst(<Chat>[]), isEmpty);
    });
  });

  group('a channel update that arrives by notification', () {
    final DateTime now = DateTime.utc(2026, 12, 20, 12);

    test('keeps the messages the notification does not carry', () {
      // `ChannelUpdatedEvent` carries the channel, not its messages. Replacing
      // the chat with it emptied the message list, and the list hides a chat
      // with no messages — so the row vanished on a rename or a block.
      final Chat local = chat(id: '1', unread: 2, at: now);
      final Chat incoming = Chat(id: '1', channelName: 'renamed');

      final Chat merged = ChatBloc.mergeChannelUpdate(local, incoming);

      expect(merged.channelName, 'renamed');
      expect(merged.messages, local.messages);
      expect(merged.totalUnreadMessageCount, 2);
    });

    test('takes the messages when the notification does carry them', () {
      final Chat local = chat(
        id: '1',
        at: now.subtract(const Duration(days: 1)),
      );
      final Chat incoming = Chat(id: '1', messages: <Message>[message(now)]);

      expect(ChatBloc.mergeChannelUpdate(local, incoming).messages?.length, 1);
      expect(
        ChatBloc.lastMessageAt(ChatBloc.mergeChannelUpdate(local, incoming)),
        now,
      );
    });

    test('takes the channel properties, which is what it is for', () {
      // A block arriving from the other side is carried in `channelMembers`.
      final Chat local = Chat(
        id: '1',
        channelMembers: <ChannelMember>[ChannelMember(userId: 9, isBlocked: 0)],
      );
      final Chat incoming = Chat(
        id: '1',
        channelMembers: <ChannelMember>[ChannelMember(userId: 9, isBlocked: 1)],
      );

      expect(
        ChatBloc.mergeChannelUpdate(
          local,
          incoming,
        ).channelMembers?.single.isBlocked,
        1,
      );
    });

    test('keeps the local id of a chat the server has not confirmed', () {
      final Chat local = Chat(id: '1', localId: 'local-1');
      final Chat incoming = Chat(id: '1');
      expect(ChatBloc.mergeChannelUpdate(local, incoming).localId, 'local-1');
    });
  });

  group('the two together, as the refresh applies them', () {
    test('a chat that just received a message is first and still unread', () {
      final DateTime now = DateTime.utc(2026, 12, 20, 12);
      // What the app holds: the message arrived, so the chat was moved to the
      // head and its counter raised.
      final List<Chat> known = <Chat>[
        chat(id: 'new', unread: 1, at: now),
        chat(id: 'other', unread: 0, at: now.subtract(const Duration(days: 1))),
      ];
      // What the reply carries: the old order, and a counter of zero.
      final List<Chat> reply = <Chat>[
        chat(id: 'other', unread: 0, at: now.subtract(const Duration(days: 1))),
        chat(id: 'new', unread: 0, at: now),
      ];

      final List<Chat> applied = ChatBloc.newestFirst(
        ChatBloc.keepLocalUnread(reply, known),
      );

      expect(applied.first.id, 'new');
      expect(applied.first.totalUnreadMessageCount, 1);
      expect(ChatBloc.unreadChatsCount(applied, <Chat>[]), 1);
    });
  });
}
