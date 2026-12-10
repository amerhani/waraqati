import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'util.dart';

/// حالة التطبيق: بنك الأسئلة، الأوراق المحفوظة، الإعدادات. كل شيء يُحفظ على الجهاز.
class AppState extends ChangeNotifier {
  AppState._(this._p);

  static Future<AppState> create() async {
    final p = await SharedPreferences.getInstance();
    final s = AppState._(p);
    s._load();
    return s;
  }

  final SharedPreferences _p;

  /// أحجام خط الورقة (نقطة) في ملف PDF.
  static const paperPt = [11.0, 12.5, 14.5, 16.5];
  static const paperLabels = ['صغير', 'متوسط', 'كبير', 'كبير جداً'];

  /// أحجام خط التطبيق.
  static const appFactors = [1.0, 1.15, 1.3];
  static const appLabels = ['عادي', 'كبير', 'كبير جداً'];

  List<Question> bank = [];
  List<ExamDraft> papers = [];
  int paperScale = 1;
  int appScale = 0;

  String teacher = '';
  String ministry = 'وزارة التربية';
  String directorate = '';
  String school = '';
  String subject = 'الرياضيات';
  String grade = 'الثالث متوسط';

  double get appTextFactor => appFactors[appScale];
  double get paperFontPt => paperPt[paperScale];

  void _load() {
    try {
      final b = _p.getString('bank');
      if (b != null) {
        bank = (jsonDecode(b) as List)
            .map((e) => Question.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {
      bank = [];
    }
    // حذف الأسئلة الجاهزة التي كانت تُضاف في الإصدار الأول.
    final before = bank.length;
    bank.removeWhere((q) => q.id.startsWith('seed-'));
    if (bank.length != before) _saveBank();
    try {
      final raw = _p.getString('papers');
      if (raw != null) {
        papers = (jsonDecode(raw) as List)
            .map((e) => ExamDraft.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {
      papers = [];
    }
    paperScale = (_p.getInt('paperScale') ?? 1).clamp(0, 3).toInt();
    appScale = (_p.getInt('appScale') ?? 0).clamp(0, 2).toInt();
    teacher = _p.getString('teacher') ?? '';
    ministry = _p.getString('ministry') ?? ministry;
    directorate = _p.getString('directorate') ?? '';
    school = _p.getString('school') ?? '';
    subject = _p.getString('subject') ?? subject;
    grade = _p.getString('grade') ?? grade;
  }

  Future<void> _saveBank() => _p.setString(
      'bank', jsonEncode(bank.map((q) => q.toJson()).toList()));

  Future<void> _savePapers() => _p.setString(
      'papers', jsonEncode(papers.map((d) => d.toJson()).toList()));

  /// ورقة جديدة مملوءة ببيانات آخر ورقة (المدرسة، المادة، الصف).
  ExamDraft newDraft() => ExamDraft(
        id: newId(),
        ministry: ministry,
        directorate: directorate,
        school: school,
        subject: subject,
        grade: grade,
      );

  // ---- بنك الأسئلة ----

  Future<void> addQuestion(Question q) async {
    bank.insert(0, q);
    notifyListeners();
    await _saveBank();
  }

  Future<void> updateQuestion(Question q) async {
    final i = bank.indexWhere((e) => e.id == q.id);
    if (i >= 0) bank[i] = q;
    notifyListeners();
    await _saveBank();
  }

  Future<void> deleteQuestion(String id) async {
    bank.removeWhere((e) => e.id == id);
    notifyListeners();
    await _saveBank();
  }

  // ---- الأوراق المحفوظة ----

  Future<void> savePaper(ExamDraft d) async {
    ministry = d.ministry;
    directorate = d.directorate;
    school = d.school;
    subject = d.subject;
    grade = d.grade;
    await _p.setString('ministry', ministry);
    await _p.setString('directorate', directorate);
    await _p.setString('school', school);
    await _p.setString('subject', subject);
    await _p.setString('grade', grade);
    papers.removeWhere((e) => e.id == d.id);
    papers.insert(0, d);
    if (papers.length > 100) papers = papers.sublist(0, 100);
    notifyListeners();
    await _savePapers();
  }

  Future<void> updatePaper(ExamDraft d) async {
    final i = papers.indexWhere((e) => e.id == d.id);
    if (i >= 0) papers[i] = d;
    notifyListeners();
    await _savePapers();
  }

  Future<void> deletePaper(String id) async {
    papers.removeWhere((e) => e.id == id);
    notifyListeners();
    await _savePapers();
  }

  // ---- الإعدادات ----

  Future<void> setPaperScale(int i) async {
    paperScale = i.clamp(0, 3).toInt();
    notifyListeners();
    await _p.setInt('paperScale', paperScale);
  }

  Future<void> setAppScale(int i) async {
    appScale = i.clamp(0, 2).toInt();
    notifyListeners();
    await _p.setInt('appScale', appScale);
  }

  Future<void> setTeacher(String v) async {
    teacher = v.trim();
    notifyListeners();
    await _p.setString('teacher', teacher);
  }
}
