import 'package:flutter_test/flutter_test.dart';
import 'package:trydos/features/chat/presentation/utils/chat_presence.dart';

/// Test ledger · wave 01 Core runtime · unit "Chat presence".
///
/// Two devices talk through one node per user: each writes its own time there,
/// each reads the other's. "Online now" is a reading of that time, not a flag,
/// so the whole feature rests on the window, the heartbeat that feeds it, and
/// the two shapes the value arrives in.
///
/// Before this, nothing read the node at all — the one line that subscribed was
/// commented out — so neither "online" nor "last seen" ever appeared. These
/// tests hold the arithmetic that line now feeds.
void main() {
  final DateTime now = DateTime.utc(2026, 12, 19, 12);

  setUp(ChatPresence.forgetAll);

  group('the window and the heartbeat', () {
    test('the heartbeat is shorter than the window', () {
      // Otherwise a user blinks between online and last-seen whenever a beat
      // is late: the window would expire before the next one arrives.
      expect(
        ChatPresence.heartbeat,
        lessThan(ChatPresence.onlineWindow),
        reason: 'the beat must land well inside the window',
      );
    });

    test('and leaves room for a late beat, not just a hair', () {
      expect(
        ChatPresence.onlineWindow - ChatPresence.heartbeat,
        greaterThanOrEqualTo(const Duration(minutes: 2)),
      );
    });
  });

  group('reading "online now"', () {
    test('a fresh time is online', () {
      expect(ChatPresence.isOnline(now, now: now), isTrue);
      expect(
        ChatPresence.isOnline(
          now.subtract(const Duration(minutes: 2)),
          now: now,
        ),
        isTrue,
      );
    });

    test('the edge of the window is still online', () {
      expect(
        ChatPresence.isOnline(
          now.subtract(ChatPresence.onlineWindow),
          now: now,
        ),
        isTrue,
      );
    });

    test('a second past the window is not', () {
      expect(
        ChatPresence.isOnline(
          now.subtract(ChatPresence.onlineWindow + const Duration(seconds: 1)),
          now: now,
        ),
        isFalse,
      );
    });

    test('a time in the future counts as online', () {
      // The other device's clock can run a little ahead of ours. Reading that
      // as an absence would show "last seen" for someone typing right now.
      expect(
        ChatPresence.isOnline(now.add(const Duration(minutes: 1)), now: now),
        isTrue,
      );
    });

    test('nothing known is not online', () {
      expect(ChatPresence.isOnline(null, now: now), isFalse);
    });

    test('a local time is compared in utc', () {
      // A value parsed without a zone must not be read as five hours stale.
      final DateTime localNow = now.toLocal();
      expect(ChatPresence.isOnline(localNow, now: now), isTrue);
    });
  });

  group('the clock both sides share', () {
    // The node holds server time: the writer publishes `deviceNow + offset`,
    // where the offset is the server-minus-device minutes that
    // `GetDateTimeEvent` stores. The reader must compare against the same
    // clock — `deviceNow + its own offset` — because the two devices share no
    // other reference.
    //
    // This used to disagree in the same path: one publisher wrote server time,
    // the other wrote device time, and the reader compared against device
    // time. On a device whose clock is right the offset is zero and all three
    // agree by luck, which is why it looked correct.
    final DateTime publishedNow = now; // the friend is online right this second

    test('a reader whose clock runs ahead still sees them online', () {
      // The failure this closes: ten minutes ahead put every friend past the
      // five-minute window, so nobody was ever "online now".
      const Duration deviceIsAhead = Duration(minutes: 10);
      final DateTime deviceNow = now.add(deviceIsAhead);
      final Duration offset = -deviceIsAhead; // server minus device

      expect(ChatPresence.isOnline(publishedNow, now: deviceNow), isFalse);
      expect(
        ChatPresence.isOnline(publishedNow, now: deviceNow.add(offset)),
        isTrue,
      );
    });

    test('a reader whose clock runs behind does not see a stale one', () {
      // And the other way: behind the server, a last-seen from half an hour
      // ago would read as fresh.
      const Duration deviceIsBehind = Duration(minutes: 30);
      final DateTime deviceNow = now.subtract(deviceIsBehind);
      const Duration offset = deviceIsBehind;
      final DateTime stale = now.subtract(const Duration(minutes: 28));

      expect(ChatPresence.isOnline(stale, now: deviceNow), isTrue);
      expect(ChatPresence.isOnline(stale, now: deviceNow.add(offset)), isFalse);
    });

    test('a correct clock needs no correction', () {
      expect(ChatPresence.isOnline(publishedNow, now: now), isTrue);
    });
  });

  group('the two shapes the node holds', () {
    test('an iso string, which the heartbeat writes', () {
      expect(
        ChatPresence.parse('2026-12-19T12:00:00.000Z'),
        DateTime.utc(2026, 12, 19, 12),
      );
    });

    test('a server timestamp in milliseconds, which onDisconnect writes', () {
      // The client cannot know the moment it dies, so the server stamps it.
      // Without reading this shape, the last beat stands and the user looks
      // online for minutes after leaving.
      final int ms = DateTime.utc(2026, 12, 19, 12).millisecondsSinceEpoch;
      expect(ChatPresence.parse(ms), DateTime.utc(2026, 12, 19, 12));
      expect(ChatPresence.parse(ms.toDouble()), DateTime.utc(2026, 12, 19, 12));
    });

    test('an iso string with no zone is read as utc', () {
      expect(
        ChatPresence.parse('2026-12-19 12:00:00'),
        DateTime.utc(2026, 12, 19, 12),
      );
    });

    test('nothing readable is nothing, never a throw', () {
      for (final Object? bad in <Object?>[
        null,
        '',
        '   ',
        'null',
        'abc',
        0,
        -5,
      ]) {
        expect(
          () => ChatPresence.parse(bad),
          returnsNormally,
          reason: 'value: $bad',
        );
        expect(ChatPresence.parse(bad), isNull, reason: 'value: $bad');
      }
    });
  });

  group('remembering each friend separately', () {
    test('one friend does not overwrite another', () {
      // The old state held a single string for every conversation, so the
      // last friend to report hid the rest.
      ChatPresence.remember(1, now);
      ChatPresence.remember(2, now.subtract(const Duration(hours: 3)));

      expect(ChatPresence.isOnline(ChatPresence.of(1), now: now), isTrue);
      expect(ChatPresence.isOnline(ChatPresence.of(2), now: now), isFalse);
    });

    test('a later time replaces an earlier one', () {
      ChatPresence.remember(1, now.subtract(const Duration(hours: 1)));
      ChatPresence.remember(1, now);
      expect(ChatPresence.of(1), now);
    });

    test('an unknown friend is simply unknown', () {
      expect(ChatPresence.of(99), isNull);
      expect(ChatPresence.of(null), isNull);
    });

    test('the same time twice does not notify', () {
      // Firebase re-fires `onValue` with the value it already sent, and each
      // repeat used to rebuild the header.
      int notifications = 0;
      void count() => notifications++;
      ChatPresence.lastSeen.addListener(count);
      addTearDown(() => ChatPresence.lastSeen.removeListener(count));

      ChatPresence.remember(1, now);
      ChatPresence.remember(1, now);
      ChatPresence.remember(1, now);

      expect(notifications, 1);
    });

    test('logging out forgets everyone', () {
      ChatPresence.remember(1, now);
      ChatPresence.remember(2, now);
      ChatPresence.forgetAll();
      expect(ChatPresence.of(1), isNull);
      expect(ChatPresence.of(2), isNull);
    });
  });
}
