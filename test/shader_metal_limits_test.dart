import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Impeller on Metal gives every non-sampler uniform its own buffer slot, and
/// Metal only has slots 0-30. A shader with more fails to build at runtime on
/// iPhone (it is retried every frame), while host tests still pass, so the
/// count is checked here from the source.
void main() {
  final uniform = RegExp(r'^\s*uniform\s+(\w+)\s+\w+\s*;', multiLine: true);

  for (final file in Directory('lib/shaders')
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.frag'))) {
    test('${file.uri.pathSegments.last} fits in Metal buffer slots', () {
      final buffers = uniform
          .allMatches(file.readAsStringSync())
          .where((m) => m.group(1) != 'sampler2D')
          .length;
      expect(buffers, lessThanOrEqualTo(31));
    });
  }
}
