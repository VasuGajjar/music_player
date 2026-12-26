import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/services/sample_catalog.dart';
import 'package:music_player/domain/models/library.dart';
import 'package:music_player/domain/models/playlist.dart';

import '../../helpers/pump_app.dart';

const _join = '/join/late-drive';

Library _lateDrive({bool friendsCanAdd = true, bool requiresSignIn = false}) =>
    Library(
      own: [
        SampleCatalog.library.own.first.copyWith(
          friendsCanAdd: friendsCanAdd,
          requiresSignIn: requiresSignIn,
        ),
      ],
    );

void main() {
  testWidgets('invites you by the owner and playlist name', (tester) async {
    await pumpApp(tester, location: _join);

    expect(find.text('Vasu wants you on'), findsOneWidget);
    expect(find.text('Late drive'), findsOneWidget);
    expect(
      find.text(
        "Listen along and add your own songs. You don't need an account.",
      ),
      findsOneWidget,
    );
  });

  testWidgets('says so when friends can only listen, signed in', (
    tester,
  ) async {
    await pumpApp(
      tester,
      location: _join,
      library: _lateDrive(friendsCanAdd: false, requiresSignIn: true),
    );

    expect(find.text('Listen along. Sign in to join.'), findsOneWidget);
  });

  testWidgets('joining with a name opens the playlist', (tester) async {
    final app = await pumpApp(tester, location: _join);
    await tester.enterText(find.byType(TextField), ' Asha ');
    await tester.tap(find.text('Join as guest'));
    await tester.pumpAndSettle();

    expect(find.text('Asha joined Late drive'), findsOneWidget);
    expect(find.text('5 songs, with Riya, Dev and Asha'), findsOneWidget);
    expect(
      app.library.current.own.first.members.last,
      const Member(name: 'Asha', kind: MemberKind.guest),
    );
    await dismissToast(tester);
  });

  testWidgets('a blank name joins as Guest', (tester) async {
    await pumpApp(tester, location: _join);
    await tester.tap(find.text('Join as guest'));
    await tester.pumpAndSettle();

    expect(find.text('Guest joined Late drive'), findsOneWidget);
    await dismissToast(tester);
  });

  testWidgets('guests are turned away when sign-in is required', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      location: _join,
      library: _lateDrive(requiresSignIn: true),
    );
    await tester.tap(find.text('Join as guest'));
    await tester.pumpAndSettle();

    expect(find.text('The owner asks friends to sign in.'), findsOneWidget);
    expect(find.text('Join as guest'), findsOneWidget);
    expect(app.library.current.own.first.members, hasLength(2));
    await dismissToast(tester);
  });

  testWidgets('signing in instead joins as a signed-in friend', (tester) async {
    final app = await pumpApp(
      tester,
      location: _join,
      library: _lateDrive(requiresSignIn: true),
    );
    await tester.tap(find.text('Sign in instead'));
    await tester.pumpAndSettle();

    expect(
      app.library.current.own.first.members.last,
      const Member(name: 'Friend', kind: MemberKind.signedIn),
    );
    await dismissToast(tester);
  });

  testWidgets('the form can be reached above the keyboard', (tester) async {
    await pumpApp(tester, location: _join, size: smallPhone);
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Join as guest'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(tester.getBottomLeft(find.text('Join as guest')).dy, lessThan(360));
  });
}
