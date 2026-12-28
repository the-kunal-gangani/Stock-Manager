import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../core/widgets/auth_widgets.dart' show showAuthError;
import '../core/widgets/market_art.dart' show Sparkline;
import '../models/stock.dart';
import '../repositories/stock_repository.dart';
import '../services/auth_service.dart';
import 'splash_screen.dart';

BoxDecoration _raised({Color? border, double depth = 5}) => BoxDecoration(
  color: SplashColors.glow,
  border: Border.all(color: border ?? Colors.white10),
  borderRadius: BorderRadius.circular(18),
  boxShadow: [
    BoxShadow(
      color: Color.lerp(SplashColors.glow, Colors.black, 0.55)!,
      offset: Offset(0, depth),
    ),
  ],
);

const _muted = TextStyle(color: Colors.white60, fontSize: 12);

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.stockRepository = const MockStockRepository(),
  });

  final StockRepository stockRepository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  int _selectedTab = 0;
  String _query = '';
  late final Timer _marketClock;

  static const _tabs = [
    ('Markets', Icons.show_chart_rounded),
    ('Watchlist', Icons.bookmark_border_rounded),
    ('Portfolio', Icons.pie_chart_outline_rounded),
    ('Search', Icons.search_rounded),
    ('Profile', Icons.person_outline_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _marketClock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _marketClock.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _signOut() async {
    try {
      await const AuthService().signOut();
    } catch (error) {
      if (mounted) showAuthError(context, error);
    }
  }

  DateTime get _indiaTime =>
      DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));

  bool get _isMarketOpen {
    final now = _indiaTime;
    final weekday =
        now.weekday >= DateTime.monday && now.weekday <= DateTime.friday;
    final minutes = now.hour * 60 + now.minute;
    return weekday && minutes >= 555 && minutes <= 930;
  }

  List<Stock> get _filteredStocks {
    final query = _query.trim().toLowerCase();
    final stocks = widget.stockRepository.getStocks();
    if (query.isEmpty) return stocks;
    return stocks
        .where(
          (stock) =>
              stock.symbol.toLowerCase().contains(query) ||
              stock.company.toLowerCase().contains(query),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: SplashColors.base,
        body: SafeArea(
          child: _selectedTab == 0 || _selectedTab == 3
              ? _buildMarkets()
              : _buildTabPlaceholder(),
        ),
        bottomNavigationBar: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          backgroundColor: SplashColors.glow,
          selectedItemColor: SplashColors.accent,
          unselectedItemColor: Colors.white54,
          currentIndex: _selectedTab,
          onTap: (index) {
            setState(() {
              _selectedTab = index;
              if (index == 3) {
                _searchController.selection = TextSelection.collapsed(
                  offset: _searchController.text.length,
                );
              }
            });
          },
          items: [
            for (final (label, icon) in _tabs)
              BottomNavigationBarItem(icon: Icon(icon), label: label),
          ],
        ),
      ),
    );
  }

  Widget _buildMarkets() {
    final currency = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );
    final time = DateFormat('h:mm a').format(_indiaTime);
    final stocks = _filteredStocks;
    final open = _isMarketOpen;
    final status = open ? SplashColors.up : Colors.white60;

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 13, 20, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Stock Master',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const Text('🇮🇳 India', style: _muted),
                    IconButton(
                      onPressed: () {},
                      tooltip: 'Notifications',
                      color: SplashColors.accent,
                      icon: const Icon(Icons.notifications_none_rounded),
                    ),
                    IconButton(
                      onPressed: _signOut,
                      tooltip: 'Sign out',
                      color: Colors.white60,
                      icon: const Icon(Icons.logout_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.circle, size: 9, color: status),
                    const SizedBox(width: 8),
                    Text(
                      open ? 'Market Open' : 'Market Closed',
                      style: TextStyle(
                        color: status,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Text('$time IST', style: _muted),
                  ],
                ),
                const SizedBox(height: 4),
                const Text('Mon–Fri, 9:15 AM–3:30 PM IST', style: _muted),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: _IndexCard(
                        title: 'NIFTY 50',
                        value: currency.format(22493.55),
                        change: '+0.68%',
                        angle: 0.16,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _IndexCard(
                        title: 'SENSEX',
                        value: currency.format(74005.94),
                        change: '+0.54%',
                        angle: -0.16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Market Movers',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text('${stocks.length} stocks', style: _muted),
                  ],
                ),
                const SizedBox(height: 13),
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  style: const TextStyle(color: Colors.white),
                  cursorColor: SplashColors.accent,
                  decoration: InputDecoration(
                    hintText: 'Search stocks or companies',
                    hintStyle: const TextStyle(color: Colors.white54),
                    filled: true,
                    fillColor: SplashColors.glow,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: SplashColors.accent,
                    ),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            color: Colors.white60,
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
        if (stocks.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: Text('No stocks found', style: _muted)),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => _StockCard(
                  stock: stocks[index],
                  formattedPrice: currency.format(stocks[index].price),
                ),
                childCount: stocks.length,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTabPlaceholder() {
    final (label, icon) = _tabs[_selectedTab];
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: _raised(depth: 8),
            child: Icon(icon, color: SplashColors.accent, size: 40),
          ),
          const SizedBox(height: 24),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text('This section is coming soon.', style: _muted),
        ],
      ),
    );
  }
}

class _IndexCard extends StatelessWidget {
  const _IndexCard({
    required this.title,
    required this.value,
    required this.change,
    required this.angle,
  });

  final String title;
  final String value;
  final String change;
  final double angle;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: angle * 7, end: angle),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, turn, child) => Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.002)
          ..rotateY(turn),
        child: child,
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: _raised(
          border: SplashColors.accent.withValues(alpha: 0.4),
          depth: 8,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: _muted),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$change today',
              style: const TextStyle(color: SplashColors.up, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _StockCard extends StatelessWidget {
  const _StockCard({required this.stock, required this.formattedPrice});

  final Stock stock;
  final String formattedPrice;

  @override
  Widget build(BuildContext context) {
    final color = stock.isPositive ? SplashColors.up : SplashColors.down;
    final sign = stock.change >= 0 ? '+' : '';
    final percentSign = stock.changePercent >= 0 ? '+' : '';
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 5),
      padding: const EdgeInsets.all(14),
      decoration: _raised(),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stock.symbol,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  stock.company,
                  overflow: TextOverflow.ellipsis,
                  style: _muted,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Sparkline(values: stock.sparkline, color: color),
          const SizedBox(width: 8),
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formattedPrice,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$sign${stock.change.toStringAsFixed(2)}  '
                  '($percentSign${stock.changePercent.toStringAsFixed(2)}%)',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: color, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
