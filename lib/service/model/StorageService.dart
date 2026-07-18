import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:uuid/uuid.dart';

class CloudinaryService {
  /// Cloudinary settings from `.env` (unsigned upload preset).
  static String get cloudName => dotenv.env['CLOUDINARY_CLOUD_NAME']?.trim() ?? '';
  static String get uploadPreset =>
      dotenv.env['CLOUDINARY_UPLOAD_PRESET']?.trim() ?? '';

  static String get cloudinaryUrl =>
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload';
  static String get cloudinaryVideoUrl =>
      'https://api.cloudinary.com/v1_1/$cloudName/video/upload';
  static String get cloudinaryAutoUrl =>
      'https://api.cloudinary.com/v1_1/$cloudName/auto/upload';
  static String get cloudinaryRawUrl =>
      'https://api.cloudinary.com/v1_1/$cloudName/raw/upload';

  static Future<String> uploadImageToCloudinary(File imageFile) async {
    try {
      if (!await imageFile.exists()) {
        throw Exception('image is not exist');
      }

      var request = http.MultipartRequest('POST', Uri.parse(cloudinaryUrl));

      request.files.add(await http.MultipartFile.fromPath('file', imageFile.path));

      request.fields['upload_preset'] = uploadPreset;

      var response = await request.send();

      if (response.statusCode == 200) {
        var responseBody = await response.stream.bytesToString();
        var jsonResponse = jsonDecode(responseBody);

        String imageUrl = jsonResponse['secure_url'];
        return imageUrl;
      } else {
        throw Exception('فشل في رفع الصورة إلى Cloudinary. رمز الاستجابة: ${response.statusCode}');
      }
    } catch (e) {
      print('خطأ: $e');
      throw Exception('فشل في رفع الصورة إلى Cloudinary');
    }
  }

  static Future<String> uploadVideoToCloudinary(File videoFile) async {
    try {
      if (!await videoFile.exists()) {
        throw Exception('video is not exist');
      }

      final request = http.MultipartRequest(
        'POST',
        Uri.parse(cloudinaryVideoUrl),
      );
      request.files.add(
        await http.MultipartFile.fromPath('file', videoFile.path),
      );
      request.fields['upload_preset'] = uploadPreset;

      final response = await request.send();

      if (response.statusCode == 200) {
        final responseBody = await response.stream.bytesToString();
        final jsonResponse = jsonDecode(responseBody);
        return jsonResponse['secure_url'] as String;
      }

      throw Exception(
        'فشل في رفع الفيديو إلى Cloudinary. رمز الاستجابة: ${response.statusCode}',
      );
    } catch (e) {
      print('خطأ: $e');
      throw Exception('فشل في رفع الفيديو إلى Cloudinary');
    }
  }

  static Future<String> uploadPdfToCloudinary(File pdfFile) async {
    return uploadFileToCloudinary(pdfFile);
  }

  /// Uploads PDFs, docs, or images. Uses Cloudinary `auto`, then `raw` fallback.
  static Future<String> uploadFileToCloudinary(File file) async {
    if (!await file.exists()) {
      throw Exception('الملف غير موجود');
    }

    Future<String> postTo(String endpoint) async {
      final request = http.MultipartRequest('POST', Uri.parse(endpoint));
      request.files.add(await http.MultipartFile.fromPath('file', file.path));
      request.fields['upload_preset'] = uploadPreset;

      final response = await request.send();
      final body = await response.stream.bytesToString();
      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(body) as Map<String, dynamic>;
        final url = jsonResponse['secure_url']?.toString();
        if (url == null || url.isEmpty) {
          throw Exception('لم يتم إرجاع رابط الملف من Cloudinary');
        }
        return url;
      }
      throw Exception(
        'فشل رفع الملف إلى Cloudinary (${response.statusCode}): $body',
      );
    }

    try {
      return await postTo(cloudinaryAutoUrl);
    } catch (_) {
      return await postTo(cloudinaryRawUrl);
    }
  }
}



class StorageService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;


  static Future<String> uploadProfilePicture(File imageFile, String userId) async {
    try {

      String imageUrl = await CloudinaryService.uploadImageToCloudinary(imageFile);

      await _firestore.collection('users').doc(userId).update({
        'profilePicture': imageUrl,
      });

      return imageUrl;
    } catch (e) {
      print("خطأ: $e");
      throw Exception("فشل في رفع الصورة إلى Firestore");
    }
  }


  static Future<String> uploadPostPicture(File imageFile, String userId) async {
    try {
      // توليد معرف فريد للصورة
      String uniquePhotoId = Uuid().v4();

      // رفع الصورة إلى Cloudinary
      String imageUrl = await CloudinaryService.uploadImageToCloudinary(imageFile);

      // تخزين رابط الصورة في Firestore داخل مجموعة 'posts' للمستخدم
      await _firestore.collection('users').doc(userId).collection('posts').add({
        'imageUrl': imageUrl,
        'timestamp': FieldValue.serverTimestamp(),
        'uniquePhotoId': uniquePhotoId,
      }
      );

      return imageUrl;
    } catch (e) {
      print("خطأ: $e");
      throw Exception("فشل في رفع صورة المنشور إلى Cloudinary وتخزين الرابط في Firestore");
    }
  }

  static Future<String> uploadUniversityPicture(File imageFile, String universityId) async {
    try {
      String uniquePhotoId = Uuid().v4();

      String imageUrl = await CloudinaryService.uploadImageToCloudinary(imageFile);

      // تخزين الصورة في وثيقة الجامعة
      await _firestore.collection('universities').doc(universityId).update({
        'university_picture': imageUrl,
        'timestamp': FieldValue.serverTimestamp(),
        'uniquePhotoId': uniquePhotoId,
      });

      return imageUrl;
    } catch (e) {
      print("خطأ: $e");
      throw Exception("فشل في رفع صورة الجامعة إلى Cloudinary وتحديث Firestore");
    }
  }


  static Future<String> uploadPdf(File pdfFile, String userId) async {
    try {
      String uniquePdfId = Uuid().v4();

      String pdfUrl = await CloudinaryService.uploadPdfToCloudinary(pdfFile);

      await _firestore.collection('users').doc(userId).collection('books').add({
        'pdfUrl': pdfUrl,
        'timestamp': FieldValue.serverTimestamp(),
        'uniquePdfId': uniquePdfId,
      });

      return pdfUrl;
    } catch (e) {
      print("خطأ: $e");
      throw Exception("فشل في رفع pdf المنشور إلى Cloudinary وتخزين الرابط في Firestore");
    }
  }

}