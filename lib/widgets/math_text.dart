import 'package:flutter/material.dart';

import '../mathfmt.dart';

/// يعرض نصاً فيه كسور وجذور وأسس كما ستظهر في الورقة.
class MathText extends StatelessWidget {
  const MathText(this.text, {super.key, this.size = 18});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) =>
      _line(parseMath(text), size, Theme.of(context).colorScheme.onSurface);

  static Widget _line(List<MNode> nodes, double fs, Color color) {
    final kids = <Widget>[];
    for (final n in nodes) {
      switch (n) {
        case MText(:final text):
          for (final w in text.split(' ')) {
            if (w.isEmpty) continue;
            kids.add(Text(w, style: TextStyle(fontSize: fs, color: color)));
          }
        case MFrac(:final top, :final bottom):
          kids.add(Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: IntrinsicWidth(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Center(child: _line(top, fs * 0.9, color)),
                Container(height: 1.3, color: color),
                Center(child: _line(bottom, fs * 0.9, color)),
              ]),
            ),
          ));
        case MRoot(:final index, :final body):
          kids.add(Row(mainAxisSize: MainAxisSize.min, children: [
            if (index == 3)
              Text('³', style: TextStyle(fontSize: fs * 0.7, color: color)),
            Text('√', style: TextStyle(fontSize: fs * 1.15, color: color)),
            Container(
              padding: const EdgeInsets.only(top: 1),
              decoration:
                  BoxDecoration(border: Border(top: BorderSide(color: color))),
              child: _line(body, fs, color),
            ),
          ]));
        case MSup(:final body):
          kids.add(Transform.translate(
              offset: Offset(0, -fs * 0.35),
              child: _line(body, fs * 0.65, color)));
        case MSub(:final body):
          kids.add(Transform.translate(
              offset: Offset(0, fs * 0.25),
              child: _line(body, fs * 0.65, color)));
      }
    }
    return Wrap(
      spacing: 3,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: kids,
    );
  }
}
