import 'package:flutter_test/flutter_test.dart';
import 'package:trydos/features/chat/data/models/my_chats_response_model.dart';
import 'package:trydos/features/chat/presentation/manager/chat_block_status.dart';
import 'package:trydos/features/chat/presentation/manager/chat_state.dart';

/// Test ledger · wave 01 Core runtime · unit "Chat block status".
///
/// While a conversation is open, the composer must close and the "you cannot
/// send messages" bar must take its place the moment the state says this chat
/// is blocked — whichever way the block arrived:
///
///   * I blocked them from this screen (the bloc sets the member flag), or
///   * they blocked me, which reaches us inside `channelMembers` on the next
///     chats response or on a `ChannelUpdatedEvent` notification, where the
///     whole channel is replaced.
///
/// The screen used to watch only `blockOrDeleteBlockUserStatus`, which changes
/// for the first of those and not the second — so a block that arrived from
/// the server left the composer open in front of someone who had blocked us.
/// The screen now compares this predicate between states, so it is the thing
/// the rebuild depends on and is worth its own tests.
void main() {
  /// A channel member, blocked or not.
  ChannelMember member({required int userId, int isBlocked = 0}) =>
      ChannelMember(id: userId, userId: userId, isBlocked: isBlocked);

  /// A chat with its members.
  Chat chat({String? id, String? localId, List<ChannelMember>? members}) =>
      Chat(id: id, localId: localId, channelMembers: members);

  ChatState stateWith({List<Chat>? chats, List<Chat>? pinned}) =>
      ChatState(chats: chats ?? <Chat>[], pinnedChats: pinned ?? <Chat>[]);

  group('a chat in the ordinary list', () {
    test('is blocked when any member carries the flag', () {
      final ChatState state = stateWith(
        chats: <Chat>[
          chat(
            id: '7',
            members: <ChannelMember>[
              member(userId: 1),
              member(userId: 2, isBlocked: 1),
            ],
          ),
        ],
      );
      expect(isChatBlocked(state, '7'), isTrue);
    });

    test('is not blocked when no member carries it', () {
      final ChatState state = stateWith(
        chats: <Chat>[
          chat(
            id: '7',
            members: <ChannelMember>[member(userId: 1), member(userId: 2)],
          ),
        ],
      );
      expect(isChatBlocked(state, '7'), isFalse);
    });

    test('does not read another chat', () {
      final ChatState state = stateWith(
        chats: <Chat>[
          chat(id: '7', members: <ChannelMember>[member(userId: 1)]),
          chat(
            id: '8',
            members: <ChannelMember>[member(userId: 2, isBlocked: 1)],
          ),
        ],
      );
      expect(isChatBlocked(state, '7'), isFalse);
      expect(isChatBlocked(state, '8'), isTrue);
    });
  });

  group('a chat in the pinned list', () {
    test('is found there too', () {
      final ChatState state = stateWith(
        chats: <Chat>[chat(id: '7')],
        pinned: <Chat>[
          chat(
            id: '9',
            members: <ChannelMember>[member(userId: 3, isBlocked: 1)],
          ),
        ],
      );
      expect(isChatBlocked(state, '9'), isTrue);
    });
  });

  group('a chat that has no server id yet', () {
    test('is matched by its local id', () {
      // A conversation opened from a contact carries only a local id until the
      // server confirms it.
      final ChatState state = stateWith(
        chats: <Chat>[
          chat(
            localId: 'local-3',
            members: <ChannelMember>[member(userId: 4, isBlocked: 1)],
          ),
        ],
      );
      expect(isChatBlocked(state, 'local-3'), isTrue);
    });
  });

  group('what must never throw, because this is asked inside build', () {
    test('a chat that is in neither list', () {
      // The hand-written lookup this replaced called `firstWhere` with no
      // `orElse` on the pinned list, so an unknown id brought the build down.
      final ChatState state = stateWith(chats: <Chat>[chat(id: '7')]);
      expect(() => isChatBlocked(state, 'nope'), returnsNormally);
      expect(isChatBlocked(state, 'nope'), isFalse);
    });

    test('both lists empty', () {
      expect(isChatBlocked(stateWith(), '7'), isFalse);
    });

    test('a chat with no members at all', () {
      final ChatState state = stateWith(chats: <Chat>[chat(id: '7')]);
      expect(isChatBlocked(state, '7'), isFalse);
    });

    test('a chat with an empty member list', () {
      final ChatState state = stateWith(
        chats: <Chat>[chat(id: '7', members: <ChannelMember>[])],
      );
      expect(isChatBlocked(state, '7'), isFalse);
    });
  });

  group('the two ways a block reaches the screen', () {
    test('the chats response carries a blocked member', () {
      // `GetChatsEvent` replaces the list; the flag comes with it.
      final ChatState before = stateWith(
        chats: <Chat>[
          chat(id: '7', members: <ChannelMember>[member(userId: 2)]),
        ],
      );
      final ChatState after = stateWith(
        chats: <Chat>[
          chat(
            id: '7',
            members: <ChannelMember>[member(userId: 2, isBlocked: 1)],
          ),
        ],
      );
      expect(isChatBlocked(before, '7'), isFalse);
      expect(isChatBlocked(after, '7'), isTrue);
      expect(
        isChatBlocked(before, '7') != isChatBlocked(after, '7'),
        isTrue,
        reason: 'this inequality is what makes the screen rebuild',
      );
    });

    test('a ChannelUpdatedEvent replaces the whole channel', () {
      // The notification carries `channel`, and the bloc swaps the Chat object
      // wholesale — members included. Nothing else in the state changes, which
      // is why watching the block action status alone missed it.
      final ChatState before = stateWith(
        chats: <Chat>[
          chat(id: '7', members: <ChannelMember>[member(userId: 2)]),
        ],
      );
      final Chat replaced = chat(
        id: '7',
        members: <ChannelMember>[member(userId: 2, isBlocked: 1)],
      );
      final ChatState after = stateWith(chats: <Chat>[replaced]);

      expect(isChatBlocked(before, '7'), isFalse);
      expect(isChatBlocked(after, '7'), isTrue);
    });

    test('unblocking opens it again', () {
      final ChatState blocked = stateWith(
        chats: <Chat>[
          chat(
            id: '7',
            members: <ChannelMember>[member(userId: 2, isBlocked: 1)],
          ),
        ],
      );
      final ChatState freed = stateWith(
        chats: <Chat>[
          chat(id: '7', members: <ChannelMember>[member(userId: 2)]),
        ],
      );
      expect(isChatBlocked(blocked, '7'), isTrue);
      expect(isChatBlocked(freed, '7'), isFalse);
    });
  });
}
