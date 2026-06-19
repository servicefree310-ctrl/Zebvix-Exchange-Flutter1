import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:animate_do/animate_do.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/zeb_card.dart';
import '../../../../core/widgets/price_change_badge.dart';
import '../../../../core/utils/formatters.dart';
import '../providers/home_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _balanceVisible = true;

  @override
  Widget build(BuildContext context) {
    final homeState = ref.watch(homeProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        backgroundColor: AppColors.surface,
        onRefresh: () => ref.refresh(homeProvider.future),
        child: CustomScrollView(
          slivers: [
            _buildAppBar(),
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _buildPortfolioCard(homeState),
                  const SizedBox(height: 16),
                  _buildQuickActions(),
                  const SizedBox(height: 24),
                  _buildSectionHeader('Market Overview', onSeeAll: () => context.go('/markets')),
                  const SizedBox(height: 12),
                  _buildMarketTickers(homeState),
                  const SizedBox(height: 24),
                  _buildSectionHeader('Top Gainers', onSeeAll: () => context.go('/markets')),
                  const SizedBox(height: 12),
                  _buildGainersList(homeState),
                  const SizedBox(height: 24),
                  _buildSectionHeader('Recent Transactions', onSeeAll: () => context.go('/wallet')),
                  const SizedBox(height: 12),
                  _buildRecentTransactions(homeState),
                  const SizedBox(height: 100),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  SliverAppBar _buildAppBar() {
    return SliverAppBar(
      floating: true,
      backgroundColor: AppColors.background,
      elevation: 0,
      title: Row(
        children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(8)),
            child: Center(child: Text('Z', style: AppTextStyles.h5.copyWith(color: AppColors.textDark))),
          ),
          const SizedBox(width: 8),
          Text('Zebvix', style: AppTextStyles.h4),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.search_rounded, color: AppColors.textPrimary),
          onPressed: () => context.push('/markets'),
        ),
        IconButton(
          icon: Stack(
            children: [
              const Icon(Icons.notifications_outlined, color: AppColors.textPrimary),
              Positioned(
                right: 0, top: 0,
                child: Container(
                  width: 8, height: 8,
                  decoration: const BoxDecoration(color: AppColors.error, shape: BoxShape.circle),
                ),
              ),
            ],
          ),
          onPressed: () => context.push('/notifications'),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildPortfolioCard(AsyncValue homeState) {
    return FadeInDown(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1A2035), Color(0xFF1E2329)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.borderColor, width: 0.5),
          boxShadow: [
            BoxShadow(color: AppColors.primary.withOpacity(0.05), blurRadius: 30, spreadRadius: 5),
          ],
        ),
        child: homeState.when(
          loading: () => _buildPortfolioSkeleton(),
          error: (_, __) => _buildPortfolioError(),
          data: (data) => _buildPortfolioData(data),
        ),
      ),
    );
  }

  Widget _buildPortfolioData(Map<String, dynamic> data) {
    final totalBalance = (data['totalBalance'] as num?)?.toDouble() ?? 0;
    final pnl = (data['todayPnl'] as num?)?.toDouble() ?? 0;
    final pnlPercent = (data['todayPnlPercent'] as num?)?.toDouble() ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Total Portfolio', style: AppTextStyles.caption),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => setState(() => _balanceVisible = !_balanceVisible),
              child: Icon(
                _balanceVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                color: AppColors.textSecondary, size: 16,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _balanceVisible
            ? Text('\$${Formatters.compact(totalBalance)}', style: AppTextStyles.price)
            : Text('••••••••', style: AppTextStyles.price),
        const SizedBox(height: 8),
        Row(
          children: [
            const Text('Today\'s PNL: ', style: AppTextStyles.caption),
            PriceChangeBadge(change: pnlPercent, showBg: true),
            const SizedBox(width: 8),
            Text(
              _balanceVisible ? '\$${Formatters.price(pnl.abs())}' : '••••',
              style: AppTextStyles.caption.copyWith(
                color: pnl >= 0 ? AppColors.bullish : AppColors.bearish,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            _WalletChip(label: 'Spot', amount: (data['spotBalance'] as num?)?.toDouble() ?? 0, visible: _balanceVisible),
            const SizedBox(width: 12),
            _WalletChip(label: 'Futures', amount: (data['futuresBalance'] as num?)?.toDouble() ?? 0, visible: _balanceVisible),
            const SizedBox(width: 12),
            _WalletChip(label: 'Earn', amount: (data['earnBalance'] as num?)?.toDouble() ?? 0, visible: _balanceVisible),
          ],
        ),
      ],
    );
  }

  Widget _buildPortfolioSkeleton() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(height: 12, width: 100, color: AppColors.surfaceLight,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(4))),
        const SizedBox(height: 12),
        Container(height: 36, width: 200, color: AppColors.surfaceLight,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(6))),
        const SizedBox(height: 16),
        Row(children: List.generate(3, (_) => Expanded(
          child: Container(
            height: 40, margin: const EdgeInsets.only(right: 8),
            color: AppColors.surfaceLight,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
          ),
        ))),
      ],
    );
  }

  Widget _buildPortfolioError() {
    return const Center(child: Text('Failed to load portfolio', style: AppTextStyles.caption));
  }

  Widget _buildQuickActions() {
    final actions = [
      _QuickAction(icon: Icons.arrow_downward_rounded, label: 'Deposit', color: AppColors.bullish,
          onTap: () => context.push('/deposit')),
      _QuickAction(icon: Icons.arrow_upward_rounded, label: 'Withdraw', color: AppColors.bearish,
          onTap: () => context.push('/withdraw')),
      _QuickAction(icon: Icons.swap_horiz_rounded, label: 'Transfer', color: AppColors.info,
          onTap: () => context.push('/transfer')),
      _QuickAction(icon: Icons.add_shopping_cart_rounded, label: 'Buy', color: AppColors.primary,
          onTap: () => context.push('/spot/BTCUSDT')),
      _QuickAction(icon: Icons.currency_exchange_rounded, label: 'Convert', color: AppColors.warning,
          onTap: () => context.push('/convert')),
      _QuickAction(icon: Icons.people_alt_rounded, label: 'P2P', color: const Color(0xFF9B59B6),
          onTap: () => context.push('/p2p')),
    ];

    return FadeInUp(
      delay: const Duration(milliseconds: 200),
      child: GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 8,
        childAspectRatio: 0.9,
        children: [
          ...actions.take(4),
          ...actions.skip(4),
          _QuickAction(icon: Icons.auto_graph_rounded, label: 'AI Trade', color: const Color(0xFF1DA2B4),
              onTap: () => context.push('/ai-trading')),
          _QuickAction(icon: Icons.card_giftcard_rounded, label: 'Rewards', color: const Color(0xFFFF6B6B),
              onTap: () => context.push('/rewards')),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, {VoidCallback? onSeeAll}) {
    return Row(
      children: [
        Text(title, style: AppTextStyles.h5),
        const Spacer(),
        if (onSeeAll != null)
          GestureDetector(
            onTap: onSeeAll,
            child: Text('See all', style: AppTextStyles.caption.copyWith(color: AppColors.primary)),
          ),
      ],
    );
  }

  Widget _buildMarketTickers(AsyncValue homeState) {
    return homeState.when(
      loading: () => SizedBox(
        height: 100,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: 4,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, __) => Container(
            width: 130, height: 90,
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
      error: (_, __) => const SizedBox(),
      data: (data) {
        final tickers = (data['tickers'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        return SizedBox(
          height: 100,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: tickers.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (ctx, i) => _TickerCard(ticker: tickers[i]),
          ),
        );
      },
    );
  }

  Widget _buildGainersList(AsyncValue homeState) {
    return homeState.when(
      loading: () => const SizedBox(height: 200, child: Center(child: CircularProgressIndicator(color: AppColors.primary))),
      error: (_, __) => const SizedBox(),
      data: (data) {
        final gainers = (data['gainers'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        return Column(
          children: gainers.take(5).map((coin) => _CoinListItem(
            coin: coin,
            onTap: () => context.push('/coin/${coin['symbol']}'),
          )).toList(),
        );
      },
    );
  }

  Widget _buildRecentTransactions(AsyncValue homeState) {
    return homeState.when(
      loading: () => const SizedBox(height: 150, child: Center(child: CircularProgressIndicator(color: AppColors.primary))),
      error: (_, __) => const SizedBox(),
      data: (data) {
        final txs = (data['recentTransactions'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        if (txs.isEmpty) return Center(child: Text('No recent transactions', style: AppTextStyles.caption));
        return Column(
          children: txs.take(5).map((tx) => _TransactionItem(tx: tx)).toList(),
        );
      },
    );
  }
}

class _WalletChip extends StatelessWidget {
  final String label;
  final double amount;
  final bool visible;
  const _WalletChip({required this.label, required this.amount, required this.visible});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight.withOpacity(0.6),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTextStyles.micro),
            const SizedBox(height: 2),
            Text(
              visible ? '\$${Formatters.compact(amount)}' : '••••',
              style: AppTextStyles.captionSemiBold.copyWith(color: AppColors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickAction({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52, height: 52,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color.withOpacity(0.2)),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 6),
          Text(label, style: AppTextStyles.micro.copyWith(color: AppColors.textSecondary), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _TickerCard extends StatelessWidget {
  final Map<String, dynamic> ticker;
  const _TickerCard({required this.ticker});

  @override
  Widget build(BuildContext context) {
    final change = (ticker['changePercent'] as num?)?.toDouble() ?? 0;
    final isUp = change >= 0;
    return GestureDetector(
      onTap: () => context.push('/coin/${ticker['symbol']}'),
      child: Container(
        width: 130, height: 90,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderColor, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(ticker['symbol']?.toString() ?? '', style: AppTextStyles.captionSemiBold),
            Text('\$${Formatters.price((ticker['price'] as num?)?.toDouble() ?? 0)}',
                style: AppTextStyles.bodySemiBold),
            PriceChangeBadge(change: change, showBg: false),
          ],
        ),
      ),
    );
  }
}

class _CoinListItem extends StatelessWidget {
  final Map<String, dynamic> coin;
  final VoidCallback onTap;
  const _CoinListItem({required this.coin, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final change = (coin['changePercent'] as num?)?.toDouble() ?? 0;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        margin: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borderColor, width: 0.5),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.surfaceLight,
              child: Text(coin['symbol']?.toString().substring(0, 1) ?? '?',
                  style: AppTextStyles.caption.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(coin['symbol']?.toString() ?? '', style: AppTextStyles.bodySemiBold),
                  Text(coin['name']?.toString() ?? '', style: AppTextStyles.micro),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('\$${Formatters.price((coin['price'] as num?)?.toDouble() ?? 0)}',
                    style: AppTextStyles.bodySemiBold),
                PriceChangeBadge(change: change),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionItem extends StatelessWidget {
  final Map<String, dynamic> tx;
  const _TransactionItem({required this.tx});

  @override
  Widget build(BuildContext context) {
    final type = tx['type']?.toString() ?? 'Transfer';
    final isDebit = type.toLowerCase().contains('withdraw') || type.toLowerCase().contains('sell');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderColor, width: 0.5),
      ),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: (isDebit ? AppColors.bearish : AppColors.bullish).withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isDebit ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
              color: isDebit ? AppColors.bearish : AppColors.bullish,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(type, style: AppTextStyles.bodySemiBold),
                Text(Formatters.relativeTime(DateTime.tryParse(tx['createdAt']?.toString() ?? '') ?? DateTime.now()),
                    style: AppTextStyles.micro),
              ],
            ),
          ),
          Text(
            '${isDebit ? '-' : '+'}\$${Formatters.price((tx['amount'] as num?)?.toDouble() ?? 0)}',
            style: AppTextStyles.bodySemiBold.copyWith(
              color: isDebit ? AppColors.bearish : AppColors.bullish,
            ),
          ),
        ],
      ),
    );
  }
}
