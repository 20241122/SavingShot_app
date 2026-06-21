//가계부 - 일간 소비 내역
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'expense.dart';
import 'database_helper.dart';
import 'writing.dart';

class HistoryDetailScreen extends StatefulWidget {
  final Expense expense;

  const HistoryDetailScreen({Key? key, required this.expense}) : super(key: key);

  @override
  State<HistoryDetailScreen> createState() => _HistoryDetailScreenState();
}

class _HistoryDetailScreenState extends State<HistoryDetailScreen> {
  late Expense _currentExpense;
  bool _isModified = false; // 💡 데이터가 수정/삭제되었는지 추적하는 변수

  @override
  void initState() {
    super.initState();
    _currentExpense = widget.expense;
  }

  // 💡 실수 방지용 삭제 확인 다이얼로그 추가
  Future<bool> _showDeleteConfirmDialog() async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('내역 삭제', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        content: const Text('이 지출 내역을 정말 삭제하시겠습니까?'),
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
    // 💡 PopScope를 적용하여 안드로이드 물리 뒤로가기 버튼/스와이프 시에도 상태 전달
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.pop(context, _isModified); // 변경사항이 있었다면 true, 아니면 false 전달
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () {
              // 💡 억지로 새 화면을 푸시하지 않고, 부드럽게 이전 화면으로 돌아가며 새로고침 신호(true/false)만 전달
              Navigator.pop(context, _isModified);
            },
          ),
          title: const Text(
            'SavingShot',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
          ),
          backgroundColor: Colors.white,
          elevation: 0,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 품목명 및 금액, 카테고리/감정 영역
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${_currentExpense.name}   ${NumberFormat('#,###').format(_currentExpense.price)}원',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(border: Border.all(color: Colors.black)),
                    child: Text('[${_currentExpense.category}] ${_currentExpense.emotion}'),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 사진 표시 영역
              Container(
                height: 250,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.black),
                  color: Colors.grey[200],
                ),
                child: _buildImageWidget(_currentExpense.imagePath),
              ),
              const SizedBox(height: 20),

              // 메모 표시 영역
              Container(
                constraints: const BoxConstraints(minHeight: 150),
                padding: const EdgeInsets.symmetric(vertical: 12.0),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: Colors.black, width: 1.5)),
                ),
                child: Text(
                  _currentExpense.memo.isEmpty ? '작성된 메모가 없습니다.' : _currentExpense.memo,
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
              ),
              const SizedBox(height: 20),

              // 하단 수정(연필) 및 삭제(쓰레기통) 아이콘 영역
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () async {
                      // 수정 화면으로 이동 후 돌아올 때 데이터 업데이트 반영
                      final updated = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => WritingScreen(expenseToEdit: _currentExpense),
                        ),
                      );

                      if (updated == true) {
                        final freshData = await DatabaseHelper.instance.getAllExpenses();
                        final match = freshData.firstWhere(
                                (e) => e.id == _currentExpense.id,
                            orElse: () => _currentExpense
                        );
                        setState(() {
                          _currentExpense = match;
                          _isModified = true; // 💡 수정되었음을 체크해둠
                        });
                      }
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      // 💡 삭제 확인 후 DB에서 제거
                      final isConfirmed = await _showDeleteConfirmDialog();
                      if (isConfirmed) {
                        await DatabaseHelper.instance.deleteExpense(_currentExpense.id!);
                        if (!mounted) return;

                        // 삭제가 완료되면 리스트 화면에 새로고침 신호(true)를 주면서 복귀!
                        Navigator.pop(context, true);
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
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