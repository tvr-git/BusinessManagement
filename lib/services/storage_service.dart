import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';

class StorageService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final ImagePicker _imagePicker = ImagePicker();

  Future<String?> uploadProfilePhoto(String userId, XFile imageFile) async {
    try {
      debugPrint('Starting profile photo upload for user: $userId');
      final fileExtension = imageFile.path.split('.').last.toLowerCase();
      final fileName = '$userId/profile_${DateTime.now().millisecondsSinceEpoch}.$fileExtension';
      
      debugPrint('File name: $fileName');
      debugPrint('File size: ${await imageFile.length()} bytes');
      
      final fileBytes = await imageFile.readAsBytes();
      
      // Determine content type based on extension
      String contentType = 'image/jpeg';
      if (fileExtension == 'png') {
        contentType = 'image/png';
      } else if (fileExtension == 'gif') {
        contentType = 'image/gif';
      } else if (fileExtension == 'webp') {
        contentType = 'image/webp';
      }
      
      debugPrint('Uploading to bucket: profile-photos');
      debugPrint('Content type: $contentType');
      
      await _supabase.storage
          .from('profile-photos')
          .uploadBinary(fileName, fileBytes, fileOptions: FileOptions(
            contentType: contentType,
            upsert: true,
          ));

      debugPrint('Upload successful, getting public URL...');
      final publicUrl = _supabase.storage
          .from('profile-photos')
          .getPublicUrl(fileName);

      debugPrint('Public URL: $publicUrl');
      return publicUrl;
    } catch (e) {
      debugPrint('Error uploading profile photo: $e');
      debugPrint('Error type: ${e.runtimeType}');
      if (e.toString().contains('Bucket not found')) {
        throw Exception('Storage bucket "profile-photos" not found. Please create it in Supabase Storage settings.');
      } else if (e.toString().contains('new row violates row-level security')) {
        throw Exception('Permission denied. Please check storage bucket policies.');
      }
      throw Exception('Failed to upload image: $e');
    }
  }

  Future<XFile?> pickImage({ImageSource source = ImageSource.gallery}) async {
    try {
      final image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 800,
        maxHeight: 800,
      );
      return image;
    } catch (e) {
      throw Exception('Failed to pick image: $e');
    }
  }
}
