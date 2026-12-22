import 'package:flutter_test/flutter_test.dart';
import 'package:trydos/features/chat/data/models/my_chats_response_model.dart';
import 'package:trydos/features/chat/presentation/manager/chat_block_status.dart';
import 'package:trydos/features/chat/presentation/manager/chat_event.dart';
import 'package:trydos/features/chat/presentation/manager/chat_state.dart';

/// Test ledger · wave 01 Core runtime · unit "Channel membership changed".
///
/// The server sends a silent notification when a block is placed or lifted:
///
/// ```json
/// { "type": "ChannelMembershipChangedEvent", "data": "{}" }
/// ```
///
/// The payload is empty on purpose — the news is only *that something
/// changed*. The app answers by reading `my_channels` again, with no
/// timestamp, and the truth arrives inside `channel_members`: `is_blocked` on
/// the member row matching the signed-in user, 1 for blocked and 0 for not.
///
/// So the part worth holding in tests is the reading: the field survives the
/// shapes a fresh server field arrives in, and the verdict is drawn from it
/// correctly. The delivery itself — the notification branch and the refresh on
/// resume — is held by the device test.
void main() {
  const int me = 5;
  const int them = 9;

  /// A `channel_members` entry as `my_channels` returns it.
  Map<String, dynamic> memberJson(int userId, Object? isBlocked) =>
      <String, dynamic>{
        'id': userId,
        'user_id': userId,
        'channel_id': '10',
        'pin': 0,
        'archived': 0,
        'mute': 0,
        'is_blocked': isBlocked,
      };

  ChatState stateWith(List<ChannelMember> members) => ChatState(
    chats: <Chat>[Chat(id: '10', channelMembers: members)],
  );

  group('reading is_blocked off the member row', () {
    test('1 is blocked and 0 is not, as the contract says', () {
      expect(ChannelMember.fromJson(memberJson(me, 1)).isBlocked, 1);
      expect(ChannelMember.fromJson(memberJson(me, 0)).isBlocked, 0);
    });

    test('a missing field is simply not blocked', () {
      final Map<String, dynamic> json = memberJson(me, null)
        ..remove('is_blocked');
      expect(ChannelMember.fromJson(json).isBlocked, isNull);
      expect(
        isChatBlocked(
          stateWith(<ChannelMember>[ChannelMember.fromJson(json)]),
          '10',
        ),
        isFalse,
      );
    });

    test('the shapes a new server field arrives in are all read', () {
      // This one was a plain `json["is_blocked"]`. A field this young can come
      // back as a string, a bool or a float, and each of those used to throw
      // *inside* `fromJson` — which drops the parse of the whole
      // `my_channels` reply, so there would be no chat list at all, never
      // mind a block.
      for (final Object shape in <Object>[1, '1', 1.0, true]) {
        expect(
          ChannelMember.fromJson(memberJson(me, shape)).isBlocked,
          1,
          reason: 'blocked, sent as ${shape.runtimeType} $shape',
        );
      }
      for (final Object shape in <Object>[0, '0', 0.0, false]) {
        expect(
          ChannelMember.fromJson(memberJson(me, shape)).isBlocked,
          0,
          reason: 'not blocked, sent as ${shape.runtimeType} $shape',
        );
      }
    });

    test('nothing readable never throws — the whole reply rides on it', () {
      expect(
        () => ChannelMember.fromJson(memberJson(me, 'unexpected')),
        returnsNormally,
      );
    });
  });

  group('the verdict the screen draws', () {
    test('blocked when my own member row carries the flag', () {
      // They blocked me: the flag lands on the row matching the signed-in
      // user, which is what the server contract names.
      final ChatState state = stateWith(<ChannelMember>[
        ChannelMember.fromJson(memberJson(me, 1)),
        ChannelMember.fromJson(memberJson(them, 0)),
      ]);
      expect(isChatBlocked(state, '10'), isTrue);
    });

    test('blocked when the other row carries it — I blocked them', () {
      final ChatState state = stateWith(<ChannelMember>[
        ChannelMember.fromJson(memberJson(me, 0)),
        ChannelMember.fromJson(memberJson(them, 1)),
      ]);
      expect(
        isChatBlocked(state, '10'),
        isTrue,
        reason: 'the composer closes whichever side placed the block',
      );
    });

    test('lifting the block opens it again', () {
      final ChatState blocked = stateWith(<ChannelMember>[
        ChannelMember.fromJson(memberJson(me, 1)),
        ChannelMember.fromJson(memberJson(them, 0)),
      ]);
      final ChatState lifted = stateWith(<ChannelMember>[
        ChannelMember.fromJson(memberJson(me, 0)),
        ChannelMember.fromJson(memberJson(them, 0)),
      ]);

      expect(isChatBlocked(blocked, '10'), isTrue);
      expect(isChatBlocked(lifted, '10'), isFalse);
    });
  });

  group('the refresh the event asks for', () {
    test('carries no timestamp, so the server answers with the state now', () {
      // `my_channels` reads the timestamp as "give me what is older than
      // this", which is the paging call. The membership refresh must ask for
      // the current state instead.
      const GetChatsEvent refresh = GetChatsEvent(limit: 10, forced: true);

      expect(refresh.timeStamp, isNull);
      expect(refresh.getWithPagination, isNull);
    });

    test('is marked as one that may not be dropped', () {
      // Fetching chats is skipped while another fetch runs, and its reply is
      // thrown away while a message is being sent or received. Both are fine
      // for a periodic refresh and wrong for this one: the block news comes
      // once, and dropping it leaves the composer open to someone who blocked
      // you.
      expect(const GetChatsEvent(limit: 10, forced: true).forced, isTrue);
      expect(
        const GetChatsEvent(limit: 10).forced,
        isFalse,
        reason: 'ordinary refreshes keep the old, cheaper behaviour',
      );
    });
  });
}
