import 'package:flutter/material.dart';

class FeatureStatItem {
  const FeatureStatItem({required this.label, required this.value});

  final String label;
  final String value;
}

class FeatureHeaderCard extends StatelessWidget {
  const FeatureHeaderCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.stats,
    required this.primaryActionLabel,
    required this.primaryActionIcon,
    required this.onPrimaryAction,
    this.secondaryAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<FeatureStatItem> stats;
  final String primaryActionLabel;
  final IconData primaryActionIcon;
  final VoidCallback onPrimaryAction;
  final Widget? secondaryAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              colors: <Color>[
                colorScheme.primaryContainer.withValues(alpha: 0.38),
                colorScheme.surface.withValues(alpha: 0.95),
                colorScheme.secondaryContainer.withValues(alpha: 0.22),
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
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: colorScheme.primaryContainer.withValues(
                        alpha: 0.95,
                      ),
                    ),
                    child: Icon(icon, color: colorScheme.onPrimaryContainer),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: textTheme.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (stats.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: stats
                      .map((item) => _FeatureStatChip(item: item))
                      .toList(),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onPrimaryAction,
                      icon: Icon(primaryActionIcon),
                      label: Text(primaryActionLabel),
                    ),
                  ),
                  if (secondaryAction != null) ...<Widget>[
                    const SizedBox(width: 8),
                    secondaryAction!,
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureStatChip extends StatelessWidget {
  const _FeatureStatChip({required this.item});

  final FeatureStatItem item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        color: colorScheme.surface.withValues(alpha: 0.84),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            '${item.label}: ',
            style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurface),
          ),
          Text(
            item.value,
            style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
