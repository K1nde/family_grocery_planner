import 'package:flutter_test/flutter_test.dart';

void expectSameMoment(DateTime actual, DateTime expected) {
  expect(
    actual.millisecondsSinceEpoch,
    expected.millisecondsSinceEpoch,
    reason: 'Expected $actual to be the same moment as $expected',
  );
}