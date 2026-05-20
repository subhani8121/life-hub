import 'package:flutter/material.dart';

class LifeProgressCard extends StatelessWidget {
  const LifeProgressCard({
    super.key,
    required this.lifeScore,
    required this.level,
    required this.levelTitle,
    required this.totalXp,
    required this.xpIntoLevel,
    required this.xpPerLevel,
    required this.tasksScore,
    required this.habitsScore,
    required this.remindersScore,
    required this.spendingScore,
  });

  final int lifeScore;
  final int level;
  final String levelTitle;
  final int totalXp;
  final int xpIntoLevel;
  final int xpPerLevel;
  final int tasksScore;
  final int habitsScore;
  final int remindersScore;
  final int spendingScore;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final levelProgress = xpPerLevel == 0 ? 0.0 : xpIntoLevel / xpPerLevel;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: <Color>[
                colorScheme.primaryContainer.withValues(alpha: 0.50),
                colorScheme.surface.withValues(alpha: 0.85),
                colorScheme.tertiaryContainer.withValues(alpha: 0.45),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: <Color>[
                          colorScheme.secondaryContainer,
                          colorScheme.primaryContainer,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(
                        color: colorScheme.surface.withValues(alpha: 0.9),
                        width: 2,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Text(
                          '$lifeScore',
                          style: textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                        Text(
                          'score',
                          style: textTheme.labelSmall?.copyWith(
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Level $level - $levelTitle',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text('$totalXp total XP', style: textTheme.bodyMedium),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: levelProgress,
                            minHeight: 9,
                            backgroundColor:
                                colorScheme.surfaceContainerHighest,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              colorScheme.secondary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$xpIntoLevel / $xpPerLevel XP to next level',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  _MetricPill(label: 'Tasks', value: tasksScore),
                  _MetricPill(label: 'Habits', value: habitsScore),
                  _MetricPill(label: 'Reminders', value: remindersScore),
                  _MetricPill(label: 'Spending', value: spendingScore),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final Color tone = _toneFor(value, colorScheme);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.2),
        border: Border.all(color: tone.withValues(alpha: 0.45)),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        '$label $value%',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: tone,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

Color _toneFor(int value, ColorScheme colorScheme) {
  if (value >= 80) return colorScheme.tertiary;
  if (value >= 55) return colorScheme.secondary;
  return colorScheme.error;
}
