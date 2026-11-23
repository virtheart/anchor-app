import 'package:flutter/material.dart';

import 'package:anchor_app/core/app_strings.dart';
import 'package:anchor_app/core/app_theme.dart';
import 'package:anchor_app/features/today/top3_suggestions.dart';
import 'package:anchor_app/widgets/anchor_actions.dart';

/// Top 3 空态：展示推荐的前几项，并提供「采用推荐 / 自己挑选」。
class Top3EmptyCard extends StatelessWidget {
  const Top3EmptyCard({
    super.key,
    required this.strings,
    required this.suggestions,
    required this.onAdopt,
    required this.onPick,
  });

  final AppStrings strings;
  final List<Top3Suggestion> suggestions;
  final VoidCallback onAdopt;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final AppSemanticColors c = AppSemanticColors.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            strings.topThreeEmptyTitle,
            style: AppTextStyles.bodyLargeMedium.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            strings.topThreeEmptyBody,
            style: AppTextStyles.bodySmallRegular.copyWith(
              color: c.textSecondary,
            ),
          ),
          if (suggestions.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            for (final Top3Suggestion suggestion in suggestions) ...<Widget>[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.bolt_rounded,
                      size: 16,
                      color: suggestion.tier == Top3Tier.overdue
                          ? c.textDanger
                          : c.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        suggestion.task.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMediumRegular.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        suggestion.reason(strings),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.captionRegular.copyWith(
                          color: suggestion.tier == Top3Tier.overdue
                              ? c.textDanger
                              : c.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              Expanded(
                child: AnchorActionButton(
                  key: const Key('top3_empty_pick'),
                  label: strings.topThreePick,
                  outlined: true,
                  onTap: onPick,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AnchorActionButton(
                  key: const Key('top3_empty_adopt'),
                  label: strings.topThreeAdopt,
                  onTap: suggestions.isEmpty ? () {} : onAdopt,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
