import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:animate_do/animate_do.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

// ═══════════════════════════════════════════════════════════
//  MainShell — premium floating dock navigation
// ═══════════════════════════════════════════════════════════
class MainShell extends ConsumerStatefulWidget {
  final Widget child;
  const MainShell({super.key, required this.child});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with TickerProviderStateMixin {
  int _currentIndex = 0;
  late AnimationController _tradeCtrl;
  late Animation<double> _tradeScale;
  bool _tradeExpanded = false;

  final _routes = ['/home', '/markets', '/wallet', '/earn', '/profile'];

  final _navItems = [
    _NavData(icon: Icons.home_outlined,     activeIcon: Icons.home_rounded,      label: 'Home'),
    _NavData(icon: Icons.bar_chart_outlined, activeIcon: Icons.bar_chart_rounded, label: 'Markets'),
    _NavData(icon: null, activeIcon: null, label: ''),  // center trade button
    _NavData(icon: Icons.savings_outlined,  activeIcon: Icons.savings_rounded,   label: 'Earn'),
    _NavData(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'Profile'),
  ];

  @override
  void initState() {
    super.initState();
    _tradeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
    _tradeScale = Tween<double>(begin: 1.0, end: 0.9).animate(
      CurvedAnimation(parent: _tradeCtrl, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _tradeCtrl.dispose();
    super.dispose();
  }

  void _onTap(int index) {
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = index);
    context.go(_routes[index]);
  }

  void _onTradeTap() {
    HapticFeedback.mediumImpact();
    setState(() => _tradeExpanded = !_tradeExpanded);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      body: widget.child,
      bottomNavigationBar: _buildDock(),
    );
  }

  Widget _buildDock() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ── Trade quick actions overlay ──────────────────
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          child: _tradeExpanded ? _buildTradeMenu() : const SizedBox.shrink(),
        ),

        // ── Main floating dock ───────────────────────────
        Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.45),
                blurRadius: 32,
                offset: const Offset(0, 8),
                spreadRadius: -4,
              ),
              BoxShadow(
                color: AppColors.primary.withOpacity(0.08),
                blurRadius: 24,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF1E2329).withOpacity(0.92),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.08),
                    width: 1,
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildNavItem(0),
                        _buildNavItem(1),
                        _buildCenterTradeButton(),
                        _buildNavItem(3),
                        _buildNavItem(4),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNavItem(int index) {
    final item = _navItems[index];
    final isSelected = _currentIndex == index;
    if (item.icon == null) return const SizedBox(width: 64);

    return GestureDetector(
      onTap: () => _onTap(index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 60,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon with animated pill background
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                width: isSelected ? 48 : 36,
                height: 30,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary.withOpacity(0.18)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isSelected ? item.activeIcon : item.icon,
                  color: isSelected ? AppColors.primary : AppColors.textSecondary,
                  size: 22,
                ),
              ),
              const SizedBox(height: 4),
              // Label
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 250),
                style: AppTextStyles.micro.copyWith(
                  color: isSelected ? AppColors.primary : AppColors.textSecondary,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                  fontSize: isSelected ? 10.5 : 10,
                ),
                child: Text(item.label!),
              ),
              // Active dot
              const SizedBox(height: 2),
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: isSelected ? 4 : 0,
                height: isSelected ? 4 : 0,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCenterTradeButton() {
    return GestureDetector(
      onTap: _onTradeTap,
      child: AnimatedBuilder(
        animation: _tradeScale,
        builder: (_, child) => Transform.scale(
          scale: _tradeExpanded ? 0.92 : 1.0,
          child: child,
        ),
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFCD535), Color(0xFFE8B800)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(_tradeExpanded ? 0.7 : 0.4),
                blurRadius: _tradeExpanded ? 24 : 16,
                spreadRadius: _tradeExpanded ? 4 : 2,
              ),
            ],
          ),
          child: AnimatedRotation(
            duration: const Duration(milliseconds: 300),
            turns: _tradeExpanded ? 0.125 : 0,
            child: const Icon(
              Icons.add_rounded,
              color: Color(0xFF0B0E11),
              size: 28,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTradeMenu() {
    final actions = [
      _TradeAction(icon: Icons.swap_horiz_rounded, label: 'Spot\nTrade', color: AppColors.primary, route: '/spot/BTCUSDT'),
      _TradeAction(icon: Icons.trending_up_rounded, label: 'Futures', color: const Color(0xFF4A90E2), route: '/futures'),
      _TradeAction(icon: Icons.currency_exchange_rounded, label: 'Convert', color: AppColors.bullish, route: '/convert'),
      _TradeAction(icon: Icons.people_alt_rounded, label: 'P2P', color: const Color(0xFF9B59B6), route: '/p2p'),
    ];

    return FadeInUp(
      duration: const Duration(milliseconds: 250),
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1E2329).withOpacity(0.96),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 24),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Quick Trade', style: AppTextStyles.captionSemiBold.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: actions.map((action) {
                return GestureDetector(
                  onTap: () {
                    setState(() => _tradeExpanded = false);
                    context.push(action.route);
                  },
                  child: Column(
                    children: [
                      Container(
                        width: 52, height: 52,
                        decoration: BoxDecoration(
                          color: action.color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: action.color.withOpacity(0.25)),
                        ),
                        child: Icon(action.icon, color: action.color, size: 24),
                      ),
                      const SizedBox(height: 6),
                      Text(action.label, style: AppTextStyles.micro.copyWith(color: AppColors.textSecondary), textAlign: TextAlign.center),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavData {
  final IconData? icon;
  final IconData? activeIcon;
  final String? label;
  const _NavData({required this.icon, required this.activeIcon, required this.label});
}

class _TradeAction {
  final IconData icon;
  final String label;
  final Color color;
  final String route;
  const _TradeAction({required this.icon, required this.label, required this.color, required this.route});
}
