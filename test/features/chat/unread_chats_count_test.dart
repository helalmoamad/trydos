import 'package:flutter_test/flutter_test.dart';
import 'package:trydos/features/chat/data/models/my_chats_response_model.dart';
import 'package:trydos/features/chat/presentation/manager/chat_bloc.dart';

/// Test ledger · wave 01 Core runtime · unit "Unread chats count".
///
/// The badge on the chat tab counts **conversations that hold something
/// unread**, not messages. Every handler that touches the unread state
/// recomputes it from the lists, so the whole badge is this one function read
/// over whatever the lists happen to hold.
///
/// That is what made a fabricated conversation so damaging: a message from a
/// chat that was not in either list used to insert a `Chat(id: '-1')` carrying
/// a count of one. The badge rose, with no real conversation under it, and the
/// first `GetChatsEvent` — which is what opening the chat list sends — replaced
/// the pinned list and took the phantom with it. The number vanished as though
/// the chat had been read, without anything being opened.
///
/// So the rule these tests hold is the one the badge promises: the count falls
/// by exactly one when a conversation is read, and by nothing else.
void main() {
  Chat chat({String? id, String? localId, int? unread}) =>
      Chat(id: id, localId: localId, totalUnreadMessageCount: unread);

  group('what the badge counts', () {
    test('conversations, not messages', () {
      // One chat holding nine unread messages is one badge, not nine.
      expect(
        ChatBloc.unreadChatsCount(<Chat>[chat(id: '1', unread: 9)], <Chat>[]),
        1,
      );
    });

    test('a chat with nothing unread is not counted', () {
      expect(
        ChatBloc.unreadChatsCount(<Chat>[
          chat(id: '1', unread: 0),
          chat(id: '2'),
        ], <Chat>[]),
        0,
      );
    });

    test('pinned chats count the same as ordinary ones', () {
      expect(
        ChatBloc.unreadChatsCount(
          <Chat>[chat(id: '1', unread: 1)],
          <Chat>[chat(id: '2', unread: 3)],
        ),
        2,
      );
    });

    test('a chat that is in both lists is counted once', () {
      // The pinned list and the ordinary list can both carry the same chat
      // while a refresh is in flight.
      expect(
        ChatBloc.unreadChatsCount(
          <Chat>[chat(id: '1', unread: 2)],
          <Chat>[chat(id: '1', unread: 2)],
        ),
        1,
      );
    });

    test('empty lists are zero, not null', () {
      expect(ChatBloc.unreadChatsCount(<Chat>[], <Chat>[]), 0);
    });
  });

  group('reading a conversation', () {
    test('drops the count by exactly one, whatever it held', () {
      // `ReadAllMessagesEvent` zeroes that chat's own counter and recomputes.
      // The badge must fall by one — not by the number of messages it held,
      // which is what a hand-written subtraction used to do.
      final List<Chat> before = <Chat>[
        chat(id: '1', unread: 7),
        chat(id: '2', unread: 1),
        chat(id: '3', unread: 0),
      ];
      final List<Chat> after = before
          .map(
            (Chat c) =>
                c.id == '1' ? c.copyWith(totalUnreadMessageCount: 0) : c,
          )
          .toList();

      expect(ChatBloc.unreadChatsCount(before, <Chat>[]), 2);
      expect(ChatBloc.unreadChatsCount(after, <Chat>[]), 1);
    });

    test('reading the last one empties the badge', () {
      final List<Chat> before = <Chat>[chat(id: '1', unread: 4)];
      final List<Chat> after = <Chat>[chat(id: '1', unread: 0)];
      expect(ChatBloc.unreadChatsCount(before, <Chat>[]), 1);
      expect(ChatBloc.unreadChatsCount(after, <Chat>[]), 0);
    });
  });

  group('a message arriving in a conversation already on the list', () {
    test('raises the badge once, and not again for the second message', () {
      final List<Chat> none = <Chat>[chat(id: '1', unread: 0)];
      final List<Chat> one = <Chat>[chat(id: '1', unread: 1)];
      final List<Chat> two = <Chat>[chat(id: '1', unread: 2)];

      expect(ChatBloc.unreadChatsCount(none, <Chat>[]), 0);
      expect(ChatBloc.unreadChatsCount(one, <Chat>[]), 1);
      expect(
        ChatBloc.unreadChatsCount(two, <Chat>[]),
        1,
        reason: 'the second message is in a chat that is already counted',
      );
    });
  });

  group('a conversation with no server id', () {
    test('is still counted — it is a real chat awaiting confirmation', () {
      // Only the deduplication keys on `id`; a local-only chat has none yet,
      // and must not be dropped from the count for that.
      expect(
        ChatBloc.unreadChatsCount(<Chat>[
          chat(localId: 'local-1', unread: 1),
        ], <Chat>[]),
        1,
      );
    });
  });
}
