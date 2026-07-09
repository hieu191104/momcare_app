import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http_parser/http_parser.dart';
import '../network/api_client.dart';

class UploadService {
  final ApiClient _apiClient;
  final ImagePicker _picker = ImagePicker();

  UploadService(this._apiClient);

  /// Picks an image from the gallery or camera and uploads it.
  /// Returns the uploaded image URL or null if cancelled.
  Future<String?> pickAndUploadImage({required ImageSource source, String folder = 'momcare'}) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );

      if (pickedFile == null) return null;

      final File file = File(pickedFile.path);
      final String fileName = pickedFile.name;

      final String ext = fileName.split('.').last.toLowerCase();
      String mimeType = 'image/jpeg';
      if (ext == 'png') {
        mimeType = 'image/png';
      } else if (ext == 'webp') {
        mimeType = 'image/webp';
      }

      final FormData formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          file.path,
          filename: fileName,
          contentType: MediaType.parse(mimeType),
        ),
      });

      final response = await _apiClient.uploadFile(
        '/upload/image?folder=$folder',
        formData: formData,
        requireAuth: true,
      );

      var data = response.data;
      if (data is String) {
        try {
          data = jsonDecode(data);
        } catch (_) {}
      }

      if (data is Map<String, dynamic>) {
        if (data['success'] == true) {
          return data['data'] as String?;
        } else {
          throw Exception(data['message'] ?? 'Upload thất bại.');
        }
      }
      return null;
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    } catch (e) {
      throw Exception('Lỗi khi tải ảnh lên: $e');
    }
  }

  /// Picks multiple images from the gallery.
  Future<List<File>> pickMultipleImages() async {
    try {
      final List<XFile> pickedFiles = await _picker.pickMultiImage(
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );
      return pickedFiles.map((xFile) => File(xFile.path)).toList();
    } catch (e) {
      throw Exception('Lỗi khi chọn ảnh: $e');
    }
  }

  /// Uploads a single file to Cloudinary.
  /// Returns the uploaded image URL.
  Future<String> uploadImageFile(File file, {String folder = 'momcare'}) async {
    try {
      final String fileName = file.path.split(RegExp(r'[/\\]')).last;

      final String ext = fileName.split('.').last.toLowerCase();
      String mimeType = 'image/jpeg';
      if (ext == 'png') {
        mimeType = 'image/png';
      } else if (ext == 'webp') {
        mimeType = 'image/webp';
      }

      final FormData formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          file.path,
          filename: fileName,
          contentType: MediaType.parse(mimeType),
        ),
      });

      final response = await _apiClient.uploadFile(
        '/upload/image?folder=$folder',
        formData: formData,
        requireAuth: true,
      );

      var data = response.data;
      if (data is String) {
        try {
          data = jsonDecode(data);
        } catch (_) {}
      }

      if (data is Map<String, dynamic>) {
        if (data['success'] == true) {
          final url = data['data'] as String?;
          if (url != null) {
            return url;
          }
        }
        throw Exception(data['message'] ?? 'Upload thất bại.');
      }
      throw Exception('Định dạng dữ liệu phản hồi không hợp lệ.');
    } on DioException catch (e) {
      throw Exception(e.userMessage);
    } catch (e) {
      throw Exception('Lỗi khi tải ảnh lên: $e');
    }
  }
}
