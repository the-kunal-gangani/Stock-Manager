import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../core/widgets/auth_widgets.dart' show showAuthError;
import '../core/widgets/market_art.dart' show Sparkline;
import '../models/holding.dart';
import '../models/stock.dart';
import '../repositories/stock_repository.dart';
import '../services/auth_service.dart';
import '../services/portfolio_service.dart';
import '../services/watchlist_service.dart';
import 'stock_detail_screen.dart';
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
  HomeScreen({
    super.key,
    StockRepository? stockRepository,
    this.watchlistService = const WatchlistService(),
    this.portfolioService = const PortfolioService(),
  }) : stockRepository = stockRepository ?? ApiStockRepository();

  final StockRepository stockRepository;
  final WatchlistService watchlistService;
  final PortfolioService portfolioService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  int _selectedTab = 0;
  String _query = '';
  late final Timer _marketClock;
  late final Timer _marketRefresh;
  bool _isRefreshingMarket = false;
  late final Stream<double> _portfolioBalance;
  late final Stream<List<Holding>> _portfolioHoldings;
  Stream<Set<String>>? _watchlistStream;

  Stream<Set<String>> get _watchSymbols =>
      _watchlistStream ??= widget.watchlistService.watchSymbols();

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
    _portfolioBalance = widget.portfolioService.watchBalance();
    _portfolioHoldings = widget.portfolioService.watchHoldings();
    unawaited(_refreshMarketData());
    _marketClock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
    _marketRefresh = Timer.periodic(const Duration(seconds: 15), (_) {
      unawaited(_refreshMarketData());
    });
  }

  @override
  void dispose() {
    _marketClock.cancel();
    _marketRefresh.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refreshMarketData() async {
    if (_isRefreshingMarket) return;
    _isRefreshingMarket = true;
    try {
      await widget.stockRepository.refresh();
    } catch (error) {
      debugPrint('Market data refresh failed: $error');
    } finally {
      _isRefreshingMarket = false;
      if (mounted) setState(() {});
    }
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

  MarketIndex _indexFor(String symbol) {
    for (final index in widget.stockRepository.getIndices()) {
      if (index.symbol.toUpperCase() == symbol) return index;
    }
    return symbol == 'NIFTY 50'
        ? const MarketIndex(
            symbol: 'NIFTY 50',
            value: 22493.55,
            changePercent: 0.68,
          )
        : const MarketIndex(
            symbol: 'SENSEX',
            value: 74005.94,
            changePercent: 0.54,
          );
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
              : _selectedTab == 1
              ? _buildWatchlist()
              : _selectedTab == 2
              ? _buildPortfolio()
              : _buildProfile(),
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
    final nifty = _indexFor('NIFTY 50');
    final sensex = _indexFor('SENSEX');

    return RefreshIndicator(
      onRefresh: _refreshMarketData,
      color: SplashColors.accent,
      backgroundColor: SplashColors.glow,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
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
                      const SizedBox(width: 10),
                      _FeedStatusPill(isLive: widget.stockRepository.isLive),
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
                          value: currency.format(nifty.value),
                          change: _formatPercent(nifty.changePercent),
                          changeColor: nifty.changePercent >= 0
                              ? SplashColors.up
                              : SplashColors.down,
                          angle: 0.16,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _IndexCard(
                          title: 'SENSEX',
                          value: currency.format(sensex.value),
                          change: _formatPercent(sensex.changePercent),
                          changeColor: sensex.changePercent >= 0
                              ? SplashColors.up
                              : SplashColors.down,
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
                    watchlistService: widget.watchlistService,
                    portfolioService: widget.portfolioService,
                    stockRepository: widget.stockRepository,
                  ),
                  childCount: stocks.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _formatPercent(double value) =>
      '${value >= 0 ? '+' : ''}${value.toStringAsFixed(2)}%';

  Widget _buildWatchlist() {
    return StreamBuilder<Set<String>>(
      stream: _watchSymbols,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Unable to load watchlist: ${snapshot.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: SplashColors.down),
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: SplashColors.accent),
          );
        }

        final savedSymbols = snapshot.data!;
        final stocks = widget.stockRepository
            .getStocks()
            .where((stock) => savedSymbols.contains(stock.symbol))
            .toList(growable: false);
        if (stocks.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(28),
              child: Text(
                'No stocks in your watchlist yet — tap the bookmark icon on any stock to save it',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
            ),
          );
        }

        final currency = NumberFormat.currency(
          locale: 'en_IN',
          symbol: '₹',
          decimalDigits: 2,
        );
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Watchlist',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Text('${stocks.length} saved', style: _muted),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _StockCard(
                    stock: stocks[index],
                    formattedPrice: currency.format(stocks[index].price),
                    watchlistService: widget.watchlistService,
                    portfolioService: widget.portfolioService,
                    stockRepository: widget.stockRepository,
                  ),
                  childCount: stocks.length,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPortfolio() {
    final currency = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );
    return StreamBuilder<double>(
      stream: _portfolioBalance,
      builder: (context, balanceSnapshot) => StreamBuilder<List<Holding>>(
        stream: _portfolioHoldings,
        builder: (context, holdingsSnapshot) {
          if (balanceSnapshot.hasError || holdingsSnapshot.hasError) {
            final error = balanceSnapshot.error ?? holdingsSnapshot.error;
            return _PortfolioMessage(
              message: 'Unable to load portfolio: $error',
            );
          }
          if (!balanceSnapshot.hasData || !holdingsSnapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: SplashColors.accent),
            );
          }

          final balance = balanceSnapshot.data!;
          final holdings = holdingsSnapshot.data!;
          final prices = {
            for (final stock in widget.stockRepository.getStocks())
              stock.symbol: stock,
          };
          final invested = holdings.fold<double>(
            0,
            (total, holding) => total + holding.quantity * holding.avgPrice,
          );
          final marketValue = holdings.fold<double>(0, (total, holding) {
            final price = prices[holding.symbol]?.price ?? holding.avgPrice;
            return total + holding.quantity * price;
          });
          final profitLoss = marketValue - invested;
          final profitPercent = invested == 0
              ? 0.0
              : profitLoss / invested * 100;
          final pnlColor = profitLoss >= 0
              ? SplashColors.up
              : SplashColors.down;

          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    'Portfolio',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: _raised(
                      border: SplashColors.accent.withValues(alpha: 0.35),
                      depth: 8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _PortfolioMetric(
                          label: 'Total Portfolio Value',
                          value: currency.format(marketValue + balance),
                          valueSize: 24,
                          valueColor: SplashColors.accent,
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: _PortfolioMetric(
                                label: 'Invested Amount',
                                value: currency.format(invested),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _PortfolioMetric(
                                label: 'Overall P&L',
                                value:
                                    '${profitLoss >= 0 ? '+' : '−'}${currency.format(profitLoss.abs())}\n'
                                    '(${profitPercent >= 0 ? '+' : ''}${profitPercent.toStringAsFixed(2)}%)',
                                valueColor: pnlColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 15),
                        _PortfolioMetric(
                          label: 'Available Cash',
                          value: currency.format(balance),
                          valueColor: SplashColors.up,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Holdings',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text('${holdings.length} positions', style: _muted),
                    ],
                  ),
                ),
              ),
              if (holdings.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: Text(
                        'No holdings yet. Buy a stock to start your paper portfolio.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final holding = holdings[index];
                      final stock =
                          prices[holding.symbol] ??
                          Stock(
                            symbol: holding.symbol,
                            company: holding.company,
                            price: holding.avgPrice,
                            change: 0,
                            changePercent: 0,
                            sparkline: const [],
                          );
                      return _HoldingCard(
                        holding: holding,
                        stock: stock,
                        currency: currency,
                        watchlistService: widget.watchlistService,
                        portfolioService: widget.portfolioService,
                        stockRepository: widget.stockRepository,
                      );
                    }, childCount: holdings.length),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildProfile() {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email ?? '';
    final displayName = user?.displayName?.trim().isNotEmpty == true
        ? user!.displayName!.trim()
        : email.split('@').first;
    final initials = displayName
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    final currency = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        const Text(
          'Profile',
          style: TextStyle(
            color: Colors.white,
            fontSize: 21,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: _raised(
            border: SplashColors.accent.withValues(alpha: 0.35),
            depth: 8,
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 27,
                backgroundColor: SplashColors.accent,
                child: Text(
                  initials.isEmpty ? '?' : initials,
                  style: const TextStyle(
                    color: SplashColors.base,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName.isEmpty ? 'Stock Master Trader' : displayName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      email.isEmpty ? 'No email address' : email,
                      style: _muted,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        StreamBuilder<double>(
          stream: _portfolioBalance,
          builder: (context, snapshot) => _ProfileStatusCard(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Paper Trading Balance',
            detail: snapshot.hasError
                ? 'Unable to load balance'
                : snapshot.hasData
                ? currency.format(snapshot.data!)
                : 'Loading balance…',
            detailColor: snapshot.hasError
                ? SplashColors.down
                : SplashColors.up,
          ),
        ),
        const SizedBox(height: 12),
        const _ProfileStatusCard(
          icon: Icons.schedule_rounded,
          title: 'Market Hours',
          detail: 'Mon–Fri, 9:15 AM–3:30 PM IST',
          detailColor: SplashColors.accent,
        ),
        const SizedBox(height: 12),
        _ProfileStatusCard(
          icon: Icons.show_chart_rounded,
          title: 'Data Source',
          detail: widget.stockRepository.isLive
              ? 'Angel One Live Feed'
              : 'NSE Mock Feed',
          detailColor: widget.stockRepository.isLive
              ? SplashColors.up
              : SplashColors.accent,
        ),
        const SizedBox(height: 22),
        SizedBox(
          height: 54,
          child: ElevatedButton.icon(
            onPressed: _signOut,
            icon: const Icon(Icons.logout_rounded),
            label: const Text(
              'Sign Out',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: SplashColors.down,
              foregroundColor: SplashColors.base,
              elevation: 7,
              shadowColor: SplashColors.down.withValues(alpha: 0.3),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _IndexCard extends StatelessWidget {
  const _IndexCard({
    required this.title,
    required this.value,
    required this.change,
    required this.changeColor,
    required this.angle,
  });

  final String title;
  final String value;
  final String change;
  final Color changeColor;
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
              style: TextStyle(color: changeColor, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedStatusPill extends StatelessWidget {
  const _FeedStatusPill({required this.isLive});

  final bool isLive;

  @override
  Widget build(BuildContext context) {
    final color = isLive ? SplashColors.up : SplashColors.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: SplashColors.glow,
        border: Border.all(color: color.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Color.lerp(SplashColors.glow, Colors.black, 0.55)!,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 6, color: color),
          const SizedBox(width: 5),
          Text(
            isLive ? 'Live Feed' : 'Mock Fallback',
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _StockCard extends StatelessWidget {
  const _StockCard({
    required this.stock,
    required this.formattedPrice,
    required this.watchlistService,
    required this.portfolioService,
    required this.stockRepository,
  });

  final Stock stock;
  final String formattedPrice;
  final WatchlistService watchlistService;
  final PortfolioService portfolioService;
  final StockRepository stockRepository;

  @override
  Widget build(BuildContext context) {
    final color = stock.isPositive ? SplashColors.up : SplashColors.down;
    final sign = stock.change >= 0 ? '+' : '';
    final percentSign = stock.changePercent >= 0 ? '+' : '';
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 5),
      child: Ink(
        decoration: _raised(),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => StockDetailScreen(
                stock: stock,
                watchlistService: watchlistService,
                portfolioService: portfolioService,
                stockRepository: stockRepository,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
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
          ),
        ),
      ),
    );
  }
}

class _PortfolioMetric extends StatelessWidget {
  const _PortfolioMetric({
    required this.label,
    required this.value,
    this.valueColor = Colors.white,
    this.valueSize = 14,
  });

  final String label;
  final String value;
  final Color valueColor;
  final double valueSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _muted),
        const SizedBox(height: 5),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: valueSize,
            fontWeight: FontWeight.w900,
            height: 1.25,
          ),
        ),
      ],
    );
  }
}

class _HoldingCard extends StatelessWidget {
  const _HoldingCard({
    required this.holding,
    required this.stock,
    required this.currency,
    required this.watchlistService,
    required this.portfolioService,
    required this.stockRepository,
  });

  final Holding holding;
  final Stock stock;
  final NumberFormat currency;
  final WatchlistService watchlistService;
  final PortfolioService portfolioService;
  final StockRepository stockRepository;

  @override
  Widget build(BuildContext context) {
    final currentValue = holding.quantity * stock.price;
    final invested = holding.quantity * holding.avgPrice;
    final profitLoss = currentValue - invested;
    final pnlColor = profitLoss >= 0 ? SplashColors.up : SplashColors.down;
    return Padding(
      padding: const EdgeInsets.only(top: 7, bottom: 6),
      child: Ink(
        decoration: _raised(),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => StockDetailScreen(
                stock: stock,
                watchlistService: watchlistService,
                portfolioService: portfolioService,
                stockRepository: stockRepository,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        holding.symbol,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${holding.quantity} × ${currency.format(holding.avgPrice)}',
                        style: _muted,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${profitLoss >= 0 ? '+' : '−'}${currency.format(profitLoss.abs())} P&L',
                        style: TextStyle(
                          color: pnlColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      currency.format(currentValue),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text('Current value', style: _muted),
                  ],
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded, color: Colors.white54),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileStatusCard extends StatelessWidget {
  const _ProfileStatusCard({
    required this.icon,
    required this.title,
    required this.detail,
    required this.detailColor,
  });

  final IconData icon;
  final String title;
  final String detail;
  final Color detailColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _raised(),
      child: Row(
        children: [
          Icon(icon, color: SplashColors.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  style: TextStyle(
                    color: detailColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PortfolioMessage extends StatelessWidget {
  const _PortfolioMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: SplashColors.down),
        ),
      ),
    );
  }
}
