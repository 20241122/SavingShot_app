//예산 설정 메뉴
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BudgetManagementScreen extends StatefulWidget {
  const BudgetManagementScreen({Key? key}) : super(key: key);

  @override
  State<BudgetManagementScreen> createState() => _BudgetManagementScreenState();
}

class _BudgetManagementScreenState extends State<BudgetManagementScreen> {
  //  기기의 현재 시간을 반영하기 위한 변수 생성
  final DateTime _currentDateTime = DateTime.now();

  // 초기 디폴트 값 세팅
  int _warningAmount = 500000;
  int _budgetAmount = 300000;
  bool _isNotificationOn = true;
  bool _isLoading = true;

  final currencyFormat = NumberFormat('#,###');

  @override
  void initState() {
    super.initState();
    _loadBudgetData(); // 앱을 켤 때 저장된 예산 데이터 불러오기
  }

  Future<void> _loadBudgetData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _warningAmount = prefs.getInt('warningAmount') ?? 500000;
      _budgetAmount = prefs.getInt('budgetAmount') ?? 300000;
      _isNotificationOn = prefs.getBool('isNotificationOn') ?? true;
      _isLoading = false;
    });
  }

  Future<void> _saveWarningAmount(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('warningAmount', value);
  }

  Future<void> _saveBudgetAmount(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('budgetAmount', value);
  }

  Future<void> _saveNotificationStatus(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isNotificationOn', value);
  }

  // 금액 수정을 위한 팝업 다이얼로그 함수
  void _showAmountInputDialog({
    required String title,
    required int initialValue,
    required Function(int) onSaved,
  }) {
    final TextEditingController controller =
    TextEditingController(text: initialValue.toString());

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
              suffixText: '원',
              hintText: '금액을 입력하세요',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('취소', style: TextStyle(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () {
                final int? enteredAmount = int.tryParse(controller.text);
                if (enteredAmount != null) {
                  onSaved(enteredAmount);
                }
                Navigator.pop(context);
              },
              child: const Text('저장', style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // 현재 날짜를 기반으로 포맷팅된 문자열 생성
    final String currentMonthStr = '${_currentDateTime.year}년 ${_currentDateTime.month}월';

    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('SavingShot', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '예산 관리',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black),
            ),
            const SizedBox(height: 30),

            // 1. 기준 금액 설정 영역
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '$currentMonthStr의 총 지출이 ',
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
                GestureDetector(
                  onTap: () {
                    _showAmountInputDialog(
                      title: '경고 기준 금액 수정',
                      initialValue: _warningAmount,
                      onSaved: (newValue) {
                        setState(() => _warningAmount = newValue);
                        _saveWarningAmount(newValue);
                      },
                    );
                  },
                  child: Text(
                    '${currencyFormat.format(_warningAmount)}원',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
                const Text(
                  ' 이상일 때 경고',
                  style: TextStyle(fontSize: 16, height: 1.5),
                ),
              ],
            ),
            const SizedBox(height: 30),

            // 2. 리마인딩 On-Off 버튼 영역
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Text(
                  '알림 상태 ',
                  style: TextStyle(color: Colors.grey, fontSize: 14),
                ),
                Switch(
                  value: _isNotificationOn,
                  activeColor: Colors.black,
                  activeTrackColor: Colors.grey[300],
                  inactiveThumbColor: Colors.grey,
                  inactiveTrackColor: Colors.grey[200],
                  onChanged: (value) {
                    setState(() {
                      _isNotificationOn = value;
                    });
                    _saveNotificationStatus(value);

                    ScaffoldMessenger.of(context).clearSnackBars();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(value ? '푸시 알림 기능이 켜졌습니다.' : '푸시 알림 기능이 꺼졌습니다.'),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 40),

            // 3. 예산 설정 영역
            Row(
              children: [
                Text(
                  '$currentMonthStr 예산: ${currencyFormat.format(_budgetAmount)}원',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.black, size: 20),
                  onPressed: () {
                    _showAmountInputDialog(
                      title: '이번 달 예산 설정',
                      initialValue: _budgetAmount,
                      onSaved: (newValue) {
                        setState(() => _budgetAmount = newValue);
                        _saveBudgetAmount(newValue);
                      },
                    );
                  },
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}