import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../holdings/holdings_providers.dart';
import '../orders/trade_ticket.dart';
import '../orders/trading_account.dart';
import '../profile/app_preferences.dart';
import '../../utils/Shared_UI_widgets.dart';

Future<void> showWallet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  builder: (context) => Consumer(
    builder: (context, ref, _) {
      final account = ref.watch(tradingProvider);
      final totals = ref.watch(portfolioTotalsProvider);
      final cash = account.value?.cash;
      final hideBalance = ref.watch(walletBalanceHiddenProvider);
      final profit = totals.value - totals.invested;
      return AccountSheet(
        title: 'Wallet',
        children: [
          DeskCard(
            child: Column(
              spacing: 12,
              children: [
                TradeDetail(
                  label: 'Available cash',
                  value: formatCashBalance(cash, hidden: hideBalance),
                ),
                TradeDetail(
                  label: 'Invested',
                  value: formatPaise(totals.invested),
                ),
                TradeDetail(
                  label: 'Current value',
                  value: formatPaise(totals.value),
                ),
                const Divider(),
                TradeDetail(
                  label: 'Total P&L',
                  value:
                      '${formatPaise(profit, signed: true)} '
                      '(${formatPercent(profit, totals.invested)})',
                ),
              ],
            ),
          ),
        ],
      );
    },
  ),
);
