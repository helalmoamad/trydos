import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trydos/common/helper/media_url.dart';

/// Test ledger · wave 01 Core runtime · unit "Story and chat media urls".
///
/// The reader half of the "no host in the saved value" migration. New rows hold
/// a path with no host, so the app has to add the host itself; old rows hold a
/// full url and must keep rendering exactly as they do today.
///
/// The contract is one-directional and the tests are written to hold it: this
/// unit **never returns less than what was displayed before it existed**. An
/// earlier version also blocked unknown hosts and treated shapeless values as
/// missing — the live data had more shapes than that, and chat images went
/// blank. So every non-path value is returned byte for byte, and the strict
/// checks live in `pathOf`, which only ever feeds a write.
void main() {
  const String host = 'https://media.test';

  setUp(() {
    // The real file ends the value with a slash, and every path starts with
    // one — the pair is what used to produce `//` in a saved url.
    dotenv.testLoad(
      fileInput:
          'MEDIA_SERVER_URL=$host/\n'
          'Media_S3_Server=$host/image/upload\n'
          'Images_Url=https://res.cloudinary.com/demo/image/upload/v1\n',
    );
  });

  group('the base', () {
    test('is the host alone — no path and no trailing slash', () {
      expect(MediaUrl.base, host);
    });

    test('never carries the delivery folder of the other base', () {
      // `Media_S3_Server` ends in `/image/upload`; reading it here would
      // double that segment on every story path.
      expect(MediaUrl.base.endsWith('/image/upload'), isFalse);
    });
  });

  group('the one thing this unit adds: a path gets the host', () {
    test('a path with no host is built on the plain base', () {
      expect(
        MediaUrl.display('/image/upload/stories/1781.jpg'),
        '$host/image/upload/stories/1781.jpg',
      );
      expect(
        MediaUrl.display('/chat/file/9f2c.jpg'),
        '$host/chat/file/9f2c.jpg',
      );
    });

    test('exactly one slash joins them', () {
      final String? built = MediaUrl.display('/chat/file/9f2c.jpg');
      expect(built, isNot(contains('//chat')));
      expect(built, '$host/chat/file/9f2c.jpg');
    });

    test('the video variant query survives', () {
      // `?target=story` and `?target=snapshot` pick the rendered variant;
      // dropping the query plays the wrong file.
      expect(
        MediaUrl.display('/video/upload/stories/1781.mp4?target=story'),
        '$host/video/upload/stories/1781.mp4?target=story',
      );
    });

    test('the delivery segment is not added twice', () {
      final String? built = MediaUrl.display('/image/upload/stories/1781.jpg');
      expect('image/upload'.allMatches(built!).length, 1);
    });

    test('a local file path is NOT a server path', () {
      // A picked photo, a recorded voice note and a downloaded file all have
      // absolute local paths that start with a slash too. Reading the slash
      // alone as "server path" turns every outgoing attachment into a url on
      // the media host, and nothing sent would render.
      for (final String local in <String>[
        '/data/user/0/com.trydos.www/cache/image_picker_1781.jpg',
        '/data/user/0/com.trydos.www/cache/voice_1781.m4a',
        '/storage/emulated/0/Download/photo.jpg',
        '/private/var/mobile/Containers/Data/Application/x/tmp/photo.jpg',
      ]) {
        expect(
          MediaUrl.display(local),
          local,
          reason: 'a device path must never be given a host: $local',
        );
      }
    });

    test('an unknown server root is left alone rather than guessed', () {
      // Narrowing can only take away the new behaviour, never the old one.
      expect(MediaUrl.display('/audio/upload/x.m4a'), '/audio/upload/x.m4a');
    });
  });

  group('everything else is returned byte for byte', () {
    test('every shape the live data is known to hold', () {
      // Each of these renders today. Any of them coming back changed — or
      // null — is a media file going blank in someone\'s chat.
      for (final String untouched in <String>[
        // a full url on the current media host
        '$host/image/upload/stories/1781.jpg',
        // a full url on a retired host
        'https://res.cloudinary.com/demo/image/upload/v1/photo.jpg',
        // a host this app has never heard of
        'https://other.example.com/chat/file/x.jpg',
        // no scheme at all — the shape `mediaDisplayUrl`\'s own test records
        'res.cloudinary.com/demo/image/upload/v1/photo.jpg',
        // a sub-path with no leading slash
        'rating_orders/uuid.jpg',
        // a bare file name
        'uuid.jpg',
        // http, and a port
        'http://127.0.0.1:8080/x.jpg',
      ]) {
        expect(
          MediaUrl.display(untouched),
          untouched,
          reason: 'must pass through unchanged: $untouched',
        );
      }
    });

    test('absence stays exactly as absent as it was', () {
      // The widgets already read '' and 'null' as "no image"; turning one
      // into the other would move that decision without asking.
      expect(MediaUrl.display(null), isNull);
      expect(MediaUrl.display(''), '');
      expect(MediaUrl.display('null'), 'null');
      expect(MediaUrl.display('false'), 'false');
      expect(MediaUrl.display('undefined'), 'undefined');
    });
  });

  group('the extension reads at the call site', () {
    test('asMediaUrl keeps null and asMediaUrlOrEmpty flattens it', () {
      expect('/chat/file/9f2c.jpg'.asMediaUrl, '$host/chat/file/9f2c.jpg');
      expect(null.asMediaUrl, isNull);

      // The display sites that force-unwrapped now take the empty string, so
      // an absent row renders the missing-file state instead of throwing.
      expect(null.asMediaUrlOrEmpty, '');
      expect(''.asMediaUrlOrEmpty, '');
      expect('uuid.jpg'.asMediaUrlOrEmpty, 'uuid.jpg');
    });
  });

  group('pathOf — the write half, where strictness belongs', () {
    test('takes the path and its query off a known host', () {
      expect(
        MediaUrl.pathOf('$host/chat/file/9f2c.jpg'),
        '/chat/file/9f2c.jpg',
      );
      expect(
        MediaUrl.pathOf('$host/video/upload/stories/1.mp4?target=snapshot'),
        '/video/upload/stories/1.mp4?target=snapshot',
      );
    });

    test('a path is already a path', () {
      expect(MediaUrl.pathOf('/chat/file/9f2c.jpg'), '/chat/file/9f2c.jpg');
    });

    test('an unknown host yields nothing — that is an upload error', () {
      // Here the strictness costs nothing: refusing to save a stray host
      // hides no media, while saving one would persist it for everyone.
      expect(
        MediaUrl.pathOf('https://other.example.com/chat/file/x.jpg'),
        isNull,
      );
    });

    test('a known host is recognised by host, not by text', () {
      // A plain string match would call this known, because the real host
      // appears inside the path.
      expect(
        MediaUrl.pathOf('https://other.example.com/media.test/x.jpg'),
        isNull,
      );
      expect(MediaUrl.isKnownHost('$host/image/upload/x.jpg'), isTrue);
    });
  });
}
