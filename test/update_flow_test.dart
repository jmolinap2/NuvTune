import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvtune/core/update/app_updater.dart';
import 'package:nuvtune/features/update/update_controller.dart';
import 'package:nuvtune/features/update/update_flow.dart';

class _FakeUpdater extends AppUpdater {
  late UpdateCheck next;

  @override
  Future<UpdateCheck> check() async => next;
}

final _info = UpdateInfo(
  build: 200,
  name: '9.9.9',
  message: 'cambio de prueba',
  apkUrl: Uri.parse('https://example.invalid/NuvTune.apk'),
  bytes: 1,
);

void main() {
  testWidgets('tras "Más tarde" la actualización sigue pendiente', (
    tester,
  ) async {
    final updater = _FakeUpdater()..next = UpdateAvailable(_info);
    late WidgetRef widgetRef;
    late BuildContext context;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appUpdaterProvider.overrideWithValue(updater)],
        child: MaterialApp(
          home: Consumer(
            builder: (buildContext, ref, _) {
              context = buildContext;
              widgetRef = ref;
              return const Scaffold();
            },
          ),
        ),
      ),
    );

    checkForUpdates(context, widgetRef, manual: false);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Más tarde'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(widgetRef.read(pendingUpdateProvider), _info);

    showUpdateDialog(context, widgetRef.read(pendingUpdateProvider)!);
    await tester.pumpAndSettle();
    expect(find.text('Actualizar'), findsOneWidget);
  });

  test(
    'un fallo de red no borra la pendiente; estar al día sí',
    () async {
      final updater = _FakeUpdater()..next = UpdateAvailable(_info);
      final container = ProviderContainer(
        overrides: [appUpdaterProvider.overrideWithValue(updater)],
      );
      addTearDown(container.dispose);
      final controller = container.read(pendingUpdateProvider.notifier);

      await controller.check();
      updater.next = const CheckFailed('sin conexión');
      await controller.check();
      expect(container.read(pendingUpdateProvider), _info);

      updater.next = const UpToDate();
      await controller.check();
      expect(container.read(pendingUpdateProvider), isNull);
    },
  );
}
