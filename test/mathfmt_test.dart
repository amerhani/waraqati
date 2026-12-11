import 'package:flutter_test/flutter_test.dart';
import 'package:waraqati/mathfmt.dart';

void main() {
  test('كسر وجذر وأس', () {
    final n = parseMath('احسب {1|2} + √{9} + ∛{8} + س^{2}');
    expect(n.whereType<MFrac>().length, 1);
    expect(n.whereType<MRoot>().map((r) => r.index).toList(), [2, 3]);
    expect(n.whereType<MSup>().length, 1);
  });

  test('نص عادي وأقواس غير مغلقة تبقى كما هي', () {
    expect(hasMath('بدون رموز'), isFalse);
    final n = parseMath('{ناقص');
    expect(n.length, 1);
    expect((n.first as MText).text, '{ناقص');
  });
}
