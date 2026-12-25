import 'package:material_ui/material_ui.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/theme/app_theme.dart';

/// Reusable quick-action tile grid (HOM-06).
class QuickActionsGrid extends StatelessWidget {
  /// Creates a [QuickActionsGrid] invoking [onActionTap] with the tapped label.
  const QuickActionsGrid({
    super.key,
    required this.onActionTap,
  });

  final ValueChanged<String> onActionTap;

  @override
  Widget build(BuildContext context) {
    const actions = <_QuickActionItem>[
      _QuickActionItem(
        label: AppStrings.actionInvest,
        icon: Icons.add_chart_rounded,
      ),
      _QuickActionItem(
        label: AppStrings.actionRedeem,
        icon: Icons.account_balance_wallet_outlined,
      ),
      _QuickActionItem(
        label: AppStrings.actionStartSip,
        icon: Icons.autorenew_rounded,
      ),
      _QuickActionItem(
        label: AppStrings.actionStatements,
        icon: Icons.description_outlined,
      ),
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: actions.map((action) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: _QuickActionTile(
              icon: action.icon,
              label: action.label,
              onTap: () => onActionTap(action.label),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _QuickActionItem {
  const _QuickActionItem({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          side: BorderSide(color: colors.divider),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: colors.surfaceVariant,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 20, color: colors.primaryAccent),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
