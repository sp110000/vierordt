// lib/widgets/simple_markdown.dart
import 'package:flutter/material.dart';
import '../app_colors.dart';

class SimpleMarkdown extends StatelessWidget {
  final String text;
  final bool isUser;
  const SimpleMarkdown({super.key, required this.text, required this.isUser});

  @override
  Widget build(BuildContext context) {
    final spans = _parseText(text);
    return RichText(
      text: TextSpan(
        style: TextStyle(
          color: isUser ? Colors.white : AppColors.text,
          fontSize: 14,
          height: 1.5,
        ),
        children: spans,
      ),
    );
  }

  List<InlineSpan> _parseText(String text) {
    final spans = <InlineSpan>[];
    final lines = text.split('\n');

    for (int li = 0; li < lines.length; li++) {
      final line = lines[li];
      if (li > 0) spans.add(const TextSpan(text: '\n'));

      if (line.startsWith('**') && line.endsWith('**') && line.length > 4) {
        spans.add(TextSpan(
          text: line.substring(2, line.length - 2),
          style: const TextStyle(
              fontWeight: FontWeight.w700, color: AppColors.teal),
        ));
      } else if (line.startsWith('- ') || line.startsWith('• ')) {
        spans.add(const TextSpan(text: '  • '));
        spans.addAll(_parseLine(line.substring(2)));
      } else if (line.startsWith('# ')) {
        spans.add(TextSpan(
          text: line.substring(2),
          style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: AppColors.teal),
        ));
      } else {
        spans.addAll(_parseLine(line));
      }
    }
    return spans;
  }

  List<InlineSpan> _parseLine(String line) {
    final spans = <InlineSpan>[];
    final regex = RegExp(r'\*\*(.*?)\*\*');
    int last = 0;
    for (final match in regex.allMatches(line)) {
      if (match.start > last) {
        spans.add(TextSpan(text: line.substring(last, match.start)));
      }
      spans.add(TextSpan(
        text: match.group(1),
        style: const TextStyle(fontWeight: FontWeight.w700),
      ));
      last = match.end;
    }
    if (last < line.length) {
      spans.add(TextSpan(text: line.substring(last)));
    }
    return spans;
  }
}
