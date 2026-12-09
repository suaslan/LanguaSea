import 'package:material_ui/material_ui.dart';

import '../../data/writing_task.dart';
import 'writing_colors.dart';

class WritingTaskCard extends StatelessWidget {
  const WritingTaskCard({super.key, required this.task, required this.onTap});

  final WritingTask task;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: WritingColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: WritingColors.accent.withValues(alpha: .14),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _levelBadge(task.level),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      task.topic ?? 'Konu bilgisi yok',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: WritingColors.secondaryText,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: WritingColors.accent,
                    size: 19,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                task.title,
                style: const TextStyle(
                  color: WritingColors.primaryText,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (task.description case final description?) ...[
                const SizedBox(height: 6),
                Text(
                  description,
                  style: const TextStyle(
                    color: WritingColors.secondaryText,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  if (task.estimatedMinutes case final minutes?) ...[
                    const Icon(
                      Icons.schedule_rounded,
                      color: WritingColors.accent,
                      size: 15,
                    ),
                    const SizedBox(width: 5),
                    Text('$minutes dk', style: _metaStyle),
                    const SizedBox(width: 15),
                  ],
                  const Icon(
                    Icons.short_text_rounded,
                    color: WritingColors.accent,
                    size: 16,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${task.minimumWords}–${task.maximumWords} kelime',
                    style: _metaStyle,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Göreve başla',
                style: TextStyle(
                  color: WritingColors.accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _levelBadge(String level) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: WritingColors.accent.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      level,
      style: const TextStyle(
        color: WritingColors.accent,
        fontSize: 11,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  static const _metaStyle = TextStyle(
    color: WritingColors.secondaryText,
    fontSize: 11,
  );
}
