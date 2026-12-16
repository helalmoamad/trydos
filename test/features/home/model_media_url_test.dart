import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trydos/features/home/data/models/get_home_boutiqes_model.dart';
import 'package:trydos/features/home/data/models/get_product_listing_without_filters_model.dart';
import 'package:trydos/features/home/data/models/main_categories_response_model.dart';

/// Test ledger · wave 01 Core runtime · unit "Model media urls".
///
/// The models turn what the server stores into a url the app can load. They
/// used to decide by host name — `contains("media_server")` — and that host is
/// retired, so the test was false for everything and the base was glued on
/// regardless. It survived only because the server happens to send a path with
/// a leading slash; every other shape came out broken, and a null threw before
/// any of it.
///
/// Putting the new host name in its place would be the same mistake with a
/// later expiry date, so the question is now about shape: a value that is
/// already a full url is left alone, and anything else is joined to the base
/// with exactly one slash.
///
/// These run the real factories over every shape the server could send.
void main() {
  const String base = 'https://media.test/image/upload';

  setUp(() {
    dotenv.testLoad(fileInput: 'Media_S3_Server=$base\n');
  });

  /// What each shape must come out as.
  final Map<String, String> expected = <String, String>{
    // a path with a leading slash — what the server sends today
    '/product/abc.jpg': '$base/product/abc.jpg',
    // the same path without it: the join must still produce one slash
    'product/abc.jpg': '$base/product/abc.jpg',
    // a bare file name, the oldest shape in the rows
    'abc.jpg': '$base/abc.jpg',
    // already a full url on the media host: nothing may be built on top
    '$base/product/abc.jpg': '$base/product/abc.jpg',
    // already a full url on another host — a retired one, or Cloudinary
    'https://res.cloudinary.com/demo/image/upload/v1/abc.jpg':
        'https://res.cloudinary.com/demo/image/upload/v1/abc.jpg',
  };

  group('a product thumbnail', () {
    test('accepts every shape the server could send', () {
      expected.forEach((String sent, String want) {
        final Thumbnail t = Thumbnail.fromJson(<String, dynamic>{
          'file_path': sent,
          'original_width': '100',
          'original_height': '100',
        });
        expect(t.filePath, want, reason: 'sent: $sent');
      });
    });

    test('a missing value does not throw', () {
      // `.contains` on a null used to bring the whole parse down, so one row
      // without an image emptied the entire listing.
      expect(
        () => Thumbnail.fromJson(<String, dynamic>{'file_path': null}),
        returnsNormally,
      );
    });
  });

  group('a category icon', () {
    test('accepts every shape the server could send', () {
      expected.forEach((String sent, String want) {
        final FlatPhotoPath f = FlatPhotoPath.fromJson(<String, dynamic>{
          'file_path': sent,
        });
        expect(f.filePath, want, reason: 'sent: $sent');
      });
    });

    test('a missing value does not throw', () {
      expect(
        () => FlatPhotoPath.fromJson(<String, dynamic>{'file_path': null}),
        returnsNormally,
      );
    });
  });

  group('a boutique banner', () {
    test('accepts every shape the server could send', () {
      expected.forEach((String sent, String want) {
        final BunnerBoutique b = BunnerBoutique.fromJson(<String, dynamic>{
          'file_path': sent,
          'original_width': '100',
          'original_height': '100',
        });
        expect(b.filePath, want, reason: 'sent: $sent');
      });
    });

    test('a missing value does not throw', () {
      expect(
        () => BunnerBoutique.fromJson(<String, dynamic>{'file_path': null}),
        returnsNormally,
      );
    });
  });

  test('the delivery folder is never written twice', () {
    // The base already ends in /image/upload. A value that carries it too must
    // not come out with it doubled — nothing loads from such a url.
    final Thumbnail t = Thumbnail.fromJson(<String, dynamic>{
      'file_path': '/image/upload/product/abc.jpg',
      'original_width': '100',
      'original_height': '100',
    });
    expect('image/upload'.allMatches(t.filePath!).length, 1);
  });
}
