import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/ox_app_bar.dart';
import '../../core/widgets/ox_card.dart';
import '../../core/widgets/ox_input.dart';
import '../../l10n/app_localizations.dart';
import '../../core/errors/user_error_message.dart';
import 'payments_provider.dart';

class PaymentsListScreen extends ConsumerStatefulWidget {
  const PaymentsListScreen({super.key});

  @override
  ConsumerState<PaymentsListScreen> createState() => _PaymentsListScreenState();
}

class _PaymentsListScreenState extends ConsumerState<PaymentsListScreen> {
  final _search = TextEditingController();
  String? _status;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final filters = PaymentFilters(status: _status, search: _search.text);
    final payments = ref.watch(adminPaymentsProvider(filters));
    return Scaffold(
      appBar: OxAppBar(title: t.paymentsTitle),
      body: RefreshIndicator(
        onRefresh: () async =>
            ref.refresh(adminPaymentsProvider(filters).future),
        child: payments.when(
          data: (items) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: OxInput(
                  label: t.search,
                  controller: _search,
                  hint: t.paymentsSearchHint,
                  prefixIcon: Icons.search,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: ['all', 'held', 'released', 'refunded']
                      .map(
                        (status) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            label: Text(status),
                            selected: (status == 'all' && _status == null) ||
                                _status == status,
                            onSelected: (_) => setState(() =>
                                _status = status == 'all' ? null : status),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              ...items.map(
                (p) => Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: OxCard(
                    child: Row(
                      children: [
                        Icon(
                          p.status == 'released'
                              ? Icons.check_circle_outline
                              : Icons.account_balance_wallet_outlined,
                          color: p.status == 'released'
                              ? AppColors.accent
                              : AppColors.warning,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.projectTitle ?? t.untitledProject,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${p.status} - \$${p.amount.toStringAsFixed(2)}',
                                style: const TextStyle(
                                    color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child:
                Text(UserErrorMessage.from(e, Localizations.localeOf(context))),
          ),
        ),
      ),
    );
  }
}
