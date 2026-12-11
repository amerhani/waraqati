import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'util.dart';

/// حالة التطبيق: الأوراق المحفوظة والإعدادات. كل شيء يُحفظ على الجهاز.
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

  List<ExamDraft> papers = [];
  int paperScale = 1;
  int appScale = 0;

  String teacher = '';
  String principal = '';
  String ministry = 'وزارة التربية';
  String directorate = 'المديرية العامة لتربية البصرة';
  String school = '';
  String subject = 'الرياضيات';
  String grade = 'الثالث متوسط';

  /// الشعار الذي رفعه المدرس (صورة بصيغة base64)، يُستعمل في كل الأوراق.
  String? logoB64;

  /// آخر خيارات ترويسة استعملها المدرس، لتبدأ بها الورقة التالية.
  Map<String, dynamic>? headerDefaults;

  double get appTextFactor => appFactors[appScale];
  double get paperFontPt => paperPt[paperScale];

  void _load() {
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
    // بنك الأسئلة حُذف من التطبيق، فننظّف ما بقي منه.
    if (_p.containsKey('bank')) _p.remove('bank');
    paperScale = (_p.getInt('paperScale') ?? 1).clamp(0, 3).toInt();
    appScale = (_p.getInt('appScale') ?? 0).clamp(0, 2).toInt();
    teacher = _p.getString('teacher') ?? '';
    principal = _p.getString('principal') ?? '';
    ministry = _p.getString('ministry') ?? ministry;
    directorate = _p.getString('directorate') ?? directorate;
    if (directorate == 'مديرية تربية البصرة') {
      directorate = 'المديرية العامة لتربية البصرة';
    }
    school = _p.getString('school') ?? '';
    subject = _p.getString('subject') ?? subject;
    grade = _p.getString('grade') ?? grade;
    logoB64 = _p.getString('logo');
    try {
      final h = _p.getString('headerDefaults');
      if (h != null) {
        headerDefaults = Map<String, dynamic>.from(jsonDecode(h) as Map);
      }
    } catch (_) {
      headerDefaults = null;
    }
  }

  Future<void> _savePapers() => _p.setString(
      'papers', jsonEncode(papers.map((d) => d.toJson()).toList()));

  /// ورقة جديدة مملوءة ببيانات آخر ورقة وخيارات ترويستها.
  ExamDraft newDraft() => ExamDraft(
        id: newId(),
        ministry: ministry,
        directorate: directorate,
        school: school,
        subject: subject,
        grade: grade,
        teacherName: teacher,
        principalName: principal,
        header: headerDefaults == null
            ? null
            : HeaderOptions.fromJson(headerDefaults!),
      );

  // ---- الأوراق المحفوظة ----

  Future<void> savePaper(ExamDraft d) async {
    ministry = d.ministry;
    directorate = d.directorate;
    school = d.school;
    if (!d.isEn) subject = d.subject;
    if (!d.isEn) grade = d.grade;
    if (d.teacherName.trim().isNotEmpty) teacher = d.teacherName.trim();
    principal = d.principalName.trim();
    await _p.setString('teacher', teacher);
    await _p.setString('principal', principal);
    headerDefaults = d.header.toJson();
    await _p.setString('ministry', ministry);
    await _p.setString('directorate', directorate);
    await _p.setString('school', school);
    await _p.setString('subject', subject);
    await _p.setString('grade', grade);
    await _p.setString('headerDefaults', jsonEncode(headerDefaults));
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

  // ---- الشعار ----

  Future<void> setLogo(String? b64) async {
    logoB64 = b64;
    notifyListeners();
    if (b64 == null) {
      await _p.remove('logo');
    } else {
      await _p.setString('logo', b64);
    }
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
