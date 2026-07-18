import 'package:flutter/material.dart';
import 'package:readmore/readmore.dart';

/// Returns true when [text] starts with an Arabic character.
bool isArabic(String text) {
  if (text.isEmpty) return false;
  return RegExp(r'^[\u0600-\u06FF]').hasMatch(text.trim());
}

/// Resolves text direction from the language of the first strong character.
TextDirection textDirectionFor(String text) {
  return isArabic(text) ? TextDirection.rtl : TextDirection.ltr;
}

/// Default alignment for Arabic (right) vs LTR (left).
TextAlign textAlignFor(String text, {TextAlign? override}) {
  if (override != null) return override;
  return isArabic(text) ? TextAlign.right : TextAlign.left;
}

/// Plain text with automatic RTL/LTR direction based on content.
class AutoDirectionText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  const AutoDirectionText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  @override
  Widget build(BuildContext context) {
    final direction = textDirectionFor(text);
    final align = textAlignFor(text, override: textAlign);

    return Directionality(
      textDirection: direction,
      child: Text(
        text,
        style: style,
        textAlign: align,
        textDirection: direction,
        maxLines: maxLines,
        overflow: overflow,
      ),
    );
  }
}

/// Expandable post body with automatic RTL/LTR direction based on content.
class AutoDirectionReadMore extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final int trimLines;
  final TrimMode trimMode;
  final String trimCollapsedText;
  final String trimExpandedText;
  final TextStyle moreStyle;
  final TextStyle lessStyle;
  final TextAlign? textAlign;

  const AutoDirectionReadMore(
    this.text, {
    super.key,
    this.style,
    this.trimLines = 4,
    this.trimMode = TrimMode.Line,
    this.trimCollapsedText = ' more',
    this.trimExpandedText = ' less',
    this.moreStyle = const TextStyle(fontWeight: FontWeight.w600),
    this.lessStyle = const TextStyle(fontWeight: FontWeight.w600),
    this.textAlign,
  });

  @override
  Widget build(BuildContext context) {
    final direction = textDirectionFor(text);
    final align = textAlignFor(text, override: textAlign);

    return Directionality(
      textDirection: direction,
      child: ReadMoreText(
        text,
        style: style,
        textAlign: align,
        textDirection: direction,
        trimLines: trimLines,
        trimMode: trimMode,
        trimCollapsedText: trimCollapsedText,
        trimExpandedText: trimExpandedText,
        moreStyle: moreStyle,
        lessStyle: lessStyle,
      ),
    );
  }
}
