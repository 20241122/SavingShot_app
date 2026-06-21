import 'package:image_picker/image_picker.dart';

final picker = ImagePicker();
XFile? image; // 카메라로 촬영한 이미지를 저장할 변수
List<XFile?> images = []; // 가져온 사진들을 보여주기 위한 변수