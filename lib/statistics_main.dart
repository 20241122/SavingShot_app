import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'database_helper.dart';
import 'expense.dart';
import 'monthly_calendar.dart';
import 'daily_statistics.dart';

class StatisticsMainScreen extends StatefulWidget {
  const StatisticsMainScreen({Key? key}) : super(key: key);

  @override
  // 💡 [수정] 외부에서 접근할 수 있도록 상태 클래스의 언더바(_)를 제거합니다.
  State<StatisticsMainScreen> createState() => StatisticsMainScreenState();
}

// 💡 [수정] _StatisticsMainScreenState에서 언더바(_)를 제거하여 공개 클래스로 변경합니다.
class StatisticsMainScreenState extends State<StatisticsMainScreen> {
  bool _isLoading = true;
  double _totalAmount = 0;
  List<CategoryStat> _categoryStats = [];

  final List<Color> _chartColors = [
    Colors.blue[400]!,
    Colors.red[400]!,
    Colors.green[400]!,
    Colors.orange[400]!,
    Colors.purple[400]!,
    Colors.cyan[400]!,
    Colors.amber[400]!,
  ];

  @override
  void initState() {
    super.initState();
    _loadStatistics();
  }

  // 💡 [추가] 외부(MainTabController)에서 통계 탭을 누를 때 강제로 새로고침을 시킬 원격 스위치 함수
  void forceRefresh() {
    _loadStatistics();
  }

  Future<void> _loadStatistics() async {
    setState(() => _isLoading = true);
    final data = await DatabaseHelper.instance.getAllExpenses();

    final currentMonthStr = DateFormat('yyyy-MM').format(DateTime.now());
    final thisMonthExpenses = data.where((e) => e.date.startsWith(currentMonthStr)).toList();

    double total = 0;
    Map<String, double> categorySums = {};

    for (var exp in thisMonthExpenses) {
      total += exp.price;
      final cat = (exp.category != null && exp.category!.isNotEmpty) ? exp.category! : '기타';
      categorySums[cat] = (categorySums[cat] ?? 0) + exp.price;
    }

    List<CategoryStat> stats = [];
    if (total > 0) {
      categorySums.forEach((category, sum) {
        stats.add(CategoryStat(
          category: category,
          amount: sum,
          percentage: (sum / total) * 100,
        ));
      });
      stats.sort((a, b) => b.percentage.compareTo(a.percentage));
    }

    setState(() {
      _totalAmount = total;
      _categoryStats = stats;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('SavingShot', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '월간 통계',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.calendar_month_outlined, color: Colors.black, size: 22),
                      onPressed: () {
                        Navigator.push(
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
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const DailyStatisticsScreen()),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.black, width: 1.2),
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      ),
                      child: const Text('일간', style: TextStyle(color: Colors.black, fontSize: 13, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(thickness: 1, height: 1),

          _totalAmount == 0
              ? const Expanded(
            child: Center(child: Text('이번 달 지출 내역이 없습니다.', style: TextStyle(color: Colors.grey))),
          )
              : Expanded(
            child: Column(
              children: [
                const SizedBox(height: 30),
                SizedBox(
                  height: 250,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 0,
                      sections: _categoryStats.asMap().entries.map((entry) {
                        int idx = entry.key;
                        CategoryStat stat = entry.value;
                        return PieChartSectionData(
                          color: _chartColors[idx % _chartColors.length],
                          value: stat.percentage,
                          title: '',
                          radius: 120,
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
                const Divider(thickness: 1, height: 1),
                Expanded(
                  child: ListView.builder(
                    itemCount: _categoryStats.length,
                    itemBuilder: (context, index) {
                      final stat = _categoryStats[index];
                      final color = _chartColors[index % _chartColors.length];

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
                        child: Row(
                          children: [
                            Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                            const SizedBox(width: 16),
                            SizedBox(
                              width: 50,
                              child: Text('${stat.percentage.toStringAsFixed(1)}%', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            ),
                            Expanded(
                              child: Text(stat.category, style: const TextStyle(fontSize: 16)),
                            ),
                            Text('${NumberFormat('#,###').format(stat.amount)}원', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          ],
                        ),
                      );
                    },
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

class CategoryStat {
  final String category;
  final double amount;
  final double percentage;
  CategoryStat({required this.category, required this.amount, required this.percentage});
}