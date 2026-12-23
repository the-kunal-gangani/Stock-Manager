import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/theme/app_theme.dart';
import '../core/widgets/market_art.dart';
import '../models/stock.dart';
import '../repositories/stock_repository.dart';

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

  static const _tabs = [
    ('Markets', Icons.show_chart_rounded),
    ('Watchlist', Icons.bookmark_border_rounded),
    ('Portfolio', Icons.pie_chart_outline_rounded),
    ('Search', Icons.search_rounded),
    ('Profile', Icons.person_outline_rounded),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
    return Scaffold(
      body: SafeArea(
        child: _selectedTab == 0 || _selectedTab == 3
            ? _buildMarkets()
            : _buildTabPlaceholder(),
      ),
      bottomNavigationBar: BottomNavigationBar(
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
    );
  }

  Widget _buildMarkets() {
    final currency = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );
    final time = DateFormat('h:mm a').format(_indiaTime);
    final visibleStocks = _filteredStocks;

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
                          color: AppColors.text,
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        children: [
                          Text('🇮🇳', style: TextStyle(fontSize: 13)),
                          SizedBox(width: 5),
                          Text(
                            'India',
                            style: TextStyle(
                              color: AppColors.text,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () {},
                      tooltip: 'Notifications',
                      icon: const Icon(
                        Icons.notifications_none_rounded,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _MarketStatusPill(isOpen: _isMarketOpen, time: time),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _IndexCard(
                        title: 'NIFTY 50',
                        value: currency.format(22493.55),
                        change: '+0.68%',
                        isPositive: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _IndexCard(
                        title: 'SENSEX',
                        value: currency.format(74005.94),
                        change: '+0.54%',
                        isPositive: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Market Movers',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${visibleStocks.length} stocks',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  style: const TextStyle(color: AppColors.text),
                  decoration: InputDecoration(
                    hintText: 'Search stocks or companies',
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.muted,
                    ),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(
                              Icons.close_rounded,
                              color: AppColors.muted,
                            ),
                          ),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
        if (visibleStocks.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Text(
                'No stocks found',
                style: TextStyle(color: AppColors.muted),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => _StockCard(
                  stock: visibleStocks[index],
                  formattedPrice: currency.format(visibleStocks[index].price),
                ),
                childCount: visibleStocks.length,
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
          Icon(icon, color: AppColors.accent, size: 38),
          const SizedBox(height: 14),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'This section is coming soon.',
            style: TextStyle(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _MarketStatusPill extends StatelessWidget {
  const _MarketStatusPill({required this.isOpen, required this.time});

  final bool isOpen;
  final String time;

  @override
  Widget build(BuildContext context) {
    final color = isOpen ? AppColors.accent : AppColors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            isOpen ? 'Market Open' : 'Market Closed',
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 7),
          Text(
            '·  $time IST',
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const Spacer(),
          const Text(
            'Mon–Fri  9:15–3:30',
            style: TextStyle(color: AppColors.muted, fontSize: 11),
          ),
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
    required this.isPositive,
  });

  final String title;
  final String value;
  final String change;
  final bool isPositive;

  @override
  Widget build(BuildContext context) {
    final color = isPositive ? AppColors.accent : AppColors.error;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text('$change today', style: TextStyle(color: color, fontSize: 12)),
        ],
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
    final color = stock.isPositive ? AppColors.accent : AppColors.error;
    final change = stock.change >= 0
        ? '+${stock.change.toStringAsFixed(2)}'
        : stock.change.toStringAsFixed(2);
    final percent = stock.changePercent >= 0
        ? '+${stock.changePercent.toStringAsFixed(2)}%'
        : '${stock.changePercent.toStringAsFixed(2)}%';
    return Container(
      margin: const EdgeInsets.only(top: 9),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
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
                    color: AppColors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  stock.company,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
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
                    color: AppColors.text,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$change  ($percent)',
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
