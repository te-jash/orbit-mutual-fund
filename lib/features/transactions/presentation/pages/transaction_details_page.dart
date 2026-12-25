import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/di/injection_container.dart';
import 'package:orbit_mutual_fund/core/theme/app_theme.dart';
import 'package:orbit_mutual_fund/core/utils/app_formatters.dart';
import 'package:orbit_mutual_fund/core/utils/enum_mappers.dart';
import 'package:orbit_mutual_fund/core/widgets/common_widgets.dart';
import 'package:orbit_mutual_fund/core/widgets/loading_skeleton.dart';
import 'package:orbit_mutual_fund/core/widgets/state_widgets.dart';
import 'package:orbit_mutual_fund/features/transactions/domain/entities/transaction_details.dart';
import 'package:orbit_mutual_fund/features/transactions/presentation/bloc/transaction_details_cubit.dart';
import 'package:orbit_mutual_fund/shared/models/transaction_summary.dart';

/// Transaction Details (SCR-04).
///
/// Renders exact API charges and net amount without recalculation (`TXD-04`),
/// handles nullable `PENDING`/`FAILED` fields safely (`TXD-03`), includes a
/// status timeline, copy-to-clipboard ID, and a receipt summary share sheet
/// (`TXD-06`).
class TransactionDetailsPage extends StatelessWidget {
  /// Creates a [TransactionDetailsPage] fetching full data for [transactionId]
  /// while optionally rendering [preview] fields during initial load (`TXD-01`).
  const TransactionDetailsPage({
    super.key,
    required this.transactionId,
    this.preview,
  });

  final String transactionId;
  final TransactionSummary? preview;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TransactionDetailsCubit>(
      create: (_) => sl<TransactionDetailsCubit>()..load(transactionId),
      child: _TransactionDetailsView(
        transactionId: transactionId,
        preview: preview,
      ),
    );
  }
}

class _TransactionDetailsView extends StatelessWidget {
  const _TransactionDetailsView({
    required this.transactionId,
    this.preview,
  });

  final String transactionId;
  final TransactionSummary? preview;

  void _copyTransactionId(BuildContext context, String id) {
    Clipboard.setData(ClipboardData(text: id));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Transaction ID copied to clipboard'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  String _buildReceiptSummary(TransactionDetails d) {
    final buffer = StringBuffer()
      ..writeln('Orbit Mutual Fund — Transaction Receipt')
      ..writeln('---------------------------------------')
      ..writeln('Scheme: ${d.schemeName}')
      ..writeln('Category: ${EnumMappers.categoryLabel(d.category)}')
      ..writeln('Transaction ID: ${d.transactionId}')
      ..writeln('Type: ${EnumMappers.transactionTypeLabel(d.transactionType)}')
      ..writeln('Date: ${AppFormatters.formatDate(d.transactionDate)}')
      ..writeln('Status: ${EnumMappers.transactionStatusLabel(d.status)}')
      ..writeln('Status Message: ${d.statusMessage}');

    if (d.isFailed && d.failureReason != null) {
      buffer.writeln('Failure Reason: ${d.failureReason}');
    }

    buffer.writeln('Folio Number: ${d.folioNumber}');
    if (d.sipId != null) {
      buffer.writeln('SIP ID: ${d.sipId}');
    }
    if (d.instalmentNumber != null) {
      buffer.writeln('Instalment No.: #${d.instalmentNumber}');
    }

    buffer
      ..writeln('Amount: ${AppFormatters.formatCurrency(d.amount)}')
      ..writeln(
        'NAV: ${d.nav != null ? '₹${AppFormatters.formatNav(d.nav!)}' : (d.isPending ? AppStrings.awaitingAllotment : 'Not allotted')}',
      )
      ..writeln(
        'NAV Date: ${d.navDate != null ? AppFormatters.formatDate(d.navDate) : (d.isPending ? AppStrings.awaitingAllotment : 'Not allotted')}',
      )
      ..writeln(
        'Units: ${d.units != null ? AppFormatters.formatUnits(d.units!) : (d.isPending ? AppStrings.awaitingAllotment : 'Not allotted')}',
      )
      ..writeln(
        'Stamp Duty: ${AppFormatters.formatCurrency(d.charges.stampDuty)}',
      )
      ..writeln('STT: ${AppFormatters.formatCurrency(d.charges.stt)}')
      ..writeln(
        'Exit Load: ${AppFormatters.formatCurrency(d.charges.exitLoad)}',
      )
      ..writeln(
        'Total Charges: ${AppFormatters.formatCurrency(d.charges.totalCharges)}',
      )
      ..writeln('Net Amount: ${AppFormatters.formatCurrency(d.netAmount)}')
      ..writeln('Payment Mode: ${EnumMappers.paymentModeLabel(d.paymentMode)}')
      ..writeln('Bank: ${d.bankName}')
      ..write('Account: ${d.maskedAccountNumber}');

    return buffer.toString();
  }

  /// Opens a lightweight receipt share sheet backed by the system clipboard,
  /// avoiding external native share plugin dependencies (`TXD-06`).
  void _showShareReceiptSheet(BuildContext context, TransactionDetails details) {
    final summary = _buildReceiptSummary(details);
    final colors = context.appColors;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Semantics(
                  header: true,
                  child: Text(
                    'Share Receipt Summary',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Copy this formatted receipt to paste in email or messaging apps.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: colors.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.border),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        summary,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.45,
                          fontFamily: 'monospace',
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                PrimaryButton(
                  label: 'Copy Receipt Summary',
                  icon: Icons.copy_all_rounded,
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: summary));
                    Navigator.of(sheetContext).pop();
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text('Receipt summary copied to clipboard'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.transactionDetailsTitle),
        actions: <Widget>[
          BlocBuilder<TransactionDetailsCubit, TransactionDetailsState>(
            buildWhen: (prev, next) =>
                prev.runtimeType != next.runtimeType ||
                (next is TransactionDetailsLoaded &&
                    prev is TransactionDetailsLoaded &&
                    prev.details.transactionId != next.details.transactionId),
            builder: (context, state) {
              if (state is! TransactionDetailsLoaded) {
                return const SizedBox.shrink();
              }
              return IconButton(
                tooltip: 'Share receipt summary',
                icon: const Icon(Icons.share_outlined),
                onPressed: () => _showShareReceiptSheet(context, state.details),
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<TransactionDetailsCubit, TransactionDetailsState>(
        builder: (context, state) {
          if (state is TransactionDetailsLoading) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: <Widget>[
                  if (preview != null) ...<Widget>[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          children: <Widget>[
                            Text(
                              AppFormatters.formatCurrency(preview!.amount),
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: colors.primaryAccent,
                              ),
                            ),
                            const SizedBox(height: 8),
                            StatusBadge(status: preview!.status),
                            const SizedBox(height: 8),
                            Text(
                              preview!.schemeName,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  const CardSkeleton(height: 180),
                  const SizedBox(height: AppSpacing.md),
                  const CardSkeleton(height: 160),
                ],
              ),
            );
          }

          if (state is TransactionDetailsNotFound) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Center(
                child: EmptyStateWidget(
                  icon: Icons.search_off_rounded,
                  title: 'Transaction Not Found',
                  message: state.message,
                  actionLabel: 'Go Back',
                  onAction: () => context.pop(),
                ),
              ),
            );
          }

          if (state is TransactionDetailsError) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Center(
                child: ErrorStateWidget(
                  message: state.message,
                  onRetry: () => context
                      .read<TransactionDetailsCubit>()
                      .load(transactionId),
                ),
              ),
            );
          }

          final loaded = state as TransactionDetailsLoaded;
          final d = loaded.details;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (loaded.isFromCache)
                  const CacheNoticeBanner(
                    message: AppStrings.offlineCacheBanner,
                  ),

                // Header card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      children: <Widget>[
                        Text(
                          AppFormatters.formatCurrency(d.amount),
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            color: colors.textPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        StatusBadge(status: d.status),
                        const SizedBox(height: 10),
                        Text(
                          d.statusMessage,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // TXD-03: Prominent failure box for FAILED transactions.
                if (d.isFailed && d.failureReason != null) ...<Widget>[
                  Semantics(
                    container: true,
                    liveRegion: true,
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: colors.negativeSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: colors.negative.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Icon(
                            Icons.error_rounded,
                            color: colors.negative,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Failure Reason',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: colors.negative,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  d.failureReason!,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: colors.textPrimary,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                // Scheme & transaction info
                _DetailsCard(
                  title: 'Order Information',
                  children: <Widget>[
                    _DetailRow(label: 'Scheme', value: d.schemeName),
                    _DetailRow(
                      label: 'Category',
                      value: EnumMappers.categoryLabel(d.category),
                    ),
                    _DetailRow(
                      label: 'Transaction ID',
                      value: d.transactionId,
                      trailing: IconButton(
                        tooltip: 'Copy Transaction ID',
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        visualDensity: VisualDensity.compact,
                        onPressed: () =>
                            _copyTransactionId(context, d.transactionId),
                      ),
                    ),
                    _DetailRow(
                      label: 'Type',
                      value: EnumMappers.transactionTypeLabel(d.transactionType),
                    ),
                    _DetailRow(
                      label: 'Date',
                      value: AppFormatters.formatDate(d.transactionDate),
                    ),
                    _DetailRow(label: 'Folio Number', value: d.folioNumber),
                    // TXD-03: Hide nullable SIP fields on non-SIP orders.
                    if (d.sipId != null)
                      _DetailRow(label: 'SIP ID', value: d.sipId!),
                    if (d.instalmentNumber != null)
                      _DetailRow(
                        label: 'Instalment No.',
                        value: '#${d.instalmentNumber}',
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),

                // Allotment section (PENDING shows "Awaiting allotment")
                _DetailsCard(
                  title: 'Unit Allotment',
                  children: <Widget>[
                    _DetailRow(
                      label: 'NAV',
                      value: d.nav != null
                          ? '₹${AppFormatters.formatNav(d.nav!)}'
                          : (d.isPending
                              ? AppStrings.awaitingAllotment
                              : 'Not allotted'),
                    ),
                    _DetailRow(
                      label: 'NAV Date',
                      value: d.navDate != null
                          ? AppFormatters.formatDate(d.navDate)
                          : (d.isPending
                              ? AppStrings.awaitingAllotment
                              : 'Not allotted'),
                    ),
                    _DetailRow(
                      label: 'Units',
                      value: d.units != null
                          ? AppFormatters.formatUnits(d.units!)
                          : (d.isPending
                              ? AppStrings.awaitingAllotment
                              : 'Not allotted'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),

                // Charges & Net Amount — exact API values, zero client recalculation (TXD-04).
                _DetailsCard(
                  title: 'Charges & Net Amount',
                  children: <Widget>[
                    _DetailRow(
                      label: 'Stamp Duty',
                      value: AppFormatters.formatCurrency(d.charges.stampDuty),
                    ),
                    _DetailRow(
                      label: 'STT',
                      value: AppFormatters.formatCurrency(d.charges.stt),
                    ),
                    _DetailRow(
                      label: 'Exit Load',
                      value: AppFormatters.formatCurrency(d.charges.exitLoad),
                    ),
                    _DetailRow(
                      label: 'Total Charges',
                      value:
                          AppFormatters.formatCurrency(d.charges.totalCharges),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Divider(),
                    ),
                    _DetailRow(
                      label: 'Net Amount',
                      value: AppFormatters.formatCurrency(d.netAmount),
                      emphasize: true,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),

                // Payment info
                _DetailsCard(
                  title: 'Payment Details',
                  children: <Widget>[
                    _DetailRow(
                      label: 'Payment Mode',
                      value: EnumMappers.paymentModeLabel(d.paymentMode),
                    ),
                    _DetailRow(label: 'Bank', value: d.bankName),
                    _DetailRow(
                      label: 'Account Number',
                      value: d.maskedAccountNumber,
                    ),
                  ],
                ),

                // Optional vertical status timeline (TXD-06)
                if (d.statusHistory.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  _DetailsCard(
                    title: 'Status Timeline',
                    children: List<Widget>.generate(
                      d.statusHistory.length,
                      (index) {
                        final item = d.statusHistory[index];
                        final isLast = index == d.statusHistory.length - 1;
                        return _TimelineRow(
                          item: item,
                          isLast: isLast,
                          status: d.status,
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.emphasize = false,
    this.trailing,
  });

  final String label;
  final String value;
  final bool emphasize;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: TextStyle(
                fontSize: emphasize ? 14 : 13,
                fontWeight: emphasize ? FontWeight.w700 : FontWeight.w400,
                color: emphasize ? colors.textPrimary : colors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: emphasize ? 15 : 13,
                      fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
                      color: emphasize
                          ? colors.primaryAccent
                          : colors.textPrimary,
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.item,
    required this.isLast,
    required this.status,
  });

  final StatusHistoryItem item;
  final bool isLast;
  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final (dotColor, _) = EnumMappers.transactionStatusColorsFor(
      isLast ? status : 'SUCCESS',
      colors,
    );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 22,
            child: Column(
              children: <Widget>[
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(top: 4),
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: colors.divider,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AppFormatters.formatTimestamp(item.timestamp),
                    style: TextStyle(
                      fontSize: 11.5,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
