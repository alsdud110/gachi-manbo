import 'package:flutter/material.dart';

/// 한글 줄바꿈 도우미.
///
/// Flutter 는 한글을 글자 단위로 끊는 경우가 있어 "안녕하세/요" 처럼 단어 중간에서
/// 줄이 바뀐다. 기기·글꼴·글자 크기 설정마다 폭이 달라 어디서 끊길지 예측할 수 없으므로,
/// 문장은 "띄어쓰기에서만" 줄이 바뀌도록 만든다(CSS word-break: keep-all 과 같은 효과).
extension KeepAll on String {
  /// 공백이 아닌 글자 사이에 Word Joiner(U+2060)를 넣어 단어 중간 줄바꿈을 막는다.
  /// 공백은 그대로 두므로 띄어쓰기 위치에서는 자연스럽게 줄이 바뀐다.
  String get keepAll {
    if (isEmpty) return this;
    final chars = characters.toList();
    final buf = StringBuffer();
    for (var i = 0; i < chars.length; i++) {
      buf.write(chars[i]);
      final c = chars[i];
      final next = i + 1 < chars.length ? chars[i + 1] : null;
      final isSpace = c.trim().isEmpty;
      final nextIsSpace = next == null || next.trim().isEmpty;
      if (!isSpace && !nextIsSpace) buf.write('\u2060');
    }
    return buf.toString();
  }
}

/// 어디서 끊을지 직접 정하는 제목용 문구.
/// `lines` 의 각 줄은 의미 단위로 미리 나눈 것. 넓은 화면에서도 의도한 줄바꿈을 유지하고,
/// 폭이 모자라면 줄 안에서 띄어쓰기 기준으로만 다시 감싼다.
class BrokenText extends StatelessWidget {
  const BrokenText(
    this.lines, {
    super.key,
    this.style,
    this.textAlign = TextAlign.start,
    this.maxLines,
  });

  final List<String> lines;
  final TextStyle? style;
  final TextAlign textAlign;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final text = lines.map((l) => l.keepAll).join('\n');
    return Text(
      text,
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      softWrap: true,
    );
  }
}

/// 본문·설명 문구용. 자동 줄바꿈 + 단어 보호.
class FlowText extends StatelessWidget {
  const FlowText(
    this.text, {
    super.key,
    this.style,
    this.textAlign = TextAlign.start,
    this.maxLines,
  });

  final String text;
  final TextStyle? style;
  final TextAlign textAlign;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.keepAll,
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    );
  }
}

/// 한 줄에 반드시 들어가야 하는 짧은 문구(버튼, 탭 라벨, 큰 숫자).
/// 폭이 모자라면 줄바꿈 대신 글자 크기를 줄여 맞춘다.
class FitLine extends StatelessWidget {
  const FitLine(this.text, {super.key, this.style, this.alignment = Alignment.centerLeft});

  final String text;
  final TextStyle? style;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text(text, style: style, maxLines: 1, softWrap: false),
    );
  }
}
