//통계 - 월간 통계

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'database_helper.dart';
import 'history_daily.dart';
import 'daily_statistics.dart';

class MonthlyCalendarScreen extends StatefulWidget {
  const MonthlyCalendarScreen({Key? key}) : super(key: key);

  @override
  State<MonthlyCalendarScreen> createState() => _MonthlyCalendarScreenState();
}

class _MonthlyCalendarScreenState extends State<MonthlyCalendarScreen> {
  // 앱을 켠 기기의 실제 현재 시간을 초기값으로 설정
  DateTime _currentDate = DateTime.now();
  Map<int, double> _dailyTotals = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMonthlyExpenses();
  }

  Future<void> _loadMonthlyExpenses() async {
    setState(() => _isLoading = true);

    final allExpenses = await DatabaseHelper.instance.getAllExpenses();
    final targetMonthStr = DateFormat('yyyy-MM').format(_currentDate);

    Map<int, double> totals = {};

    for (var exp in allExpenses) {
      if (exp.date.startsWith(targetMonthStr)) {
        try {
          final day = DateTime.parse(exp.date).day;
          totals[day] = (totals[day] ?? 0) + exp.price;
        } catch (e) {
          // 예외 처리
        }
      }
    }

    setState(() {
      _dailyTotals = totals;
      _isLoading = false;
    });
  }

  void _changeMonth(int increment) {
    setState(() {
      _currentDate = DateTime(_currentDate.year, _currentDate.month + increment, 1);
    });
    _loadMonthlyExpenses();
  }

  @override
  Widget build(BuildContext context) {
    final int daysInMonth = DateUtils.getDaysInMonth(_currentDate.year, _currentDate.month);
    final int firstDayOffset = DateTime(_currentDate.year, _currentDate.month, 1).weekday % 7;
    final int totalGridItems = daysInMonth + firstDayOffset;

    final List<String> weekdays = ['일', '월', '화', '수', '목', '금', '토'];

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
          // 💡 1. 윗부분: 제목과 우측 메뉴 버튼들 (일간 통계 화면과 구성 통일)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '지출 캘린더',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Row(
                  children: [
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
                    const SizedBox(width: 4),
                    OutlinedButton(
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (context) => const DailyStatisticsScreen()),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.grey),
                        visualDensity: VisualDensity.compact,
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      ),
                      child: const Text('일간', style: TextStyle(color: Colors.black, fontSize: 13)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 💡 2. 가로 구분선 위치 변경 (날짜 조작부 위로 이동)
          const Divider(thickness: 1, height: 1),

          // 💡 3. 아랫부분: 날짜 조작부 (가로선 밑으로 분리 및 중앙 정렬)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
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
          const SizedBox(height: 10),

          // --- 요일 표시줄 부드럽게 연결 ---
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: weekdays.map((day) {
              Color textColor = Colors.black;
              if (day == '일') textColor = Colors.red;
              if (day == '토') textColor = Colors.blue;
              return SizedBox(
                width: MediaQuery.of(context).size.width / 7 - 4,
                child: Text(day, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, thickness: 1),

          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: GridView.builder(
                itemCount: totalGridItems,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  childAspectRatio: 0.8,
                ),
                itemBuilder: (context, index) {
                  if (index < firstDayOffset) {
                    return const SizedBox.shrink();
                  }

                  final int day = index - firstDayOffset + 1;
                  final double? dayTotal = _dailyTotals[day];

                  return GestureDetector(
                    onTap: () {
                      // 💡 [수정 4]: 하드코딩된 '2026' 대신 현재 달력의 연도(_currentDate.year)를 사용하도록 동기화
                      final selectedDateStr = '${_currentDate.year}-${_currentDate.month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => HistoryDailyScreen(selectedDate: selectedDateStr),
                        ),
                      );
                    },
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[100]!, width: 0.5),
                      ),
                      padding: const EdgeInsets.only(top: 6.0, left: 4.0, right: 4.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$day',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                          ),
                          const Spacer(),
                          if (dayTotal != null && dayTotal > 0)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6.0),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '-${NumberFormat('#,###').format(dayTotal)}',
                                  style: const TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}