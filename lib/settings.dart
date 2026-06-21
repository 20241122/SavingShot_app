import 'package:flutter/material.dart';
import 'database_helper.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  List<String> _categories = [];
  bool _isLoading = false;
  final ScrollController _scrollController = ScrollController();

  bool _isDataChanged = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() => _isLoading = true);
    final databaseCategories = await DatabaseHelper.instance.getCategories();
    setState(() {
      _categories = databaseCategories;
      if (!_categories.contains('기타')) {
        _categories.add('기타');
        DatabaseHelper.instance.insertCategory('기타');
      }
      _isLoading = false;
    });
  }

  void _showAddCategoryDialog() {
    final TextEditingController textController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('카테고리 추가', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          content: TextField(
            controller: textController,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: '추가할 카테고리명 입력',
              enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.black)),
              focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.black, width: 2)),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('취소', style: TextStyle(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () async {
                final newCat = textController.text.trim();
                if (newCat.isNotEmpty && !_categories.contains(newCat)) {
                  await DatabaseHelper.instance.insertCategory(newCat);
                  _isDataChanged = true;
                  await _loadCategories();
                }
                Navigator.pop(context);
              },
              child: const Text('추가', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteAndMoveToEtc(String cat) async {
    await DatabaseHelper.instance.updateExpensesCategory(cat, '기타');
    await DatabaseHelper.instance.deleteCategory(cat);

    _isDataChanged = true;
    await _loadCategories();

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('[$cat] 카테고리가 삭제되고 관련 내역은 "기타"로 이동되었습니다.'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _showDeleteCategoryDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('삭제할 카테고리 선택', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          content: SizedBox(
            width: double.maxFinite,
            height: 200,
            child: _categories.isEmpty
                ? const Center(child: Text('삭제할 카테고리가 없습니다.', style: TextStyle(color: Colors.grey)))
                : ListView.builder(
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final cat = _categories[index];
                return ListTile(
                  title: Text(cat, style: TextStyle(color: cat == '기타' ? Colors.grey : Colors.black)),
                  trailing: Icon(cat == '기타' ? Icons.lock_outline : Icons.delete_outline,
                      color: cat == '기타' ? Colors.grey : Colors.redAccent),
                  onTap: () async {
                    if (cat == '기타') {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('"기타" 카테고리는 기본값이므로 삭제할 수 없습니다!'),
                          backgroundColor: Colors.redAccent,
                          duration: Duration(seconds: 2),
                        ),
                      );
                      return;
                    }

                    bool isUsed = await DatabaseHelper.instance.isCategoryUsed(cat);

                    if (!mounted) return;

                    if (isUsed) {
                      showDialog(
                          context: context,
                          builder: (dialogContext) {
                            return AlertDialog(
                              title: const Text('카테고리 삭제 경고', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              content: Text('이미 [$cat] 카테고리가 설정된 소비 내역이 있습니다!\n\n삭제하시면 해당 내역들은 모두 "기타" 카테고리로 변경됩니다.\n정말 삭제하시겠습니까?', style: const TextStyle(height: 1.4)),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dialogContext),
                                  child: const Text('취소', style: TextStyle(color: Colors.grey)),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    Navigator.pop(dialogContext);
                                    await _deleteAndMoveToEtc(cat);
                                  },
                                  child: const Text('삭제 및 변경', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            );
                          }
                      );
                    } else {
                      await DatabaseHelper.instance.deleteCategory(cat);
                      _isDataChanged = true;
                      await _loadCategories();
                      if (mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('[$cat] 카테고리가 삭제되었습니다.'), duration: const Duration(seconds: 1)),
                        );
                      }
                    }
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('닫기', style: TextStyle(color: Colors.grey)),
            ),
          ],
        );
      },
    );
  }

  void _runThreeStepResetSequence() {
    _showWarningDialog(
      title: '첫 번째 경고 (1/3)',
      message: '정말 초기화하시겠습니까? 지금까지 기록된 모든 데이터가 위험해질 수 있습니다.',
      onConfirmed: () {
        _showWarningDialog(
          title: '두 번째 경고 (2/3)',
          message: '진행할 경우 작성한 소비 내역 파일과 데이터가 영구적으로 삭제됩니다. 그래도 계속하시겠습니까?',
          onConfirmed: () {
            _showWarningDialog(
              title: '마지막 경고 (3/3)',
              message: '이 작업은 절대 되돌릴 수 없습니다. 정말로 초기화 데이터를 삭제하시겠습니까?',
              confirmText: '예, 모두 삭제합니다',
              onConfirmed: () async {
                setState(() => _isLoading = true);

                await DatabaseHelper.instance.clearAllExpenses();

                final db = await DatabaseHelper.instance.database;
                await db.delete('categories');

                _isDataChanged = true;
                await _loadCategories();

                setState(() => _isLoading = false);

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('모든 소비 내역 기록이 초기화되었습니다.'),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              },
            );
          },
        );
      },
    );
  }

  void _showWarningDialog({
    required String title,
    required String message,
    required VoidCallback onConfirmed,
    String confirmText = '예',
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.red),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.red)),
            ],
          ),
          content: Text(message, style: const TextStyle(height: 1.4)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('아니오(취소)', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                onConfirmed();
              },
              child: Text(confirmText, style: const TextStyle(color: Colors.grey)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop && _isDataChanged) {
          Navigator.of(context).pop(true);
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: const Text('설정', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('카테고리 목록 (꾹 눌러서 순서 변경)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
              const SizedBox(height: 12),

              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.black, width: 1.5),
                    color: Colors.white,
                  ),
                  child: _categories.isEmpty
                      ? const Center(child: Text('등록된 카테고리가 없습니다.', style: TextStyle(color: Colors.grey)))
                  // 💡 [핵심 추가] 드래그 앤 드롭을 지원하는 ReorderableListView 사용
                      : ReorderableListView(
                    scrollController: _scrollController,
                    onReorder: (oldIndex, newIndex) async {
                      setState(() {
                        if (newIndex > oldIndex) {
                          newIndex -= 1;
                        }
                        final item = _categories.removeAt(oldIndex);
                        _categories.insert(newIndex, item);
                      });
                      _isDataChanged = true;
                      // 바뀐 순서를 DB에 바로 저장
                      await DatabaseHelper.instance.updateCategoryOrder(_categories);
                    },
                    children: [
                      for (final cat in _categories)
                        Material(
                          key: ValueKey(cat), // ReorderableListView는 각 항목의 고유 Key가 꼭 필요합니다.
                          color: Colors.white,
                          child: Container(
                            decoration: const BoxDecoration(
                              border: Border(bottom: BorderSide(color: Colors.black12, width: 1)),
                            ),
                            child: ListTile(
                              title: Text(cat, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w400)),
                              trailing: const Icon(Icons.drag_handle, color: Colors.grey), // 드래그 손잡이 아이콘
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _showAddCategoryDialog,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.black, width: 1.5),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                      ),
                      child: const Text('추가', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _showDeleteCategoryDialog,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.black, width: 1.5),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                      ),
                      child: const Text('삭제', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _runThreeStepResetSequence,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.black, width: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                    backgroundColor: Colors.grey[50],
                  ),
                  child: const Text(
                    '기 록  초 기 화',
                    style: TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}