//

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'database_helper.dart';
import 'history_daily.dart';
import 'monthly_calendar.dart';

class DailyStatisticsScreen extends StatefulWidget {
  const DailyStatisticsScreen({Key? key}) : super(key: key);

  @override
  State<DailyStatisticsScreen> createState() => _DailyStatisticsScreenState();
}

class _DailyStatisticsScreenState extends State<DailyStatisticsScreen> {
  DateTime _currentDate = DateTime.now();
  Map<int, double> _dailyTotals = {};
  bool _isLoading = true;
  double _maxSpending = 50000;

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadDailyStatistics();
  }

  Future<void> _loadDailyStatistics() async {
    setState(() => _isLoading = true);

    final allExpenses = await DatabaseHelper.instance.getAllExpenses();
    final targetMonthStr = DateFormat('yyyy-MM').format(_currentDate);

    Map<int, double> totals = {};
    double currentMax = 50000;

    for (var exp in allExpenses) {
      if (exp.date.startsWith(targetMonthStr)) {
        try {
          final day = DateTime.parse(exp.date).day;
          totals[day] = (totals[day] ?? 0) + exp.price;

          if (totals[day]! > currentMax) {
            currentMax = totals[day]!;
          }
        } catch (e) {
          // 예외 처리
        }
      }
    }

    setState(() {
      _dailyTotals = totals;
      _maxSpending = currentMax;
      _isLoading = false;
    });
  }

  void _changeMonth(int increment) {
    setState(() {
      _currentDate = DateTime(_currentDate.year, _currentDate.month + increment, 1);
    });
    _loadDailyStatistics();
  }

  @override
  Widget build(BuildContext context) {
    final int daysInMonth = DateUtils.getDaysInMonth(_currentDate.year, _currentDate.month);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('SavingShot', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          // 윗부분: 제목과 우측 메뉴 버튼들
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween, // 양쪽 끝으로 밀어냅니다
              children: [
                const Text(
                  '지출 통계 (일간)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                // 버튼들을 하나로 묶음
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.calendar_month_outlined, color: Colors.black, size: 22),
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (context) => const MonthlyCalendarScreen()),
                        );
                      },
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(8.0),
                    ),
                    const SizedBox(width: 4),
                    OutlinedButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.grey),
                        visualDensity: VisualDensity.compact,
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      ),
                      child: const Text('월간', style: TextStyle(color: Colors.black, fontSize: 13)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 가로 구분선
          const Divider(thickness: 1, height: 1),

          // 아랫부분: 날짜 조작부
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center, // 가운데 정렬
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_left, color: Colors.black, size: 28),
                  onPressed: () => _changeMonth(-1),
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                ),
                Text(
                  '${_currentDate.year}년 ${_currentDate.month}월',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.arrow_right, color: Colors.black, size: 28),
                  onPressed: () => _changeMonth(1),
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10), // 차트와의 간격

          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 20.0, left: 10.0),
              child: Row(
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${(_maxSpending / 1000).toStringAsFixed(0)}k', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      const Spacer(),
                      Text('${(_maxSpending / 5 / 1000).toStringAsFixed(0)}k', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      const SizedBox(height: 32),
                    ],
                  ),
                  const SizedBox(width: 8),

                  Expanded(
                    child: Scrollbar(
                      controller: _scrollController,
                      thumbVisibility: true,
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        scrollDirection: Axis.horizontal,
                        child: Container(
                          width: daysInMonth * 45.0,
                          padding: const EdgeInsets.only(bottom: 20.0, top: 10.0),
                          child: BarChart(
                            BarChartData(
                              alignment: BarChartAlignment.spaceAround,
                              maxY: _maxSpending * 1.1,
                              barTouchData: BarTouchData(
                                enabled: true,
                                touchCallback: (FlTouchEvent event, barTouchResponse) {
                                  if (event is FlTapUpEvent &&
                                      barTouchResponse != null &&
                                      barTouchResponse.spot != null) {
                                    final int clickedDay = barTouchResponse.spot!.touchedBarGroupIndex + 1;
                                    final selectedDateStr = '${_currentDate.year}-${_currentDate.month.toString().padLeft(2, '0')}-${clickedDay.toString().padLeft(2, '0')}';

                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => HistoryDailyScreen(selectedDate: selectedDateStr),
                                      ),
                                    );
                                  }
                                },
                              ),
                              titlesData: FlTitlesData(
                                show: true,
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (double value, TitleMeta meta) {
                                      int day = value.toInt() + 1;
                                      return SideTitleWidget(
                                        meta: meta,
                                        child: Text('${_currentDate.month}.$day', style: const TextStyle(color: Colors.black, fontSize: 11)),
                                      );
                                    },
                                  ),
                                ),
                                leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              ),
                              gridData: const FlGridData(show: false),
                              borderData: FlBorderData(
                                show: true,
                                border: Border(
                                  bottom: BorderSide(color: Colors.black.withOpacity(0.8), width: 1),
                                ),
                              ),
                              barGroups: List.generate(daysInMonth, (index) {
                                final day = index + 1;
                                final amount = _dailyTotals[day] ?? 0.0;
                                return BarChartGroupData(
                                  x: index,
                                  barRods: [
                                    BarChartRodData(
                                      toY: amount,
                                      color: Colors.white,
                                      width: 14,
                                      borderRadius: const BorderRadius.only(
                                        topLeft: Radius.circular(2),
                                        topRight: Radius.circular(2),
                                      ),
                                      borderSide: const BorderSide(color: Colors.black, width: 1.5),
                                    ),
                                  ],
                                );
                              }),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}