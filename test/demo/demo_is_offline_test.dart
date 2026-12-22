import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Test ledger · wave 01 Core runtime · unit "Demo build is offline".
///
/// The demo build exists so an admin can approve the XD design. It must show
/// the panels and nothing else: no account, no tokens, no requests. That is
/// promised by construction, not by a flag — `lib/main_demo.dart` is its own
/// entry point and never calls `configureDependencies()`, so there is no
/// `Dio`, no bloc and no stored token in the process at all.
///
/// A promise like that decays the first time someone reaches for a bloc to
/// fill a screen quickly. This is the test that stops them: it reads the demo
/// sources and fails on the imports that would open a door to the network.
///
/// It also protects the other half of the deal. The demo screens compose the
/// **same** `*_v2` design widgets the real app uses, so the design is written
/// once and wiring a page later is a container, not a rewrite. A demo screen
/// that grew its own copy of a row would quietly break that.
void main() {
  final Directory demoDir = Directory('lib/demo');
  final File demoEntry = File('lib/main_demo.dart');

  /// Every dart file of the demo, entry point included.
  List<File> demoSources() => <File>[
    demoEntry,
    ...demoDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((File f) => f.path.endsWith('.dart')),
  ];

  test('the demo has an entry point of its own', () {
    expect(
      demoEntry.existsSync(),
      isTrue,
      reason: 'lib/main_demo.dart is how the demo stays offline',
    );
    expect(demoDir.existsSync(), isTrue);
  });

  test('nothing in the demo can reach the network or the container', () {
    // Each of these is a door to a request. `configureDependencies` builds the
    // container; `GetIt` reaches into it; `Dio` is the client itself; the
    // repositories and use cases are what call it.
    const List<String> forbidden = <String>[
      'configureDependencies',
      'GetIt',
      'package:dio/',
      'Dio(',
      'PrefsRepository',
      'UseCase',
      'firebase_messaging',
      'firebase_database',
      'http',
    ];

    final List<String> offences = <String>[];
    for (final File file in demoSources()) {
      final String text = file.readAsStringSync();
      for (final String needle in forbidden) {
        // Only real code: a mention inside a doc comment explains the rule.
        final bool inCode = text
            .split('\n')
            .where((String line) => !line.trimLeft().startsWith('//'))
            .any((String line) => line.contains(needle));
        if (inCode) offences.add('${file.path} → $needle');
      }
    }

    expect(
      offences,
      isEmpty,
      reason:
          'the demo must stay offline by construction.\n'
          'Feed the design widget a constant instead:\n'
          '${offences.join('\n')}',
    );
  });

  test('the demo entry never pulls in the real one', () {
    // Importing `main.dart` would drag the whole init chain — hydrated
    // storage, dotenv, the container — into the demo binary. Only the import
    // lines are read: the file's own documentation names `main.dart` to
    // explain why it must not import it.
    final List<String> imports = demoEntry
        .readAsLinesSync()
        .where((String line) => line.trimLeft().startsWith('import '))
        .toList();

    expect(
      imports.where((String line) => line.contains('main.dart')),
      isEmpty,
      reason: 'the demo entry must start the app on its own',
    );
  });

  test('the demo reuses the design widgets instead of copying them', () {
    // The point of the demo is that the screen it shows is the screen that
    // ships. A demo screen is a container over `*_v2` widgets; one that drew
    // its own row would make the admin approve something the app does not
    // have.
    final List<File> screens = demoDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((File f) => f.path.contains('demo_screens'))
        .toList();

    expect(screens, isNotEmpty, reason: 'no demo screen found');

    for (final File screen in screens) {
      expect(
        screen.readAsStringSync(),
        contains('_v2'),
        reason: '${screen.path} draws nothing the real app shares',
      );
    }
  });
}
