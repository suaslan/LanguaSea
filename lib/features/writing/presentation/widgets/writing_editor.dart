import 'package:material_ui/material_ui.dart';

import 'writing_colors.dart';

class WritingEditor extends StatelessWidget {
  const WritingEditor({
    super.key,
    required this.controller,
    required this.wordCount,
    required this.minimumWords,
    required this.maximumWords,
    required this.onChanged,
  });

  final TextEditingController controller;
  final int wordCount;
  final int minimumWords;
  final int maximumWords;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final underMinimum = wordCount < minimumWords;
    final overMaximum = wordCount > maximumWords;
    final countColor = overMaximum || underMinimum
        ? const Color(0xFFFFC58A)
        : WritingColors.accent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          onChanged: onChanged,
          minLines: 9,
          maxLines: 18,
          maxLength: 10000,
          textCapitalization: TextCapitalization.sentences,
          style: const TextStyle(
            color: WritingColors.primaryText,
            height: 1.55,
          ),
          decoration: InputDecoration(
            hintText: 'Yanıtını İngilizce yaz…',
            hintStyle: const TextStyle(color: WritingColors.secondaryText),
            filled: true,
            fillColor: WritingColors.surface,
            counterText: '',
            contentPadding: const EdgeInsets.all(16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: WritingColors.accent.withValues(alpha: .15),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: WritingColors.accent.withValues(alpha: .15),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: WritingColors.accent),
            ),
          ),
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: Text(
                underMinimum
                    ? 'En az $minimumWords kelime yazmalısın.'
                    : overMaximum
                    ? 'En fazla $maximumWords kelime yazabilirsin.'
                    : 'Hedef: $minimumWords–$maximumWords kelime',
                style: TextStyle(
                  color: underMinimum || overMaximum
                      ? const Color(0xFFFFC58A)
                      : WritingColors.secondaryText,
                  fontSize: 12,
                ),
              ),
            ),
            Text(
              '$wordCount kelime',
              style: TextStyle(
                color: countColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
