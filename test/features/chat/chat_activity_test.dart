import 'package:flutter_test/flutter_test.dart';
import 'package:trydos/features/app/blocs/app_bloc/app_bloc.dart';
import 'package:trydos/features/app/blocs/app_bloc/app_event.dart';
import 'package:trydos/features/chat/data/models/my_chats_response_model.dart';
import 'package:trydos/features/chat/presentation/utils/firebase_presence.dart';

/// Test ledger · wave 01 Core runtime · unit "Chat activity".
///
/// Activity is the line a conversation row shows instead of its last message:
/// "typing…", "recording a voice note…", "sending a file…". One side writes it
/// to a Firebase node, the other reads that node and puts it in `AppBloc`,
/// and the row renders whatever is in there.
///
/// Presence ("online now" / "last seen") is a separate thing and is covered by
/// `chat_presence_test.dart`. The list row shows activity only.
///
/// These tests hold the two pieces of that path which are pure and can be run
/// without Firebase: the bloc that stores the activity, and the member lookup
/// both the reader and the writer use to find who the other side is.
void main() {
  group('the bloc that holds each conversation\'s activity', () {
    late AppBloc bloc;

    setUp(() => bloc = AppBloc());
    tearDown(() => bloc.close());

    /// Lets the bloc work through the events it was given.
    Future<void> settle() => Future<void>.delayed(Duration.zero);

    test('an activity is recorded under its conversation', () async {
      bloc.add(AddUserToTypingList(7, 10, 'typing...'));
      await settle();

      expect(bloc.state.pusherActivityIds[10], 7);
      expect(bloc.state.pusherActivityDescription[10], 'typing...');
    });

    test('a new activity replaces the one before it', () async {
      // The guard here used to be `containsKey` alone, so the first activity
      // in a conversation was written and then locked: someone who typed and
      // then picked a photo stayed "typing…" on the other side until the node
      // was removed. The file picker writes its activity without removing the
      // typing one first, so this is the ordinary case, not a rare one.
      bloc.add(AddUserToTypingList(7, 10, 'typing...'));
      await settle();
      bloc.add(AddUserToTypingList(7, 10, 'sending file...'));
      await settle();

      expect(bloc.state.pusherActivityDescription[10], 'sending file...');
    });

    test('the same activity twice does not emit twice', () async {
      // Firebase re-fires `onValue` with the value it already sent, and every
      // emit here rebuilds every row in the list.
      final List<Object?> seen = <Object?>[];
      final sub = bloc.stream.listen(
        (state) => seen.add(state.pusherActivityDescription[10]),
      );
      addTearDown(sub.cancel);

      bloc.add(AddUserToTypingList(7, 10, 'typing...'));
      await settle();
      bloc.add(AddUserToTypingList(7, 10, 'typing...'));
      await settle();
      bloc.add(AddUserToTypingList(7, 10, 'typing...'));
      await settle();

      expect(seen, <Object?>['typing...']);
    });

    test('two conversations are held apart', () async {
      bloc.add(AddUserToTypingList(7, 10, 'typing...'));
      bloc.add(AddUserToTypingList(8, 11, 'recording...'));
      await settle();

      expect(bloc.state.pusherActivityDescription[10], 'typing...');
      expect(bloc.state.pusherActivityDescription[11], 'recording...');
    });

    test('removing clears the row, not the other rows', () async {
      bloc.add(AddUserToTypingList(7, 10, 'typing...'));
      bloc.add(AddUserToTypingList(8, 11, 'recording...'));
      await settle();
      bloc.add(RemoveUserFromTypingList(10));
      await settle();

      expect(bloc.state.pusherActivityIds.containsKey(10), isFalse);
      expect(bloc.state.pusherActivityDescription[10], isNull);
      expect(bloc.state.pusherActivityDescription[11], 'recording...');
    });

    test('removing an activity that was never there emits nothing', () async {
      int emits = 0;
      final sub = bloc.stream.listen((_) => emits++);
      addTearDown(sub.cancel);

      bloc.add(RemoveUserFromTypingList(99));
      await settle();

      expect(emits, 0);
    });
  });

  group('finding the other side of a conversation', () {
    // Both ends of the feature run through this: the reader subscribes to
    // `Transaction/{friend}/{me}` and the writer writes to
    // `Transaction/{me}/{friend}`. A wrong id here means one side writes where
    // nobody is reading.
    const int me = 5;

    Chat chatOf(List<ChannelMember>? members) =>
        Chat(id: '10', channelMembers: members);

    test('the member who is not me', () {
      final Chat chat = chatOf(<ChannelMember>[
        ChannelMember(userId: me),
        ChannelMember(userId: 9),
      ]);
      expect(FirebasePresence.otherMemberIdOf(chat, me), 9);
    });

    test('whichever order the members arrive in', () {
      final Chat chat = chatOf(<ChannelMember>[
        ChannelMember(userId: 9),
        ChannelMember(userId: me),
      ]);
      expect(FirebasePresence.otherMemberIdOf(chat, me), 9);
    });

    test('the id inside `user` when `userId` is missing', () {
      // Both shapes come back from the server, and the old lookup read only
      // one of them depending on the call site.
      final Chat chat = chatOf(<ChannelMember>[
        ChannelMember(userId: me),
        ChannelMember(user: User(id: 9)),
      ]);
      expect(FirebasePresence.otherMemberIdOf(chat, me), 9);
    });

    test('nothing, for a conversation with no members yet', () {
      // A chat opened from a notification before its list arrives. The old
      // code wrote `channelMembers!` here and threw — inside a loop over every
      // conversation, so one short chat took the rest of the list with it.
      expect(FirebasePresence.otherMemberIdOf(chatOf(null), me), isNull);
      expect(
        FirebasePresence.otherMemberIdOf(chatOf(<ChannelMember>[]), me),
        isNull,
      );
    });

    test('nothing, when I am the only member', () {
      final Chat chat = chatOf(<ChannelMember>[ChannelMember(userId: me)]);
      expect(FirebasePresence.otherMemberIdOf(chat, me), isNull);
    });

    test('nothing, when the members carry no id at all', () {
      final Chat chat = chatOf(<ChannelMember>[
        ChannelMember(),
        ChannelMember(),
      ]);
      // It used to answer the string "null" here and remove
      // `Transaction/{me}/null`, leaving the real node — and "typing…" — in
      // place on the other side.
      expect(FirebasePresence.otherMemberIdOf(chat, me), isNull);
    });
  });
}
