import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/config/dependencies.dart';
import 'package:music_player/data/repositories/in_memory_session_repository.dart';
import 'package:music_player/data/repositories/in_memory_sync_repository.dart';
import 'package:music_player/domain/models/auth_failure.dart';
import 'package:music_player/domain/models/session.dart';
import 'package:music_player/domain/models/sync_state.dart';

import '../../helpers/pump_app.dart';

/// Accounts where one thing at a time can go wrong.
class _PickySession extends InMemorySessionRepository {
  _PickySession([
    super.initial = const Session(displayName: 'You', hasSharing: false),
  ]);

  AuthProblem? problem;
  Completer<void>? wait;
  final calls = <String>[];

  Future<void> _call(String name) async {
    calls.add(name);
    await wait?.future;
    if (problem case final problem?) throw AuthFailure(problem);
  }

  @override
  Future<void> createAccount(String email, String password) async {
    await _call('create $email $password');
    await super.signIn(email, password);
  }

  @override
  Future<void> signIn(String email, String password) async {
    await _call('signIn $email $password');
    await super.signIn(email, password);
  }

  @override
  Future<void> sendPasswordReset(String email) => _call('reset $email');

  @override
  Future<void> deleteAccount(String password) async {
    await _call('delete $password');
    await signOut();
  }
}

const _signedIn = Session(
  displayName: 'You',
  email: 'me@x.test',
  signedIn: true,
  hasSharing: false,
);

final _email = find.widgetWithText(TextField, 'you@example.com');
final _password = find.byWidgetPredicate(
  (w) => w is TextField && w.obscureText,
);

void main() {
  late _PickySession session;

  setUp(() => session = _PickySession());

  Future<Dependencies> open(
    WidgetTester tester, {
    SyncState sync = const SyncState(SyncStatus.upToDate),
    Size size = designSize,
    double textScale = 1,
  }) async {
    final app = await pumpApp(
      tester,
      session: session,
      sync: InMemorySyncRepository(sync),
      size: size,
      textScale: textScale,
    );
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    return app;
  }

  /// Fills in the sheet and presses its large button, called [button].
  Future<void> submit(WidgetTester tester, String button) async {
    await tester.enterText(_email, 'me@x.test');
    await tester.enterText(_password, 'secret1');
    await tester.tap(find.widgetWithText(FilledButton, button).last);
    await tester.pumpAndSettle();
  }

  Future<void> openSignIn(WidgetTester tester) async {
    await open(tester);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
  }

  testWidgets('signs in, and shows whose account it is', (tester) async {
    await openSignIn(tester);
    await submit(tester, 'Sign in');

    expect(session.calls, ['signIn me@x.test secret1']);
    expect(_password, findsNothing);
    expect(find.text('me@x.test'), findsOneWidget);
    expect(find.textContaining('up to date'), findsOneWidget);
  });

  testWidgets('says what is wrong, and lets you try again', (tester) async {
    await openSignIn(tester);
    for (final (problem, text) in [
      (AuthProblem.wrongCredentials, "That email and password don't match."),
      (AuthProblem.invalidEmail, "That doesn't look like an email address."),
      (AuthProblem.noConnection, "Can't connect. Check your internet."),
      (
        AuthProblem.tooManyAttempts,
        'Too many tries. Wait a few minutes, then try again.',
      ),
    ]) {
      session.problem = problem;
      await submit(tester, 'Sign in');
      expect(find.text(text), findsOneWidget, reason: problem.name);
    }

    session.problem = null;
    await submit(tester, 'Sign in');
    expect(session.current.signedIn, isTrue);
  });

  testWidgets('asks for what is missing before asking Firebase', (
    tester,
  ) async {
    await openSignIn(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in').last);
    await tester.pumpAndSettle();

    expect(find.text('Enter your email and password.'), findsOneWidget);
    expect(session.calls, isEmpty);
  });

  testWidgets('one press signs in once', (tester) async {
    await openSignIn(tester);
    session.wait = Completer();
    await submit(tester, 'Sign in');
    expect(find.text('One moment…'), findsOneWidget);
    await tester.tap(find.text('One moment…'));
    await tester.pumpAndSettle();
    expect(session.calls, hasLength(1));

    session.wait!.complete();
    await tester.pumpAndSettle();
    expect(session.current.signedIn, isTrue);
  });

  testWidgets('closing the sheet while it signs in is no crash', (
    tester,
  ) async {
    await openSignIn(tester);
    session.wait = Completer();
    await submit(tester, 'Sign in');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    session.wait!.complete();
    await tester.pumpAndSettle();

    expect(find.text('Offline mode'), findsOneWidget);
  });

  testWidgets('creates an account', (tester) async {
    await openSignIn(tester);
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    session.problem = AuthProblem.emailTaken;
    await submit(tester, 'Create account');
    expect(
      find.text('There is an account with that email already.'),
      findsOneWidget,
    );

    session.problem = AuthProblem.weakPassword;
    await submit(tester, 'Create account');
    expect(
      find.text('That password is too easy to guess. Try a longer one.'),
      findsOneWidget,
    );

    session.problem = null;
    await submit(tester, 'Create account');
    expect(session.calls.last, 'create me@x.test secret1');
    expect(session.current.signedIn, isTrue);
  });

  testWidgets('a forgotten password can be reset', (tester) async {
    await openSignIn(tester);
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your email first.'), findsOneWidget);

    await tester.enterText(_email, 'me@x.test');
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(session.calls, ['reset me@x.test']);
    expect(
      find.text(
        'If me@x.test has an account, an email is on its way with a link to '
        'choose a new password.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('signs out', (tester) async {
    session = _PickySession(_signedIn);
    await open(tester);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(session.current.signedIn, isFalse);
    expect(find.text("You're using a guest profile"), findsOneWidget);
  });

  testWidgets('says how syncing is going', (tester) async {
    for (final (state, text) in [
      (const SyncState(SyncStatus.syncing), 'Syncing…'),
      (const SyncState(SyncStatus.upToDate), 'Your playlists are up to date.'),
      (const SyncState(SyncStatus.waiting), "Syncs once you're back online."),
      (
        const SyncState(SyncStatus.failed),
        "Couldn't sync. Rejoy will try again.",
      ),
      (
        const SyncState(SyncStatus.upToDate, tooLong: ['Endless']),
        'Endless is too long to sync, so it stays on this phone.',
      ),
      (
        const SyncState(SyncStatus.upToDate, tooLong: ['A', 'B']),
        'A and B are too long to sync, so they stay on this phone.',
      ),
    ]) {
      session = _PickySession(_signedIn);
      await open(tester, sync: state);
      expect(find.text(text), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('an ended session asks for the password again', (tester) async {
    session = _PickySession(
      const Session(displayName: 'You', email: 'me@x.test', hasSharing: false),
    );
    await open(tester);
    expect(
      find.text('Sign in again to keep syncing your playlists.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.enterText(_password, 'secret1');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in').last);
    await tester.pumpAndSettle();
    expect(session.calls, ['signIn me@x.test secret1']);
  });

  group('Deleting the account', () {
    Future<void> openDeleting(WidgetTester tester) async {
      session = _PickySession(_signedIn);
      await open(tester);
      await tester.tap(find.text('Delete account'));
      await tester.pumpAndSettle();
    }

    testWidgets('takes the password', (tester) async {
      await openDeleting(tester);
      expect(
        find.textContaining('Playlists on this phone stay.'),
        findsOneWidget,
      );
      session.problem = AuthProblem.wrongCredentials;
      await tester.enterText(_password, 'wrong');
      await tester.tap(find.widgetWithText(FilledButton, 'Delete account'));
      await tester.pumpAndSettle();
      expect(find.text("That password isn't right."), findsOneWidget);
      expect(session.current.signedIn, isTrue);

      session.problem = null;
      await tester.enterText(_password, 'secret1');
      await tester.tap(find.widgetWithText(FilledButton, 'Delete account'));
      await tester.pumpAndSettle();
      expect(session.calls.last, 'delete secret1');
      expect(find.text("You're using a guest profile"), findsOneWidget);
    });

    testWidgets('can be called off', (tester) async {
      await openDeleting(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(session.calls, isEmpty);
      expect(session.current.signedIn, isTrue);
    });
  });

  testWidgets('sharing stays hidden where it does not exist yet', (
    tester,
  ) async {
    session = _PickySession(_signedIn);
    await pumpApp(
      tester,
      session: session,
      location: '/library/playlist/late-drive',
    );
    expect(find.text('Share'), findsNothing);
  });

  testWidgets('fits a small phone with text at 200%', (tester) async {
    await open(tester, size: smallPhone, textScale: 2);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.showKeyboard(_password);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(_password).dy, lessThan(360));
  });

  testWidgets('a signed-in card fits a small phone at 200%', (tester) async {
    session = _PickySession(
      const Session(
        displayName: 'You',
        email: 'a.very.long.address.indeed@some-long-domain.example',
        signedIn: true,
        hasSharing: false,
      ),
    );
    await open(tester, size: smallPhone, textScale: 2);
    expect(tester.takeException(), isNull);
  });
}
