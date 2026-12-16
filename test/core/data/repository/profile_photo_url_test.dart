import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trydos/common/constant/configuration/prefs_key.dart';
import 'package:trydos/core/data/repository/prefs_repository_impl.dart';

/// Test ledger · wave 01 Core runtime · unit "Profile photo url".
///
/// The avatar is read from preferences in many places — the profile card, the
/// photo screen, the bottom bar, the chat header — and all of them go through
/// these two getters. The value arrives in more than one shape, because the
/// five places that save it do not agree: four save what the server sent, and
/// one used to save a url it had already built.
///
/// The old getter decided by host name (`media_server`), a host no longer in
/// use, so it was false for everything and the base was glued on top —
/// including on top of a finished url. That is why the avatar came out broken
/// rather than missing.
void main() {
  const String base = 'https://media.test/image/upload';
  late PrefsRepositoryImpl repo;

  /// Builds the repository over a preferences store holding [stored].
  Future<PrefsRepositoryImpl> withStored(String? stored) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      if (stored != null) PrefsKey.profilePhoto: stored,
      if (stored != null) PrefsKey.chatPhoto: stored,
    });
    return PrefsRepositoryImpl(
      await SharedPreferences.getInstance(),
      const FlutterSecureStorage(),
    );
  }

  setUp(() {
    dotenv.testLoad(fileInput: 'Media_S3_Server=$base\n');
  });

  group('a value the server sent', () {
    test('a sub path is joined with exactly one slash', () async {
      repo = await withStored('customers/profile/abc.jpg');
      expect(repo.myProfilePhoto, '$base/customers/profile/abc.jpg');
      expect(repo.myChatPhoto, '$base/customers/profile/abc.jpg');
    });

    test('a leading slash does not become two', () async {
      repo = await withStored('/customers/profile/abc.jpg');
      expect(repo.myProfilePhoto, '$base/customers/profile/abc.jpg');
    });

    test('a bare file name is joined, not glued', () async {
      // The old code produced `…/image/uploadabc.jpg`, which loads nothing.
      repo = await withStored('abc.jpg');
      expect(repo.myProfilePhoto, '$base/abc.jpg');
    });
  });

  group('a url that was already built', () {
    test('is returned untouched, not built on again', () async {
      // This is what one save site used to store. The base being glued in
      // front of it is what broke the avatar.
      const String ready = '$base/customers/profile/abc.jpg';
      repo = await withStored(ready);
      expect(repo.myProfilePhoto, ready);
      expect(repo.myChatPhoto, ready);
    });

    test('a url on a retired host is still returned untouched', () async {
      const String old =
          'https://res.cloudinary.com/demo/image/upload/v1/abc.jpg';
      repo = await withStored(old);
      expect(repo.myProfilePhoto, old);
    });

    test('the delivery folder is never written twice', () async {
      repo = await withStored('/image/upload/customers/profile/abc.jpg');
      final String? out = repo.myProfilePhoto;
      expect('image/upload'.allMatches(out!).length, 1);
    });
  });

  group('absence reads as absence', () {
    test('empty, missing and the text forms of nothing', () async {
      for (final String? absent in <String?>[
        null,
        '',
        '   ',
        'null',
        'undefined',
      ]) {
        repo = await withStored(absent);
        expect(repo.myProfilePhoto, isNull, reason: 'stored: $absent');
        expect(repo.myChatPhoto, isNull, reason: 'stored: $absent');
      }
    });

    test('def.png is the server mark for "the photo was removed"', () async {
      // `photo_page_v2` sends `def.png` to delete the photo, so reading it
      // back as a url asked the network for a file named def.png. The screen
      // did guard against it, but by comparing the built url to the literal
      // 'def.png' — a test that could never be true.
      repo = await withStored('def.png');
      expect(repo.myProfilePhoto, isNull);
      expect(repo.myChatPhoto, isNull);
    });
  });
}
