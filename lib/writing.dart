//소비 내역 작성

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import 'expense.dart';
import 'database_helper.dart';
import 'notification_helper.dart';
import 'history_detail.dart';

class WritingScreen extends StatefulWidget {
  final Expense? expenseToEdit;

  const WritingScreen({Key? key, this.expenseToEdit}) : super(key: key);

  @override
  State<WritingScreen> createState() => _WritingScreenState();
}

class _WritingScreenState extends State<WritingScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _memoController = TextEditingController();

  String? _selectedCategory;
  String _selectedEmotion = '😊';

  final ImagePicker _picker = ImagePicker();
  XFile? _imageFile;
  String? _existingImagePath;

  List<String> _categories = ['식비', '교통비', '쇼핑', '문화생활', '기타'];

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    if (widget.expenseToEdit != null) {
      final exp = widget.expenseToEdit!;
      _nameController.text = exp.name == '(이름없음)' ? '' : exp.name;
      _priceController.text = exp.price.toString();
      _selectedCategory = exp.category;
      _selectedEmotion = exp.emotion;
      _memoController.text = exp.memo;
      _existingImagePath = exp.imagePath;
    }

    _loadDbCategories();
  }

  Future<void> _loadDbCategories() async {
    final dbCats = await DatabaseHelper.instance.getCategories();
    setState(() {
      _categories = dbCats.toSet().toList();

      if (_categories.isEmpty) {
        _categories.add('기타');
      }

      if (_selectedCategory != null && !_categories.contains(_selectedCategory)) {
        _categories.add(_selectedCategory!);
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);

      if (pickedFile != null) {
        setState(() {
          _imageFile = pickedFile;
          _existingImagePath = null;
        });
      }
    } catch (e) {
      debugPrint('이미지 선택 에러: $e');
    }
  }

  // 💡 [핵심 수정] 파일 이름이 겹치지 않도록 현재 시간을 이용해 고유한 파일명 생성
  Future<String> _saveImagePermanently(String temporaryPath) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final String fileExtension = p.extension(temporaryPath); // 확장자 추출 (예: .jpg)
      final String uniqueFileName = '${DateTime.now().millisecondsSinceEpoch}$fileExtension'; // 고유한 이름 생성
      final String permanentPath = p.join(directory.path, uniqueFileName);

      final tempFile = File(temporaryPath);
      final permanentFile = await tempFile.copy(permanentPath);

      return permanentFile.path;
    } catch (e) {
      debugPrint('이미지 저장 복사 에러: $e');
      // 복사에 실패하더라도 앱이 멈추지 않고 원본 경로를 사용하게끔 처리
      return temporaryPath;
    }
  }

  void _onCompletePressed() async {
    if (_isSaving) return;

    String priceText = _priceController.text.replaceAll(',', '').trim();
    final RegExp numRegExp = RegExp(r'^\d+$');

    if (priceText.isEmpty || !numRegExp.hasMatch(priceText)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('금액을 정확하게 입력해 주세요.'),
          backgroundColor: Colors.redAccent,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    // 💡 [핵심 수정] 알 수 없는 에러가 났을 때 화면이 멈추지 않도록 catch 추가
    try {
      final int price = int.parse(priceText);
      final String currentDate = widget.expenseToEdit?.date ?? DateFormat('yyyy-MM-dd').format(DateTime.now());

      String? finalImagePath = _existingImagePath;

      if (_imageFile != null) {
        finalImagePath = await _saveImagePermanently(_imageFile!.path);
      }

      final expense = Expense(
        id: widget.expenseToEdit?.id,
        name: _nameController.text.isEmpty ? '(이름없음)' : _nameController.text,
        price: price,
        category: _selectedCategory ?? _categories.first,
        emotion: _selectedEmotion,
        imagePath: finalImagePath,
        memo: _memoController.text,
        date: currentDate,
      );

      Expense finalSavedExpense;

      if (widget.expenseToEdit == null) {
        final insertedId = await DatabaseHelper.instance.insertExpense(expense);
        finalSavedExpense = Expense(
          id: insertedId,
          name: expense.name,
          price: expense.price,
          category: expense.category,
          emotion: expense.emotion,
          imagePath: expense.imagePath,
          memo: expense.memo,
          date: expense.date,
        );
      } else {
        await DatabaseHelper.instance.updateExpense(expense);
        finalSavedExpense = expense;
      }

      if (!mounted) return;

      final prefs = await SharedPreferences.getInstance();
      final bool isNotificationOn = prefs.getBool('isNotificationOn') ?? true;

      if (isNotificationOn) {
        final int budgetAmount = prefs.getInt('budgetAmount') ?? 300000;
        final int warningAmount = prefs.getInt('warningAmount') ?? 500000;

        final currentMonthStr = DateFormat('yyyy-MM').format(DateTime.now());
        final allExpenses = await DatabaseHelper.instance.getAllExpenses();
        final monthExpenses = allExpenses.where((e) => e.date.startsWith(currentMonthStr));
        final int totalSpent = monthExpenses.fold(0, (sum, e) => sum + e.price);

        final int remaining = budgetAmount - totalSpent;

        String? alertMessage;
        Color alertColor = Colors.blueAccent;

        if (remaining < 0) {
          alertMessage = '🚨 예산을 초과했습니다! 지출을 줄여보세요!';
          alertColor = Colors.redAccent;
        } else if (remaining <= 10000) {
          alertMessage = '⚠️ 예산이 1만 원 이하 남았습니다!';
          alertColor = Colors.deepOrangeAccent;
        } else if (remaining <= 50000) {
          alertMessage = '⚠️ 예산이 5만 원 이하 남았습니다.';
          alertColor = Colors.orangeAccent;
        } else if (remaining <= 100000) {
          alertMessage = '💡 예산이 10만 원 이하 남았습니다.';
          alertColor = Colors.amber[700]!;
        }

        if (alertMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(alertMessage, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white)),
              backgroundColor: alertColor,
              duration: const Duration(seconds: 4),
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.only(bottom: 20, left: 16, right: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }

        if (totalSpent >= warningAmount) {
          final NumberFormat currencyFormat = NumberFormat('#,###');

          NotificationHelper().showNotification(
            title: '🚨 지출 경고 기준 초과!',
            body: '이번 달 총 지출이 ${currencyFormat.format(totalSpent)}원입니다. 설정하신 경고 금액(${currencyFormat.format(warningAmount)}원)을 넘어섰습니다!',
          );
        }
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => HistoryDetailScreen(expense: finalSavedExpense),
        ),
      ).then((_) {
        if (mounted) {
          Navigator.pop(context, true);
        }
      });

    } catch (e) {
      // 💡 에러 발생 시 앱이 조용히 멈추지 않고 사용자에게 팝업으로 알려주기
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('저장 중 오류가 발생했습니다: $e'),
            backgroundColor: Colors.redAccent,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('SavingShot', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(hintText: '(이름없음)', border: InputBorder.none),
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: 'n,nnn원', border: InputBorder.none),
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(border: Border.all(color: Colors.black)),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      hint: const Text('카테고리', style: TextStyle(fontSize: 14)),
                      value: _selectedCategory,
                      isDense: true,
                      onChanged: (String? newValue) => setState(() => _selectedCategory = newValue),
                      items: _categories.map((String value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _buildEmotionPopup(),
              ],
            ),
            const SizedBox(height: 20),

            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 250,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.black),
                  color: Colors.grey[200],
                ),
                child: _buildImageWidget(),
              ),
            ),

            const SizedBox(height: 20),

            TextField(
              controller: _memoController,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: '이곳에 내용을 입력',
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.black)),
                focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.black)),
              ),
            ),
            const SizedBox(height: 20),

            Align(
              alignment: Alignment.centerRight,
              child: InkWell(
                onTap: _isSaving ? null : _onCompletePressed,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(border: Border.all(color: _isSaving ? Colors.grey : Colors.black, width: 1.5)),
                  child: _isSaving
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                      : const Text('완료', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildImageWidget() {
    if (_imageFile != null) {
      return Image.file(
        File(_imageFile!.path),
        fit: BoxFit.cover,
        width: double.infinity,
      );
    }
    else if (_existingImagePath != null && !_existingImagePath!.startsWith('http')) {
      return Image.file(
        File(_existingImagePath!),
        fit: BoxFit.cover,
        width: double.infinity,
      );
    }
    else {
      return const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_photo_alternate, size: 40, color: Colors.black54),
          SizedBox(height: 8),
          Text('사진 추가', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black54)),
        ],
      );
    }
  }

  Widget _buildEmotionPopup() {
    return PopupMenuButton<String>(
      initialValue: _selectedEmotion,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.black)),
        child: Text(_selectedEmotion, style: const TextStyle(fontSize: 20)),
      ),
      onSelected: (String newValue) => setState(() => _selectedEmotion = newValue),
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        const PopupMenuItem<String>(value: '😊', child: Text('😊 만족스러움')),
        const PopupMenuItem<String>(value: '😐', child: Text('😐 그럭저럭')),
        const PopupMenuItem<String>(value: '😭', child: Text('😭 불만족')),
      ],
    );
  }
}