import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvtune/core/providers.dart';

enum VisualizerRhythm {
  gentle('Suave', 0.65),
  normal('Normal', 1.0),
  fast('Rápido', 1.35),
  frantic('Frenético', 1.7);

  const VisualizerRhythm(this.label, this.scale);
  final String label;
  final double scale;

  static VisualizerRhythm fromIndex(int index) =>
      values[index.clamp(0, values.length - 1)];
}

final visualizerRhythmProvider = StreamProvider<VisualizerRhythm>(
  (ref) => ref
      .watch(settingsRepositoryProvider)
      .watchVisualizerRhythm()
      .map(VisualizerRhythm.fromIndex),
);
