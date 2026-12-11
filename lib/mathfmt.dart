/// تنسيق الرموز الرياضية المكتوبة في نص السؤال:
///   {بسط|مقام}  كسر      √{س}  جذر تربيعي      ∛{س}  جذر تكعيبي
///   ^{ن}  أس            _{ن}  دليل سفلي
/// ما عدا ذلك يبقى نصاً عادياً.
sealed class MNode {}

class MText extends MNode {
  MText(this.text);
  final String text;
}

class MFrac extends MNode {
  MFrac(this.top, this.bottom);
  final List<MNode> top;
  final List<MNode> bottom;
}

class MRoot extends MNode {
  MRoot(this.index, this.body);
  final int index;
  final List<MNode> body;
}

class MSup extends MNode {
  MSup(this.body);
  final List<MNode> body;
}

class MSub extends MNode {
  MSub(this.body);
  final List<MNode> body;
}

/// هل يحتوي النص على تنسيق يحتاج رسماً خاصاً؟
bool hasMath(String s) => s.contains('{') || s.contains('}');

List<MNode> parseMath(String s) => _Parser(s).parse();

class _Parser {
  _Parser(this.s);
  final String s;
  int i = 0;

  List<MNode> parse() => _seq(stopAtClose: false);

  /// يقرأ حتى نهاية النص أو حتى "}" المطابقة.
  List<MNode> _seq({required bool stopAtClose, String? splitOn, List<List<MNode>>? parts}) {
    final out = <MNode>[];
    final buf = StringBuffer();
    void flush() {
      if (buf.isNotEmpty) {
        out.add(MText(buf.toString()));
        buf.clear();
      }
    }

    while (i < s.length) {
      final c = s[i];
      if (stopAtClose && c == '}') {
        flush();
        return out;
      }
      if (splitOn != null && parts != null && c == splitOn) {
        flush();
        parts.add(List<MNode>.of(out));
        out.clear();
        i++;
        continue;
      }
      final next = i + 1 < s.length ? s[i + 1] : '';
      if ((c == '√' || c == '∛') && next == '{') {
        flush();
        i += 2;
        final body = _group();
        out.add(MRoot(c == '∛' ? 3 : 2, body));
        continue;
      }
      if ((c == '^' || c == '_') && next == '{') {
        flush();
        i += 2;
        final body = _group();
        out.add(c == '^' ? MSup(body) : MSub(body));
        continue;
      }
      if (c == '{') {
        // كسر إن وُجد فاصل | داخل المجموعة، وإلا مجموعة عادية.
        final save = i;
        i++;
        final parts2 = <List<MNode>>[];
        final inner =
            _seq(stopAtClose: true, splitOn: '|', parts: parts2);
        if (i < s.length && s[i] == '}') {
          i++;
          flush();
          if (parts2.length == 1) {
            out.add(MFrac(parts2.first, inner));
          } else {
            out.addAll(inner);
          }
          continue;
        }
        // لا يوجد إغلاق: نعامل "{" كحرف عادي.
        i = save + 1;
        buf.write('{');
        continue;
      }
      buf.write(c);
      i++;
    }
    flush();
    return out;
  }

  List<MNode> _group() {
    final body = _seq(stopAtClose: true);
    if (i < s.length && s[i] == '}') i++;
    return body;
  }
}
