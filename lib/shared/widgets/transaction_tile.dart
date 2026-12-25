import 'package:material_ui/material_ui.dart';
import 'package:orbit_mutual_fund/core/theme/app_theme.dart';
import 'package:orbit_mutual_fund/core/utils/app_formatters.dart';
import 'package:orbit_mutual_fund/core/utils/enum_mappers.dart';
import 'package:orbit_mutual_fund/core/widgets/common_widgets.dart';
import 'package:orbit_mutual_fund/shared/models/transaction_summary.dart';

/// Shared transaction row widget reused on both Home Dashboard and
/// Transaction History screens (`HOM-14`, `TXN-01`).
class TransactionTile extends StatelessWidget {
  /// Creates a [TransactionTile] displaying [transaction].
  ///
  /// Set [showCardBorder] to `true` when rendering inside a standalone list.
  const TransactionTile({
    super.key,
    required this.transaction,
    required this.onTap,
    this.showCardBorder = false,
  });

  final TransactionSummary transaction;
  final VoidCallback onTap;
  final bool showCardBorder;

  IconData _iconForType(String type) {
    return switch (type.toUpperCase()) {
      'SIP' => Icons.autorenew_rounded,
      'PURCHASE' => Icons.south_west_rounded,
      'REDEMPTION' => Icons.north_east_rounded,
      'SWITCH_IN' || 'SWITCH_OUT' => Icons.swap_horiz_rounded,
      _ => Icons.receipt_long_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final typeLabel =
        EnumMappers.transactionTypeLabel(transaction.transactionType);
    final statusLabel =
        EnumMappers.transactionStatusLabel(transaction.status);
    final dateLabel = AppFormatters.formatDate(transaction.transactionDate);
    final amountLabel = AppFormatters.formatCurrency(transaction.amount);

    final content = Semantics(
      button: true,
      label:
          '${transaction.schemeName}, $typeLabel, $dateLabel, $amountLabel, status $statusLabel',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colors.surfaceVariant,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _iconForType(transaction.transactionType),
                  size: 19,
                  color: colors.primaryAccent,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      transaction.schemeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$typeLabel • $dateLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(
                    amountLabel,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  StatusBadge(status: transaction.status),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (!showCardBorder) {
      return content;
    }
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.divider),
      ),
      child: content,
    );
  }
}
