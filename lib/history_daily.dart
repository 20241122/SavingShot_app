//가계부 - 일간 소비 내역
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:io';

import 'database_helper.dart';
import 'expense.dart';
import 'history_detail.dart';
import 'writing.dart';

import 'main.dart';

class HistoryDailyScreen extends StatefulWidget {
  final String selectedDate;

  const HistoryDailyScreen({Key? key, required this.selectedDate}) : super(key: key);

  @override
  State<HistoryDailyScreen> createState() => _HistoryDailyScreenState();
}

class _HistoryDailyScreenState extends State<HistoryDailyScreen> {
  List<Expense> _dayExpenses = [];
  bool _isLoading = true;
  final int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadDayExpenses();
  }

  Future<void> _loadDayExpenses() async {
    setState(() => _isLoading = true);
    final data = await DatabaseHelper.instance.getExpensesByDate(widget.selectedDate);
    setState(() {
      _dayExpenses = data;
      _isLoading = false;
    });
  }

  void _onItemTapped(int index) {
    if (index == _selectedIndex) return;
    Navigator.popUntil(context, (route) => route.isFirst);
    mainTabKey.currentState?.switchTab(index);
  }

  // 삭제 확인
  Future<bool> _showDeleteConfirmDialog() async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('내역 삭제', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        content: const Text('선택한 지출 내역을 정말 삭제하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('삭제', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final int totalSum = _dayExpenses.fold(0, (sum, item) => sum + item.price);
    final displayDate = widget.selectedDate.replaceAll('-', '.');

    // 💡 [수정 1] PopScope로 감싸 하단 제스처/물리 백버튼으로 나가도 메인 화면이 동기화(리프레시)되도록 보장
    return PopScope(
      canPop: false, // 시스템 팝을 막고
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.pop(context, true); // 리프레시 값(true)을 동봉하여 강제 백 나침반 작동
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context, true),
          ),
          title: const Text('SavingShot', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          backgroundColor: Colors.white,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.black),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
          children: [
            // 일간 헤더
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  RichText(
                    text: TextSpan(
                      style: const TextStyle(fontSize: 22, color: Colors.black, fontWeight: FontWeight.bold),
                      children: [
                        TextSpan(text: '$displayDate   총 '),
                        TextSpan(text: '${NumberFormat('#,###').format(totalSum)}원', style: const TextStyle(color: Colors.blue)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            //  만약 해당 날짜의 내역을 다 지워서 0건이 되었다면 안내 멘트 노출
            Expanded(
              child: _dayExpenses.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.assignment_turned_in_outlined, size: 50, color: Colors.grey[400]),
                    const SizedBox(height: 12),
                    const Text(
                      '남아있는 지출 내역이 없습니다.',
                      style: TextStyle(color: Colors.grey, fontSize: 15),
                    ),
                  ],
                ),
              )
                  : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                itemCount: _dayExpenses.length,
                itemBuilder: (context, index) {
                  final exp = _dayExpenses[index];

                  return GestureDetector(
                    onTap: () async {
                      final res = await Navigator.push(context, MaterialPageRoute(builder: (context) => HistoryDetailScreen(expense: exp)));
                      if (res == true) _loadDayExpenses();
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 16.0),
                      decoration: BoxDecoration(border: Border.all(color: Colors.black, width: 1.5)),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('${exp.name}   ${NumberFormat('#,###').format(exp.price)}원', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                Text('[${exp.category}] ${exp.emotion}'),
                              ],
                            ),
                          ),
                          Stack(
                            children: [
                              Container(
                                height: 200,
                                width: double.infinity,
                                decoration: const BoxDecoration(
                                  border: Border(top: BorderSide(color: Colors.black, width: 1.5)),
                                  color: Color(0xFFEEEEEE),
                                ),
                                child: _buildImageWidget(exp.imagePath),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.7),
                                    borderRadius: const BorderRadius.only(topLeft: Radius.circular(8)),
                                  ),
                                  child: Row(
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit, color: Colors.black),
                                        onPressed: () async {
                                          final res = await Navigator.push(context, MaterialPageRoute(builder: (context) => WritingScreen(expenseToEdit: exp)));
                                          if (res == true) _loadDayExpenses();
                                        },
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline, color: Colors.black),
                                        onPressed: () async {
                                          // 삭제 전 확인 팝업창 띄우기
                                          final isConfirmed = await _showDeleteConfirmDialog();
                                          if (isConfirmed) {
                                            await DatabaseHelper.instance.deleteExpense(exp.id!);
                                            _loadDayExpenses();
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),

        bottomNavigationBar: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          selectedItemColor: Colors.black,
          unselectedItemColor: Colors.grey,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.book), label: '가계부'),
            BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: '통계'),
            BottomNavigationBarItem(icon: Icon(Icons.monetization_on), label: '예산'),
            BottomNavigationBarItem(icon: Icon(Icons.settings), label: '설정'),
          ],
        ),
      ),
    );
  }

  Widget _buildImageWidget(String? imagePath) {
    if (imagePath != null && imagePath.isNotEmpty) {
      final file = File(imagePath);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          width: double.infinity,
        );
      }
    }
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_photo_alternate, size: 40, color: Colors.black54),
        SizedBox(height: 8),
        Text(
          '등록된 사진이 없습니다.',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black54),
        ),
      ],
    );
  }
}