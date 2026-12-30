import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/holding.dart';
import '../models/stock.dart';
import '../services/portfolio_service.dart';
import '../services/watchlist_service.dart';
import '../repositories/stock_repository.dart';
import 'splash_screen.dart';

class StockDetailScreen extends StatefulWidget {
  StockDetailScreen({
    required this.stock,
    this.watchlistService = const WatchlistService(),
    this.portfolioService = const PortfolioService(),
    StockRepository? stockRepository,
    super.key,
  }) : stockRepository = stockRepository ?? ApiStockRepository();

  final Stock stock;
  final WatchlistService watchlistService;
  final PortfolioService portfolioService;
  final StockRepository stockRepository;

  @override
  State<StockDetailScreen> createState() => _StockDetailScreenState();
}

class _StockDetailScreenState extends State<StockDetailScreen> {
  static const _timeframes = ['1D', '1W', '1M', '1Y', 'ALL'];

  String _selectedTimeframe = '1D';
  int? _scrubIndex;
  List<double>? _liveChartValues;
  late final Stream<Set<String>> _watchSymbols;

  @override
  void initState() {
    super.initState();
    _watchSymbols = widget.watchlistService.watchSymbols();
  }

  NumberFormat get _currency =>
      NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

  List<double> get _chartValues =>
      _liveChartValues ?? _seriesFor(widget.stock, _selectedTimeframe);

  Future<void> _toggleBookmark(bool isCurrentlySaved) async {
    try {
      final isSaved = await widget.watchlistService.toggleStock(
        widget.stock,
        isCurrentlySaved: isCurrentlySaved,
      );
      if (!mounted) return;
      _showSnack(
        isSaved
            ? '${widget.stock.symbol} added to watchlist'
            : '${widget.stock.symbol} removed from watchlist',
      );
    } catch (error) {
      if (!mounted) return;
      _showSnack('Could not update watchlist: $error');
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openTradeSheet({required bool isBuy}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TradeOrderSheet(
        stock: widget.stock,
        service: widget.portfolioService,
        isBuy: isBuy,
      ),
    );
  }

  void _selectChartPoint(Offset position, double width) {
    final values = _chartValues;
    if (values.length < 2 || width <= 0) return;
    final fraction = (position.dx / width).clamp(0.0, 1.0);
    setState(() => _scrubIndex = (fraction * (values.length - 1)).round());
  }

  Future<void> _selectTimeframe(String timeframe) async {
    setState(() {
      _selectedTimeframe = timeframe;
      _scrubIndex = null;
      _liveChartValues = null;
    });

    try {
      final values = await widget.stockRepository.getCandles(
        widget.stock.symbol,
        timeframe,
      );
      if (!mounted || _selectedTimeframe != timeframe) return;
      setState(() {
        _liveChartValues = values.length >= 2 ? values : null;
      });
    } catch (error) {
      debugPrint('Unable to load ${widget.stock.symbol} candles: $error');
    }
  }

  List<double> _seriesFor(Stock stock, String timeframe) {
    final source = stock.sparkline.isEmpty ? [0.0, 0.0] : stock.sparkline;
    final low = source.reduce(math.min);
    final high = source.reduce(math.max);
    final count = switch (timeframe) {
      '1D' => 12,
      '1W' => 18,
      '1M' => 24,
      '1Y' => 32,
      _ => 40,
    };
    final span = switch (timeframe) {
      '1D' => 0.012,
      '1W' => 0.025,
      '1M' => 0.05,
      '1Y' => 0.12,
      _ => 0.2,
    };

    final rawValues = List<double>.generate(count, (index) {
      final progress = index / (count - 1);
      final sourcePosition = progress * (source.length - 1);
      final lowerIndex = sourcePosition.floor();
      final upperIndex = math.min(lowerIndex + 1, source.length - 1);
      final point =
          source[lowerIndex] +
          (source[upperIndex] - source[lowerIndex]) *
              (sourcePosition - lowerIndex);
      final normalized = high == low ? 0.0 : (point - low) / (high - low) - 0.5;
      return stock.price + normalized * stock.price * span;
    });

    final endOffset = stock.price - rawValues.last;
    return rawValues
        .map((value) => math.max(0.01, value + endOffset))
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final stock = widget.stock;
    final currency = _currency;
    final changeColor = stock.isPositive ? SplashColors.up : SplashColors.down;
    final sign = stock.change >= 0 ? '+' : '−';
    final percentSign = stock.changePercent >= 0 ? '+' : '−';
    final changeAmount = '$sign${currency.format(stock.change.abs())}';
    final changePercent =
        '$percentSign${stock.changePercent.abs().toStringAsFixed(2)}%';
    final price = stock.price;
    final previousClose = math.max(0.01, price - stock.change);
    final open = math.max(0.01, previousClose + stock.change * 0.35);
    final high = math.max(price, open) + stock.change.abs() * 0.45;
    final low = math.max(
      0.01,
      math.min(price, open) - stock.change.abs() * 0.4,
    );
    final yearLow = price * 0.76;
    final yearHigh = price * 1.18;

    return Scaffold(
      backgroundColor: SplashColors.base,
      appBar: AppBar(
        backgroundColor: SplashColors.base,
        leading: const BackButton(color: Colors.white),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              stock.symbol,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              stock.company,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
          ],
        ),
        actions: [
          StreamBuilder<Set<String>>(
            stream: _watchSymbols,
            builder: (context, snapshot) {
              final isSaved = snapshot.data?.contains(stock.symbol) ?? false;
              return IconButton(
                onPressed: snapshot.hasError
                    ? null
                    : () => _toggleBookmark(isSaved),
                tooltip: snapshot.hasError
                    ? 'Watchlist unavailable'
                    : isSaved
                    ? 'Remove from watchlist'
                    : 'Add to watchlist',
                color: SplashColors.accent,
                icon: Icon(
                  isSaved ? Icons.bookmark_rounded : Icons.bookmark_border,
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _PriceHero(
                price: currency.format(price),
                changeAmount: changeAmount,
                changePercent: changePercent,
                changeColor: changeColor,
                isPositive: stock.isPositive,
              ),
              const SizedBox(height: 18),
              _ChartCard(
                timeframe: _selectedTimeframe,
                timeframes: _timeframes,
                values: _chartValues,
                selectedIndex: _scrubIndex,
                currency: currency,
                isPositive: stock.isPositive,
                onTimeframeSelected: _selectTimeframe,
                onScrub: _selectChartPoint,
              ),
              const SizedBox(height: 20),
              const Text(
                'Key Stats',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.85,
                children: [
                  _StatCard(label: 'Open', value: currency.format(open)),
                  _StatCard(label: 'High', value: currency.format(high)),
                  _StatCard(label: 'Low', value: currency.format(low)),
                  _StatCard(
                    label: 'Prev. Close',
                    value: currency.format(previousClose),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _YearRangeCard(
                low: yearLow,
                high: yearHigh,
                current: price,
                currency: currency,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _TradeBar(
        onBuy: () => _openTradeSheet(isBuy: true),
        onSell: () => _openTradeSheet(isBuy: false),
      ),
    );
  }
}

class _PriceHero extends StatelessWidget {
  const _PriceHero({
    required this.price,
    required this.changeAmount,
    required this.changePercent,
    required this.changeColor,
    required this.isPositive,
  });

  final String price;
  final String changeAmount;
  final String changePercent;
  final Color changeColor;
  final bool isPositive;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1.1, end: 0.08),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutBack,
      builder: (context, angle, child) => Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0015)
          ..rotateX(angle),
        child: child,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(SplashColors.glow, changeColor, 0.3)!,
              SplashColors.glow,
            ],
          ),
          border: Border.all(color: changeColor.withValues(alpha: 0.5)),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: Color.lerp(changeColor, Colors.black, 0.6)!,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                price,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  isPositive
                      ? Icons.trending_up_rounded
                      : Icons.trending_down_rounded,
                  color: changeColor,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '$changeAmount  ($changePercent)',
                    style: TextStyle(
                      color: changeColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Text(
                  'NSE market data',
                  style: TextStyle(color: Colors.white60, fontSize: 11),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.timeframe,
    required this.timeframes,
    required this.values,
    required this.selectedIndex,
    required this.currency,
    required this.isPositive,
    required this.onTimeframeSelected,
    required this.onScrub,
  });

  final String timeframe;
  final List<String> timeframes;
  final List<double> values;
  final int? selectedIndex;
  final NumberFormat currency;
  final bool isPositive;
  final ValueChanged<String> onTimeframeSelected;
  final void Function(Offset position, double width) onScrub;

  @override
  Widget build(BuildContext context) {
    final lineColor = isPositive ? SplashColors.up : SplashColors.down;

    return Container(
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 12),
      decoration: _raisedCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Price Chart',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                selectedIndex == null
                    ? 'Touch chart to inspect'
                    : currency.format(values[selectedIndex!]),
                style: TextStyle(
                  color: selectedIndex == null ? Colors.white54 : lineColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            children: [
              for (final option in timeframes)
                ChoiceChip(
                  label: Text(option),
                  selected: timeframe == option,
                  onSelected: (_) => onTimeframeSelected(option),
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    color: timeframe == option
                        ? SplashColors.base
                        : Colors.white60,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                  backgroundColor: SplashColors.base,
                  selectedColor: SplashColors.accent,
                  side: BorderSide(
                    color: timeframe == option
                        ? SplashColors.accent
                        : Colors.white12,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) =>
                    onScrub(details.localPosition, constraints.maxWidth),
                onPanDown: (details) =>
                    onScrub(details.localPosition, constraints.maxWidth),
                onPanUpdate: (details) =>
                    onScrub(details.localPosition, constraints.maxWidth),
                child: SizedBox(
                  height: 170,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _PriceChartPainter(
                      values: values,
                      color: lineColor,
                      selectedIndex: selectedIndex,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PriceChartPainter extends CustomPainter {
  const _PriceChartPainter({
    required this.values,
    required this.color,
    required this.selectedIndex,
  });

  final List<double> values;
  final Color color;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || size.isEmpty) return;
    const topInset = 12.0;
    const bottomInset = 12.0;
    final chartHeight = size.height - topInset - bottomInset;
    final minimum = values.reduce(math.min);
    final maximum = values.reduce(math.max);
    final range = maximum - minimum;

    double yFor(double value) {
      final normalized = range == 0 ? 0.5 : (value - minimum) / range;
      return topInset + (1 - normalized) * chartHeight;
    }

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 1;
    for (var row = 0; row < 4; row++) {
      final y = topInset + chartHeight * row / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final line = Path();
    for (var index = 0; index < values.length; index++) {
      final point = Offset(
        size.width * index / (values.length - 1),
        yFor(values[index]),
      );
      if (index == 0) {
        line.moveTo(point.dx, point.dy);
      } else {
        line.lineTo(point.dx, point.dy);
      }
    }

    final area = Path.from(line)
      ..lineTo(size.width, size.height - bottomInset)
      ..lineTo(0, size.height - bottomInset)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.28),
            color.withValues(alpha: 0.01),
          ],
        ).createShader(Offset.zero & size),
    );
    for (var depth = 8; depth > 0; depth--) {
      canvas.drawPath(
        line.shift(Offset(depth * 0.6, depth.toDouble())),
        Paint()
          ..color = Color.lerp(color, Colors.black, 0.55)!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final selected = selectedIndex;
    if (selected == null || selected < 0 || selected >= values.length) return;
    final point = Offset(
      size.width * selected / (values.length - 1),
      yFor(values[selected]),
    );
    canvas.drawLine(
      Offset(point.dx, topInset),
      Offset(point.dx, size.height - bottomInset),
      Paint()
        ..color = color.withValues(alpha: 0.45)
        ..strokeWidth = 1,
    );
    canvas.drawCircle(point, 7, Paint()..color = color.withValues(alpha: 0.22));
    canvas.drawCircle(point, 4, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _PriceChartPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.color != color ||
      oldDelegate.selectedIndex != selectedIndex;
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _raisedCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),
          const SizedBox(height: 7),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _YearRangeCard extends StatelessWidget {
  const _YearRangeCard({
    required this.low,
    required this.high,
    required this.current,
    required this.currency,
  });

  final double low;
  final double high;
  final double current;
  final NumberFormat currency;

  @override
  Widget build(BuildContext context) {
    final progress = high == low
        ? 0.5
        : ((current - low) / (high - low)).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _raisedCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '52W Range · Mock',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 15),
          LayoutBuilder(
            builder: (context, constraints) => Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: 5,
                  width: constraints.maxWidth,
                  decoration: BoxDecoration(
                    color: Colors.white12,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Container(
                  height: 5,
                  width: constraints.maxWidth * progress,
                  decoration: BoxDecoration(
                    color: SplashColors.accent,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Positioned(
                  left: (constraints.maxWidth * progress - 6).clamp(
                    0.0,
                    constraints.maxWidth - 12,
                  ),
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: SplashColors.accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: SplashColors.glow, width: 2),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _RangeValue(
                  label: '52W Low',
                  value: currency.format(low),
                ),
              ),
              Expanded(
                child: _RangeValue(
                  label: '52W High',
                  value: currency.format(high),
                  alignEnd: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RangeValue extends StatelessWidget {
  const _RangeValue({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 10),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _TradeBar extends StatelessWidget {
  const _TradeBar({required this.onBuy, required this.onSell});

  final VoidCallback onBuy;
  final VoidCallback onSell;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: BoxDecoration(
        color: SplashColors.base,
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 54,
                child: OutlinedButton(
                  onPressed: onSell,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: SplashColors.glow,
                    foregroundColor: SplashColors.down,
                    side: const BorderSide(
                      color: SplashColors.down,
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 5,
                    shadowColor: Colors.black54,
                  ),
                  child: const Text(
                    'Sell',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: onBuy,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SplashColors.up,
                    foregroundColor: SplashColors.base,
                    elevation: 7,
                    shadowColor: SplashColors.up.withValues(alpha: 0.35),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Buy',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TradeOrderSheet extends StatefulWidget {
  const _TradeOrderSheet({
    required this.stock,
    required this.service,
    required this.isBuy,
  });

  final Stock stock;
  final PortfolioService service;
  final bool isBuy;

  @override
  State<_TradeOrderSheet> createState() => _TradeOrderSheetState();
}

class _TradeOrderSheetState extends State<_TradeOrderSheet> {
  final _quantityController = TextEditingController(text: '1');
  late final Stream<double> _balanceStream;
  late final Stream<List<Holding>> _holdingsStream;
  bool _isSubmitting = false;

  int get _quantity => int.tryParse(_quantityController.text) ?? 0;

  @override
  void initState() {
    super.initState();
    _balanceStream = widget.service.watchBalance();
    _holdingsStream = widget.service.watchHoldings();
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  void _setQuantity(int quantity) {
    _quantityController.value = TextEditingValue(
      text: quantity.toString(),
      selection: TextSelection.collapsed(offset: quantity.toString().length),
    );
    setState(() {});
  }

  Future<void> _submit() async {
    setState(() => _isSubmitting = true);
    try {
      if (widget.isBuy) {
        await widget.service.buyStock(widget.stock, _quantity);
      } else {
        await widget.service.sellStock(widget.stock, _quantity);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '${widget.stock.symbol} ${widget.isBuy ? 'buy' : 'sell'} order placed',
            ),
          ),
        );
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Order failed: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );
    final orderTotal = widget.stock.price * _quantity;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
        ),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: SplashColors.glow,
            border: Border.all(color: Colors.white12),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Color.lerp(SplashColors.glow, Colors.black, 0.55)!,
                offset: const Offset(0, 8),
                blurRadius: 12,
              ),
            ],
          ),
          child: StreamBuilder<double>(
            stream: _balanceStream,
            builder: (context, balanceSnapshot) => StreamBuilder<List<Holding>>(
              stream: _holdingsStream,
              builder: (context, holdingsSnapshot) {
                if (balanceSnapshot.hasError || holdingsSnapshot.hasError) {
                  final error = balanceSnapshot.error ?? holdingsSnapshot.error;
                  return _TradeSheetMessage(
                    message: 'Unable to load paper trading data: $error',
                  );
                }
                if (!balanceSnapshot.hasData || !holdingsSnapshot.hasData) {
                  return const SizedBox(
                    height: 190,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: SplashColors.accent,
                      ),
                    ),
                  );
                }

                final holding = holdingsSnapshot.data!
                    .where((item) => item.symbol == widget.stock.symbol)
                    .firstOrNull;
                final ownedQuantity = holding?.quantity ?? 0;
                final canSubmit =
                    !_isSubmitting &&
                    _quantity > 0 &&
                    (widget.isBuy
                        ? orderTotal <= balanceSnapshot.data!
                        : _quantity <= ownedQuantity);

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white30,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      '${widget.isBuy ? 'Buy' : 'Sell'} ${widget.stock.symbol}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      widget.stock.company,
                      style: const TextStyle(color: Colors.white60),
                    ),
                    const SizedBox(height: 18),
                    _TradeSheetValue(
                      label: 'Current price',
                      value: currency.format(widget.stock.price),
                    ),
                    const SizedBox(height: 10),
                    _TradeSheetValue(
                      label: widget.isBuy ? 'Available cash' : 'Owned shares',
                      value: widget.isBuy
                          ? currency.format(balanceSnapshot.data!)
                          : '$ownedQuantity shares',
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Quantity',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        IconButton.filledTonal(
                          onPressed: _quantity > 1
                              ? () => _setQuantity(_quantity - 1)
                              : null,
                          icon: const Icon(Icons.remove_rounded),
                        ),
                        Expanded(
                          child: TextField(
                            controller: _quantityController,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            onChanged: (_) => setState(() {}),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: SplashColors.base,
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        IconButton.filledTonal(
                          onPressed: !widget.isBuy && _quantity >= ownedQuantity
                              ? null
                              : () => _setQuantity(_quantity + 1),
                          icon: const Icon(Icons.add_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _TradeSheetValue(
                      label: 'Estimated order total',
                      value: currency.format(orderTotal),
                      valueColor: SplashColors.accent,
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: canSubmit ? _submit : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: widget.isBuy
                              ? SplashColors.up
                              : SplashColors.down,
                          foregroundColor: SplashColors.base,
                          disabledBackgroundColor: Colors.white24,
                          elevation: 7,
                          shadowColor: Colors.black54,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: SplashColors.base,
                                ),
                              )
                            : Text(
                                'Confirm ${widget.isBuy ? 'Buy' : 'Sell'}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _TradeSheetValue extends StatelessWidget {
  const _TradeSheetValue({
    required this.label,
    required this.value,
    this.valueColor = Colors.white,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _TradeSheetMessage extends StatelessWidget {
  const _TradeSheetMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: SplashColors.down),
      ),
    );
  }
}

BoxDecoration _raisedCard() => BoxDecoration(
  color: SplashColors.glow,
  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
  borderRadius: BorderRadius.circular(18),
  boxShadow: [
    BoxShadow(
      color: Color.lerp(SplashColors.glow, Colors.black, 0.55)!,
      offset: const Offset(0, 8),
    ),
  ],
);
