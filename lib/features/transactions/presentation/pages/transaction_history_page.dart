import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/di/injection_container.dart';
import 'package:orbit_mutual_fund/core/routing/route_names.dart';
import 'package:orbit_mutual_fund/core/theme/app_theme.dart';
import 'package:orbit_mutual_fund/core/utils/enum_mappers.dart';
import 'package:orbit_mutual_fund/core/widgets/common_widgets.dart';
import 'package:orbit_mutual_fund/core/widgets/loading_skeleton.dart';
import 'package:orbit_mutual_fund/core/widgets/state_widgets.dart';
import 'package:orbit_mutual_fund/features/transactions/presentation/bloc/transaction_history_bloc.dart';
import 'package:orbit_mutual_fund/shared/models/transaction_summary.dart';
import 'package:orbit_mutual_fund/shared/widgets/transaction_tile.dart';

/// Transaction History (SCR-03) with infinite scroll pagination, optional type
/// and status filter chips (TXN-05), pull-to-refresh, and inline retry.
class TransactionHistoryPage extends StatelessWidget {
  /// Creates the [TransactionHistoryPage] screen (`SCR-03`).
  const TransactionHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TransactionHistoryBloc>(
      create: (_) => sl<TransactionHistoryBloc>()
        ..add(const TransactionHistoryRequested()),
      child: const _TransactionHistoryView(),
    );
  }
}

class _TransactionHistoryView extends StatefulWidget {
  const _TransactionHistoryView();

  @override
  State<_TransactionHistoryView> createState() =>
      _TransactionHistoryViewState();
}

class _TransactionHistoryViewState extends State<_TransactionHistoryView> {
  final ScrollController _scrollController = ScrollController();

  static const List<String> _typeFilters = <String>[
    'ALL',
    'SIP',
    'PURCHASE',
    'REDEMPTION',
    'SWITCH_IN',
    'SWITCH_OUT',
  ];

  static const List<String> _statusFilters = <String>[
    'ALL',
    'SUCCESS',
    'PENDING',
    'FAILED',
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) {
      return;
    }
    final threshold = _scrollController.position.maxScrollExtent - 180;
    if (_scrollController.position.pixels >= threshold) {
      context
          .read<TransactionHistoryBloc>()
          .add(const TransactionNextPageRequested());
    }
  }

  /// Dispatches a full refresh and keeps [RefreshIndicator] visible until the
  /// BLoC emits a settled state (or times out safely).
  Future<void> _onRefresh(BuildContext context) async {
    final bloc = context.read<TransactionHistoryBloc>();
    final nextSettled = bloc.stream
        .firstWhere(
          (state) =>
              state is! TransactionHistoryInitial &&
              state is! TransactionHistoryLoading,
        )
        .timeout(
          const Duration(seconds: 10),
          onTimeout: () => bloc.state,
        )
        .catchError((_) => bloc.state);

    bloc.add(const TransactionHistoryRefreshed());
    await nextSettled;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.transactionHistoryTitle),
      ),
      body: Column(
        children: <Widget>[
          // Optional filter chips (TXN-05)
          BlocBuilder<TransactionHistoryBloc, TransactionHistoryState>(
            buildWhen: (prev, next) =>
                prev.typeFilter != next.typeFilter ||
                prev.statusFilter != next.statusFilter,
            builder: (context, state) {
              return Container(
                width: double.infinity,
                color: colors.surface,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        itemCount: _typeFilters.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final value = _typeFilters[index];
                          final isAll = value == 'ALL';
                          final selected = isAll
                              ? state.typeFilter == null
                              : state.typeFilter == value;
                          final label = isAll
                              ? 'All Types'
                              : EnumMappers.transactionTypeLabel(value);
                          return ChoiceChip(
                            label: Text(label),
                            selected: selected,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) {
                              context.read<TransactionHistoryBloc>().add(
                                    TransactionFilterChanged(
                                      typeFilter: isAll ? null : value,
                                      updateType: true,
                                    ),
                                  );
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 34,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        itemCount: _statusFilters.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final value = _statusFilters[index];
                          final isAll = value == 'ALL';
                          final selected = isAll
                              ? state.statusFilter == null
                              : state.statusFilter == value;
                          final label = isAll
                              ? 'All Status'
                              : EnumMappers.transactionStatusLabel(value);
                          return ChoiceChip(
                            label: Text(label),
                            selected: selected,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) {
                              context.read<TransactionHistoryBloc>().add(
                                    TransactionFilterChanged(
                                      statusFilter: isAll ? null : value,
                                      updateStatus: true,
                                    ),
                                  );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const Divider(),

          // List body
          Expanded(
            child: BlocBuilder<TransactionHistoryBloc, TransactionHistoryState>(
              builder: (context, state) {
                if (state is TransactionHistoryInitial ||
                    state is TransactionHistoryLoading) {
                  return const SingleChildScrollView(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: ListSkeleton(itemCount: 8),
                  );
                }

                if (state is TransactionHistoryError) {
                  return RefreshIndicator(
                    color: colors.primaryAccent,
                    onRefresh: () => _onRefresh(context),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: <Widget>[
                        ErrorStateWidget(
                          message: state.message,
                          onRetry: () => context
                              .read<TransactionHistoryBloc>()
                              .add(const TransactionHistoryRequested()),
                        ),
                      ],
                    ),
                  );
                }

                if (state is TransactionHistoryEmpty) {
                  return RefreshIndicator(
                    color: colors.primaryAccent,
                    onRefresh: () => _onRefresh(context),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: const <Widget>[
                        EmptyStateWidget(
                          icon: Icons.receipt_long_outlined,
                          message: AppStrings.noTransactionsYet,
                        ),
                      ],
                    ),
                  );
                }

                final List<TransactionSummary> items;
                final bool isLoadingMore;
                final bool hasMore;
                final bool isFromCache;
                final String? paginationError;

                switch (state) {
                  case TransactionHistoryLoaded(
                      items: final rows,
                      hasMore: final more,
                      isFromCache: final cached,
                    ):
                    items = rows;
                    hasMore = more;
                    isLoadingMore = false;
                    isFromCache = cached;
                    paginationError = null;
                  case TransactionHistoryLoadingMore(
                      items: final rows,
                      hasMore: final more,
                      isFromCache: final cached,
                    ):
                    items = rows;
                    hasMore = more;
                    isLoadingMore = true;
                    isFromCache = cached;
                    paginationError = null;
                  case TransactionHistoryPaginationError(
                      items: final rows,
                      hasMore: final more,
                      errorMessage: final msg,
                      isFromCache: final cached,
                    ):
                    items = rows;
                    hasMore = more;
                    isLoadingMore = false;
                    isFromCache = cached;
                    paginationError = msg;
                  default:
                    return const SizedBox.shrink();
                }

                final showFooter = isLoadingMore ||
                    paginationError != null ||
                    !hasMore;

                return RefreshIndicator(
                  color: colors.primaryAccent,
                  onRefresh: () => _onRefresh(context),
                  child: ListView.builder(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount:
                        items.length + (showFooter ? 1 : 0) + (isFromCache ? 1 : 0),
                    itemBuilder: (context, index) {
                      var adjustedIndex = index;
                      if (isFromCache) {
                        if (index == 0) {
                          return const CacheNoticeBanner(
                            message: AppStrings.offlineCacheBanner,
                          );
                        }
                        adjustedIndex -= 1;
                      }

                      if (adjustedIndex < items.length) {
                        final txn = items[adjustedIndex];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: TransactionTile(
                            transaction: txn,
                            showCardBorder: true,
                            onTap: () => context.push(
                              RouteNames.transactionDetails(txn.transactionId),
                              extra: txn,
                            ),
                          ),
                        );
                      }

                      // Footer: loader, inline pagination retry, or end-of-list.
                      if (isLoadingMore) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: colors.primaryAccent,
                              ),
                            ),
                          ),
                        );
                      }

                      if (paginationError != null) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: ErrorStateWidget(
                            compact: true,
                            message: paginationError,
                            onRetry: () => context
                                .read<TransactionHistoryBloc>()
                                .add(const TransactionPaginationRetried()),
                          ),
                        );
                      }

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        child: Center(
                          child: Text(
                            AppStrings.endOfList,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: colors.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
