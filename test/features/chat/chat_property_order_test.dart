import 'package:flutter_test/flutter_test.dart';
import 'package:trydos/features/chat/data/models/my_chats_response_model.dart';
import 'package:trydos/features/chat/presentation/manager/chat_bloc.dart';

/// Test ledger · wave 01 Core runtime · unit "Chat property order".
///
/// Muting a conversation and archiving it change one flag on one member. They
/// are not a reason to move the row, and the user did not ask for it to move —
/// they asked for it to go quiet.
///
/// The handler used to drop the chat and re-insert it with `insert(0, …)`, so
/// a mute threw the row to the top of the list. Only pinning reorders, and it
/// has its own branch: it moves the chat between the two lists, so it has no
/// choice.
///
/// `chatsWithMembers` is what both the optimistic write and the rollback now
/// use, so the order is preserved by construction rather than by remembering
/// an index.
void main() {
  ChannelMember member({
    required int userId,
    int mute = 0,
    int archived = 0,
    int pin = 0,
  }) => ChannelMember(
    id: userId,
    userId: userId,
    mute: mute,
    archived: archived,
    pin: pin,
  );

  Chat chat({required String id, List<ChannelMember>? members}) =>
      Chat(id: id, channelMembers: members);

  /// Three chats, the middle one being the one we act on.
  List<Chat> threeChats() => <Chat>[
    chat(id: '1', members: <ChannelMember>[member(userId: 10)]),
    chat(id: '2', members: <ChannelMember>[member(userId: 20)]),
    chat(id: '3', members: <ChannelMember>[member(userId: 30)]),
  ];

  group('replacing a chat\'s members', () {
    test('leaves the row exactly where it was', () {
      final List<Chat> before = threeChats();
      final List<Chat> after = ChatBloc.chatsWithMembers(
        before,
        '2',
        <ChannelMember>[member(userId: 20, mute: 1)],
      );

      expect(after.map((Chat c) => c.id).toList(), <String>[
        '1',
        '2',
        '3',
      ], reason: 'muting must not move the row to the top');
      expect(after[1].channelMembers?.single.mute, 1);
    });

    test('does not touch the other chats', () {
      final List<Chat> after = ChatBloc.chatsWithMembers(
        threeChats(),
        '2',
        <ChannelMember>[member(userId: 20, mute: 1)],
      );
      expect(after.first.channelMembers?.single.mute, 0);
      expect(after.last.channelMembers?.single.mute, 0);
    });

    test('an id that is not in the list changes nothing', () {
      final List<Chat> before = threeChats();
      final List<Chat> after = ChatBloc.chatsWithMembers(
        before,
        'nope',
        <ChannelMember>[member(userId: 99, mute: 1)],
      );
      expect(after.map((Chat c) => c.id).toList(), <String>['1', '2', '3']);
      for (final Chat c in after) {
        expect(c.channelMembers?.single.mute, 0);
      }
    });

    test('an empty list stays empty', () {
      expect(
        ChatBloc.chatsWithMembers(<Chat>[], '1', <ChannelMember>[]),
        isEmpty,
      );
    });

    test('the first and the last row keep their places too', () {
      final List<Chat> first = ChatBloc.chatsWithMembers(
        threeChats(),
        '1',
        <ChannelMember>[member(userId: 10, mute: 1)],
      );
      expect(first.map((Chat c) => c.id).toList(), <String>['1', '2', '3']);

      final List<Chat> last = ChatBloc.chatsWithMembers(
        threeChats(),
        '3',
        <ChannelMember>[member(userId: 30, mute: 1)],
      );
      expect(last.map((Chat c) => c.id).toList(), <String>['1', '2', '3']);
    });
  });

  group('rolling a failed change back', () {
    test('restores the flags the chat had before, and only those', () {
      // The rollback hands back the members the chat was holding, so a mute
      // that failed leaves mute as it was — and leaves `archived` alone.
      //
      // The old rollback flipped both flags, and flipped them off the
      // original value rather than the optimistic one, so a failed mute left
      // the chat muted and its archived flag inverted.
      final List<ChannelMember> original = <ChannelMember>[
        member(userId: 20, archived: 1),
      ];
      final List<Chat> optimistic = ChatBloc.chatsWithMembers(
        <Chat>[chat(id: '2', members: original)],
        '2',
        <ChannelMember>[member(userId: 20, mute: 1, archived: 1)],
      );
      expect(optimistic.single.channelMembers?.single.mute, 1);

      final List<Chat> rolledBack = ChatBloc.chatsWithMembers(
        optimistic,
        '2',
        original,
      );
      expect(rolledBack.single.channelMembers?.single.mute, 0);
      expect(
        rolledBack.single.channelMembers?.single.archived,
        1,
        reason: 'the archived flag was never part of this change',
      );
    });
  });
}
