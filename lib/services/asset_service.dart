import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/asset_model.dart';

class AssetService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Get assets assigned to the current user
  Future<List<AssetModel>> getUserAssets(String userId) async {
    try {
      final response = await _supabase
          .from('assets')
          .select()
          .eq('assigned_to', userId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => AssetModel.fromJson(json))
          .toList();
    } catch (e) {
      debugPrint('Error fetching user assets: $e');
      rethrow;
    }
  }

  /// Get all available assets (for admins)
  Future<List<AssetModel>> getAllAssets() async {
    try {
      final response = await _supabase
          .from('assets')
          .select()
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => AssetModel.fromJson(json))
          .toList();
    } catch (e) {
      debugPrint('Error fetching all assets: $e');
      rethrow;
    }
  }

  /// Get available assets (not assigned)
  Future<List<AssetModel>> getAvailableAssets() async {
    try {
      final response = await _supabase
          .from('assets')
          .select()
          .eq('status', 'available')
          .isFilter('assigned_to', null)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => AssetModel.fromJson(json))
          .toList();
    } catch (e) {
      debugPrint('Error fetching available assets: $e');
      // Fallback: Get all assets and filter in code
      try {
        final allAssets = await getAllAssets();
        return allAssets.where((a) => 
          a.status == AssetStatus.available && a.assignedTo == null
        ).toList();
      } catch (e2) {
        rethrow;
      }
    }
  }

  /// Create a new asset (admin only)
  Future<AssetModel> createAsset(AssetModel asset) async {
    try {
      debugPrint('Creating asset: ${asset.toJson()}');
      
      final response = await _supabase
          .from('assets')
          .insert(asset.toJson())
          .select()
          .single();

      debugPrint('Asset created: $response');
      return AssetModel.fromJson(response);
    } catch (e) {
      debugPrint('Error creating asset: $e');
      rethrow;
    }
  }

  /// Assign an asset to a user (admin only)
  Future<void> assignAsset(String assetId, String userId) async {
    try {
      await _supabase
          .from('assets')
          .update({
            'assigned_to': userId,
            'status': 'assigned',
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', assetId);
    } catch (e) {
      debugPrint('Error assigning asset: $e');
      rethrow;
    }
  }

  /// Unassign an asset (admin only)
  Future<void> unassignAsset(String assetId) async {
    try {
      await _supabase
          .from('assets')
          .update({
            'assigned_to': null,
            'status': 'available',
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', assetId);
    } catch (e) {
      debugPrint('Error unassigning asset: $e');
      rethrow;
    }
  }
}
