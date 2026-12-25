import 'package:material_ui/material_ui.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/theme/app_theme.dart';
import 'package:orbit_mutual_fund/core/utils/app_formatters.dart';
import 'package:orbit_mutual_fund/core/utils/enum_mappers.dart';
import 'package:orbit_mutual_fund/features/home/domain/entities/home_entities.dart';

/// Active SIP card with optional "Due soon" badge (HOM-09, optional HOM-11).
class ActiveSipCard extends StatelessWidget {
  /// Creates an [ActiveSipCard] displaying [sip] relative to [asOnDate] for
  /// computing the optional `"Due soon"` badge (`HOM-11`).
  const ActiveSipCard({
    super.key,
    required this.sip,
    required this.asOnDate,
    required this.onTap,
  });

  final ActiveSipItem sip;
  final DateTime? asOnDate;
  final VoidCallback onTap;

  bool get _isDueSoon {
    final nextDate = AppFormatters.tryParseDate(sip.nextInstalmentDate);
    if (nextDate == null) {
      return false;
    }
    final reference = asOnDate ?? DateTime.now();
    final diff = nextDate.difference(DateTime(reference.year, reference.month, reference.day)).inDays;
    return diff >= 0 && diff <= AppConstants.dueSoonDaysThreshold;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final freqLabel = EnumMappers.frequencyLabel(sip.frequency);
    final nextLabel = AppFormatters.formatDate(sip.nextInstalmentDate);
    final amountLabel = AppFormatters.formatCurrency(sip.amount);

    return Semantics(
      button: true,
      label:
          '${sip.schemeName}, $freqLabel SIP of $amountLabel, next instalment $nextLabel${_isDueSoon ? ', due soon' : ''}',
      excludeSemantics: true,
      child: SizedBox(
        width: 224,
        child: Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: colors.divider),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceVariant,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          freqLabel,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: colors.secondaryAccent,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (_isDueSoon)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.warningSoft,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Due soon',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: colors.warning,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    sip.schemeName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    amountLabel,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: colors.primaryAccent,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Next: $nextLabel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Optional bottom sheet displaying complete SIP mandate details (HOM-11).
void showSipDetailsBottomSheet(BuildContext context, ActiveSipItem sip) {
  final progress = sip.totalInstalments > 0
      ? (sip.instalmentsPaid / sip.totalInstalments).clamp(0.0, 1.0)
      : 0.0;
  final colors = context.appColors;

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      final sheetColors = ctx.appColors;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            0,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                sip.schemeName,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: sheetColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'SIP ID: ${sip.sipId} • Folio: ${sip.folioNumber}',
                style: TextStyle(
                  fontSize: 12.5,
                  color: sheetColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              _SheetRow(
                label: 'Instalment Amount',
                value: AppFormatters.formatCurrency(sip.amount),
              ),
              _SheetRow(
                label: 'Frequency',
                value: EnumMappers.frequencyLabel(sip.frequency),
              ),
              _SheetRow(
                label: 'Next Instalment',
                value: AppFormatters.formatDate(sip.nextInstalmentDate),
              ),
              _SheetRow(
                label: 'Start Date',
                value: AppFormatters.formatDate(sip.startDate),
              ),
              _SheetRow(
                label: 'End Date',
                value: AppFormatters.formatDate(sip.endDate),
              ),
              _SheetRow(
                label: 'Status',
                value: EnumMappers.sipStatusLabel(sip.status),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Instalments Paid: ${sip.instalmentsPaid} of ${sip.totalInstalments}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: sheetColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: sheetColors.surfaceVariant,
                  valueColor:
                      AlwaysStoppedAnimation<Color>(sheetColors.positive),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _SheetRow extends StatelessWidget {
  const _SheetRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: colors.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
