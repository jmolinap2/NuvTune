import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvtune/core/update/app_updater.dart';

final appUpdaterProvider = Provider<AppUpdater>((ref) => AppUpdater());

/// Version nueva pendiente de instalar; `null` si no se conoce ninguna.
///
/// Sigue ahi despues de pulsar "Más tarde": de aqui salen la marca en la
/// pestaña Ajustes y la fila que permite instalarla cuando se quiera.
final pendingUpdateProvider =
    NotifierProvider<PendingUpdateController, UpdateInfo?>(
      PendingUpdateController.new,
    );

class PendingUpdateController extends Notifier<UpdateInfo?> {
  @override
  UpdateInfo? build() => null;

  Future<UpdateCheck> check() async {
    final result = await ref.read(appUpdaterProvider).check();
    switch (result) {
      case UpdateAvailable(:final info):
        state = info;
      case UpToDate():
        state = null;
      case CheckFailed():
        // Sin respuesta del servidor no se sabe nada nuevo.
        break;
    }
    return result;
  }
}
