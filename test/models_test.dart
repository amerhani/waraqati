import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:waraqati/models.dart';
import 'package:waraqati/seed.dart';

void main() {
  group('distributeMarks', () {
    test('يقسم الدرجة بالتساوي', () {
      expect(distributeMarks(50, 5), [10, 10, 10, 10, 10]);
    });

    test('الباقي يذهب للأسئلة الأولى والمجموع ثابت', () {
      final m = distributeMarks(50, 4);
      expect(m, [13, 13, 12, 12]);
      expect(m.reduce((a, b) => a + b), 50);
    });

    test('عدد أسئلة صفر', () {
      expect(distributeMarks(50, 0), isEmpty);
    });
  });

  group('ExamDraft', () {
    test('الإعداد الافتراضي خمسة أسئلة بعشر درجات', () {
      final d = ExamDraft(id: 'a');
      expect(d.count, 5);
      expect(d.marks, [10, 10, 10, 10, 10]);
      expect(d.picked.length, 5);
    });

    test('تغيير العدد يضيف ويحذف الأقسام ويعيد التوزيع', () {
      final d = ExamDraft(id: 'a');
      d.setCount(8);
      expect(d.count, 8);
      expect(d.picked.length, 8);
      expect(d.marks.reduce((a, b) => a + b), 50);
      d.setCount(2);
      expect(d.count, 2);
      expect(d.marks, [25, 25]);
    });

    test('حذف الأقسام الفارغة', () {
      final d = ExamDraft(id: 'a');
      d.picked[0].add(seedQuestions().first);
      d.picked[3].add(seedQuestions()[5]);
      d.removeEmptySections();
      expect(d.count, 2);
      expect(d.marks, [25, 25]);
    });

    test('الحفظ والاسترجاع JSON', () {
      final d = ExamDraft(id: 'x', school: 'متوسطة النور');
      d.picked[0].addAll(seedQuestions().take(2));
      final back = ExamDraft.fromJson(
          jsonDecode(jsonEncode(d.toJson())) as Map<String, dynamic>);
      expect(back.school, 'متوسطة النور');
      expect(back.count, 5);
      expect(back.picked[0].length, 2);
      expect(back.picked[0].first.options, d.picked[0].first.options);
    });
  });

  test('الأسئلة التجريبية سليمة', () {
    for (final q in seedQuestions()) {
      if (q.type == QType.mcq) {
        expect(q.options.length, greaterThanOrEqualTo(2), reason: q.id);
        expect(q.correct, inInclusiveRange(0, q.options.length - 1),
            reason: q.id);
      }
    }
  });
}
