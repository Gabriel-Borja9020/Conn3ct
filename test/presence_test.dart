import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seraph_conn3ct/core/errors/app_error.dart';
import 'package:seraph_conn3ct/core/utils/date_labels.dart';
import 'package:seraph_conn3ct/features/conversations/domain/conversation_models.dart';
import 'package:seraph_conn3ct/features/presence/domain/user_presence.dart';
import 'package:seraph_conn3ct/features/presence/presentation/connection_controller.dart';

import 'helpers/app_harness.dart';
import 'helpers/conversation_fakes.dart';
import 'helpers/presence_fakes.dart';

void main() {
  final now = DateTime(2026, 12, 21, 12);

  test('Distingue conectado, inactivo y desconectado', () {
    UserPresence seen(int seconds, [int? active]) => UserPresence(
      userId: 'u',
      lastSeenAt: now.subtract(Duration(seconds: seconds)),
      lastActiveAt: active == null
          ? null
          : now.subtract(Duration(seconds: active)),
    );
    expect(seen(10, 10).statusAt(now), PresenceStatus.connected);
    expect(seen(10, 300).statusAt(now), PresenceStatus.idle);
    expect(seen(10).statusAt(now), PresenceStatus.idle);
    expect(seen(76, 76).statusAt(now), PresenceStatus.offline);
  });

  test('Describe la última actividad', () {
    String label(Duration ago) => lastActivityLabel(now.subtract(ago), now);
    expect(label(const Duration(seconds: 5)), 'hace un momento');
    expect(label(const Duration(minutes: 5)), 'hace 5 min');
    expect(label(const Duration(hours: 3)), 'hoy a las 09:00');
    expect(label(const Duration(hours: 24)), 'ayer a las 12:00');
    expect(label(const Duration(days: 10)), '11/12/2026 a las 12:00');
  });

  testWidgets('El latido se detiene al cerrar sesión', (tester) async {
    final presence = FakePresenceRepository();
    await pumpApp(tester, auth: signedIn(), presence: presence);
    expect(presence.beats, [true]);
    await tester.pump(heartbeatInterval);
    expect(presence.beats, [true, true]);

    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    await tester.pump(heartbeatInterval * 3);
    expect(presence.beats, hasLength(2));
  });

  testWidgets('En segundo plano informa de inactividad', (tester) async {
    final presence = FakePresenceRepository();
    await pumpApp(tester, auth: signedIn(), presence: presence);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(presence.beats.last, isFalse);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(presence.beats.last, isTrue);
  });

  testWidgets('Una sesión rechazada devuelve al inicio de sesión', (
    tester,
  ) async {
    final presence = FakePresenceRepository();
    await openConversations(tester, presence: presence);
    presence.heartbeatError = const SessionExpiredError();
    await tester.pump(heartbeatInterval);
    await tester.pumpAndSettle();
    expect(find.text('Accede a tu cuenta'), findsOneWidget);
    expect(find.text(const SessionExpiredError().userMessage), findsOneWidget);
  });

  testWidgets('Conversaciones exige iniciar sesión', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Abrir conversaciones'));
    await tester.pumpAndSettle();
    expect(find.text('Accede a tu cuenta'), findsOneWidget);
  });

  testWidgets('La presencia del contacto cambia con los eventos', (
    tester,
  ) async {
    final presence = FakePresenceRepository();
    await openConversations(
      tester,
      presence: presence,
      conversations: FakeConversationRepository(
        conversations: const [
          ConversationRecord('c1', null, peerId: 'user_b', peerName: 'Ana'),
        ],
      ),
    );
    await tester.tap(find.text('Ana'));
    await tester.pumpAndSettle();
    expect(find.text('Sin actividad registrada'), findsOneWidget);

    final seen = DateTime.now();
    presence.onPresence!(
      UserPresence(userId: 'user_b', lastSeenAt: seen, lastActiveAt: seen),
    );
    await tester.pumpAndSettle();
    expect(find.text('Conectado'), findsOneWidget);

    presence.onPresence!(
      UserPresence(
        userId: 'user_b',
        lastSeenAt: seen.add(const Duration(seconds: 1)),
        lastActiveAt: seen.subtract(const Duration(minutes: 10)),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Inactivo · activo por última vez hace 10 min'),
      findsOneWidget,
    );
  });
}
