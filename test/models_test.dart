import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:waraqati/models.dart';

Question sample(String id, QType type) => Question(
      id: id,
      text: 'سؤال $id',
      type: type,
      subject: 'الرياضيات',
      options: type == QType.mcq ? const ['1', '2', '3', '4'] : const [],
      correct: type == QType.mcq ? 1 : 0,
      answer: type == QType.mcq ? '' : 'جواب',
    );

void main() {
  group('distributeMarks', () {
    test('يقسم الدرجة بالتساوي', () {
      expect(distributeMarks(50, 5), [10, 10, 10, 10, 10]);
    });

    test('الباقي يذهب للأوائل والمجموع ثابت', () {
      final m = distributeMarks(50, 4);
      expect(m, [13, 13, 12, 12]);
      expect(m.reduce((a, b) => a + b), 50);
    });

    test('عدد صفر', () {
      expect(distributeMarks(50, 0), isEmpty);
    });
  });

  group('ExamDraft', () {
    test('الافتراضي خمسة أسئلة بفرع واحد وعشر درجات لكل سؤال', () {
      final d = ExamDraft(id: 'a');
      expect(d.count, 5);
      expect(d.questions.every((q) => q.branches.length == 1), isTrue);
      expect(d.questions.map((q) => q.marks).toList(), [10, 10, 10, 10, 10]);
      expect(d.steps.length, 5);
    });

    test('تغيير عدد الأسئلة يحافظ على المجموع', () {
      final d = ExamDraft(id: 'a');
      d.setCount(8);
      expect(d.count, 8);
      expect(d.questions.fold<int>(0, (a, q) => a + q.marks), 50);
      d.setCount(2);
      expect(d.questions.map((q) => q.marks).toList(), [25, 25]);
    });

    test('إضافة فروع تقسّم درجة السؤال عليها', () {
      final d = ExamDraft(id: 'a');
      d.setBranchCount(0, 3);
      final q = d.questions[0];
      expect(q.branches.length, 3);
      expect(q.hasBranches, isTrue);
      expect(q.branches.map((b) => b.marks).toList(), [4, 3, 3]);
      expect(q.marks, 10);
      expect(d.steps.length, 7);
      expect(d.stepLabel(d.steps[1]), 'السؤال 1 (الفرع ب)');
      expect(d.stepLabel(d.steps[3]), 'السؤال 2');
    });

    test('حذف فرع وإرجاع السؤال لفرع واحد', () {
      final d = ExamDraft(id: 'a');
      d.setBranchCount(0, 2);
      d.removeBranch(0, 1);
      expect(d.questions[0].branches.length, 1);
      expect(d.questions[0].marks, 10);
      d.removeBranch(0, 0); // لا يحذف الفرع الأخير
      expect(d.questions[0].branches.length, 1);
    });

    test('التوزيع اليدوي: المجموع يتبع درجات الفروع', () {
      final d = ExamDraft(id: 'a');
      d.autoMarks = false;
      d.questions[0].branches[0].marks = 20;
      d.syncTotal();
      expect(d.totalMarks, 60);
    });

    test('حذف الفروع الفارغة والأسئلة الفارغة', () {
      final d = ExamDraft(id: 'a');
      d.setBranchCount(0, 2);
      d.questions[0].branches[0].picked.add(sample('1', QType.mcq));
      d.questions[3].branches[0].picked.add(sample('2', QType.explain));
      d.removeEmptyBranches();
      expect(d.count, 2);
      expect(d.questions[0].branches.length, 1);
      expect(d.questions.map((q) => q.marks).toList(), [25, 25]);
      expect(d.totalMarks, 50);
    });

    test('الحفظ والاسترجاع JSON مع الفروع والترويسة', () {
      final d = ExamDraft(id: 'x', school: 'متوسطة النور');
      d.setBranchCount(1, 2);
      d.questions[1].branches[1].picked.add(sample('7', QType.trueFalse));
      d.header.show = false;
      d.header.scale = 2;
      d.header.studentName = false;
      d.header.directorate = false;
      final back = ExamDraft.fromJson(
          jsonDecode(jsonEncode(d.toJson())) as Map<String, dynamic>);
      expect(back.school, 'متوسطة النور');
      expect(back.count, 5);
      expect(back.questions[1].branches.length, 2);
      expect(back.questions[1].branches[1].picked.first.id, '7');
      expect(back.header.show, isFalse);
      expect(back.header.scale, 2);
      expect(back.header.studentName, isFalse);
      expect(back.header.directorate, isFalse);
      expect(back.header.section, isTrue);
      expect(back.header.title, isTrue);
    });

    test('الترويسة القديمة: سطر الطالب يتحول إلى ثلاثة خيارات', () {
      final h = HeaderOptions.fromJson({'studentLine': false});
      expect(h.studentName, isFalse);
      expect(h.section, isFalse);
      expect(h.date, isFalse);
    });

    test('لغة الورقة وأسماء التواقيع تُحفظ وتُسترجع', () {
      final d = ExamDraft(id: 'e', lang: 'en', teacherName: 'Ali', principalName: 'Omar');
      final back = ExamDraft.fromJson(
          jsonDecode(jsonEncode(d.toJson())) as Map<String, dynamic>);
      expect(back.isEn, isTrue);
      expect(back.teacherName, 'Ali');
      expect(back.principalName, 'Omar');
      expect(ExamDraft.fromJson({'id': 'o'}).isEn, isFalse);
    });

    test('قراءة ورقة بصيغة الإصدار الأول (بدون فروع)', () {
      final legacy = <String, dynamic>{
        'id': 'old',
        'totalMarks': 50,
        'types': ['mcq', 'trueFalse'],
        'marks': [20, 30],
        'picked': [
          [sample('a', QType.mcq).toJson()],
          <dynamic>[],
        ],
      };
      final d = ExamDraft.fromJson(legacy);
      expect(d.count, 2);
      expect(d.questions[0].marks, 20);
      expect(d.questions[1].marks, 30);
      expect(d.questions[0].branches.first.picked.length, 1);
      expect(d.header.show, isTrue);
    });
  });
}
