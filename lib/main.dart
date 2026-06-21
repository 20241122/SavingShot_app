import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'notification_helper.dart';

import 'database_helper.dart';
import 'expense.dart';
import 'history_daily.dart';
import 'writing.dart';
import 'statistics_main.dart';
import 'budget_management.dart';
import 'settings.dart';

final GlobalKey<_MainTabControllerState> mainTabKey = GlobalKey<_MainTabControllerState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 앱 시작 시 로컬 알림 초기화 및 권한 요청 실행
  await NotificationHelper().initNotification();

  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  runApp(const SavingShotApp());
}

class SavingShotApp extends StatelessWidget {
  const SavingShotApp({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: MainTabController(key: mainTabKey)
    );
  }
}

class MainTabController extends StatefulWidget {
  const MainTabController({Key? key}) : super(key: key);

  @override
  State<MainTabController> createState() => _MainTabControllerState();
}

class _MainTabControllerState extends State<MainTabController> {
  int _currentIndex = 0;

  final GlobalKey<_ExpenseListSubScreenState> _expenseListKey = GlobalKey<_ExpenseListSubScreenState>();
  final GlobalKey<StatisticsMainScreenState> _statisticsKey = GlobalKey<StatisticsMainScreenState>();

  late List<Widget> _screens;

  @override
  void initState() {
    super.initState();

    _screens = [
      ExpenseListSubScreen(key: _expenseListKey),       // 인덱스 0 : 가계부
      StatisticsMainScreen(key: _statisticsKey),       // 인덱스 1 : 통계
      const BudgetManagementScreen(),                 // 인덱스 2 : 예산
      const SettingsScreen(),                         // 인덱스 3 : 설정
    ];
  }

  void switchTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.black,
        unselectedItemColor: Colors.grey,
        currentIndex: _currentIndex,
        onTap: (index) {
          if (index == 0) {
            _expenseListKey.currentState?.forceRefresh();
          }
          else if (index == 1) {
            _statisticsKey.currentState?.forceRefresh();
          }

          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.book), label: '가계부'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: '통계'),
          BottomNavigationBarItem(icon: Icon(Icons.monetization_on), label: '예산'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: '설정'),
        ],
      ),
    );
  }
}

class ExpenseListSubScreen extends StatefulWidget {
  const ExpenseListSubScreen({Key? key}) : super(key: key);

  @override
  State<ExpenseListSubScreen> createState() => _ExpenseListSubScreenState();
}

class _ExpenseListSubScreenState extends State<ExpenseListSubScreen> with RouteAware {
  bool isGalleryView = false;
  List<Expense> _allExpenses = [];
  Map<String, List<Expense>> _groupedExpenses = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _refreshExpenses();
  }

  void forceRefresh() {
    _refreshExpenses();
  }

  Future<void> _refreshExpenses() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final data = await DatabaseHelper.instance.getAllExpenses();

    Map<String, List<Expense>> grouped = {};
    for (var exp in data) {
      grouped.putIfAbsent(exp.date, () => []).add(exp);
    }

    if (!mounted) return;
    setState(() {
      _allExpenses = data;
      _groupedExpenses = grouped;
      _isLoading = false;
    });
  }

  bool _hasValidLocalImage(String? path) {
    if (path == null || path.isEmpty) return false;
    if (path.startsWith('http')) return false;
    return File(path).existsSync();
  }

  @override
  Widget build(BuildContext context) {
    final currentMonthStr = DateFormat('yyyy-MM').format(DateTime.now());
    final thisMonthExpenses = _allExpenses.where((e) => e.date.startsWith(currentMonthStr)).toList();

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
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${DateTime.now().year}년 ${DateTime.now().month}월의 지출 총 ${thisMonthExpenses.length}건',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                IconButton(
                  icon: Icon(isGalleryView ? Icons.grid_view : Icons.view_agenda_outlined),
                  onPressed: () => setState(() => isGalleryView = !isGalleryView),
                ),
              ],
            ),
          ),
          const Divider(thickness: 1, height: 1),
          Expanded(
            child: thisMonthExpenses.isEmpty
                ? _buildEmptyState()
                : (isGalleryView ? _buildGalleryView(thisMonthExpenses) : _buildSummaryView()),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blue,
        child: const Icon(Icons.add),
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (context) => const WritingScreen()));
          _refreshExpenses();
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.edit_document, size: 60, color: Colors.grey[400]),
          const SizedBox(height: 16),
          const Text('일지가 없습니다.\n+버튼을 눌러 오늘의 일지를 작성해 보세요!',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: Colors.grey, height: 1.5)),
        ],
      ),
    );
  }

  Widget _buildSummaryView() {
    final sortedDates = _groupedExpenses.keys.toList()..sort((a, b) => b.compareTo(a));
    return ListView.builder(
      itemCount: sortedDates.length,
      itemBuilder: (context, index) {
        final date = sortedDates[index];
        final dayExpenses = _groupedExpenses[date]!;
        final int dayTotal = dayExpenses.fold(0, (sum, item) => sum + item.price);
        final displayDate = date.replaceAll('-', '.');

        return GestureDetector(
          onTap: () async {
            await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => HistoryDailyScreen(selectedDate: date))
            );
            _refreshExpenses();
          },
          child: Card(
            elevation: 2,
            margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(displayDate, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('${NumberFormat('#,###').format(dayTotal)}원', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildPhotoCollage(dayExpenses),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPhotoCollage(List<Expense> expenses) {
    final photoExpenses = expenses.where((e) => _hasValidLocalImage(e.imagePath)).toList();
    photoExpenses.sort((a, b) => (a.id ?? 0).compareTo(b.id ?? 0));
    final displayExpenses = photoExpenses.take(4).toList();

    if (displayExpenses.isEmpty) {
      return Container(
        height: 100,
        color: Colors.grey[100],
        child: const Center(child: Text('등록된 사진이 없습니다.', style: TextStyle(color: Colors.grey))),
      );
    }

    int count = displayExpenses.length;
    Widget imageWidget(Expense exp) => Image.file(File(exp.imagePath!), fit: BoxFit.cover, width: double.infinity, height: double.infinity);

    return SizedBox(
      height: 180,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Builder(
          builder: (context) {
            if (count == 1) return imageWidget(displayExpenses[0]);
            if (count == 2) {
              return Row(children: [
                Expanded(child: imageWidget(displayExpenses[0])),
                const SizedBox(width: 2),
                Expanded(child: imageWidget(displayExpenses[1])),
              ]);
            }
            if (count == 3) {
              return Row(children: [
                Expanded(child: imageWidget(displayExpenses[0])),
                const SizedBox(width: 2),
                Expanded(child: Column(children: [
                  Expanded(child: imageWidget(displayExpenses[1])),
                  const SizedBox(height: 2),
                  Expanded(child: imageWidget(displayExpenses[2])),
                ])),
              ]);
            }
            return Column(children: [
              Expanded(child: Row(children: [
                Expanded(child: imageWidget(displayExpenses[0])),
                const SizedBox(width: 2),
                Expanded(child: imageWidget(displayExpenses[1])),
              ])),
              const SizedBox(height: 2),
              Expanded(child: Row(children: [
                Expanded(child: imageWidget(displayExpenses[2])),
                const SizedBox(width: 2),
                Expanded(child: imageWidget(displayExpenses[3])),
              ])),
            ]);
          },
        ),
      ),
    );
  }

  Widget _buildGalleryView(List<Expense> expenses) {
    return GridView.builder(
      padding: const EdgeInsets.all(16.0),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10),
      itemCount: expenses.length,
      itemBuilder: (context, index) {
        final exp = expenses[index];
        final bool hasImage = _hasValidLocalImage(exp.imagePath);

        return GestureDetector(
          onTap: () async {
            await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => HistoryDailyScreen(selectedDate: exp.date))
            );
            _refreshExpenses();
          },
          child: Container(
            decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(8)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: hasImage
                  ? Image.file(File(exp.imagePath!), fit: BoxFit.cover)
                  : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.receipt_long, color: Colors.grey, size: 40),
                  const SizedBox(height: 8),
                  Text(exp.name, style: const TextStyle(color: Colors.grey)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}