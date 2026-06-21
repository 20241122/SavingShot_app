class Expense {
  final int? id; // DB에서 자동 생성되는 고유 ID
  final String name; // 품목명
  final int price; // 금액
  final String category; // 카테고리
  final String emotion; // 감정 이모티콘
  final String? imagePath; // 사진 파일 경로 (없을 수도 있으므로 null 허용)
  final String memo; // 메모
  final String date; // 소비 날짜

  Expense({
    this.id,
    required this.name,
    required this.price,
    required this.category,
    required this.emotion,
    this.imagePath,
    required this.memo,
    required this.date,
  });

  // DB에 넣기 위해 Map 형태로 변환 (insert 할 때 사용)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'category': category,
      'emotion': emotion,
      'imagePath': imagePath,
      'memo': memo,
      'date': date,
    };
  }

  // DB에서 꺼내온 Map 데이터를 Expense 객체로 변환 (select 할 때 사용)
  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'],
      name: map['name'],
      price: map['price'],
      category: map['category'],
      emotion: map['emotion'],
      imagePath: map['imagePath'],
      memo: map['memo'],
      date: map['date'],
    );
  }
}