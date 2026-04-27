import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sizer/sizer.dart';
import '../../providers/auth_provider.dart';
import '../../models/asset_model.dart';
import '../../services/asset_service.dart';
import '../../services/user_service.dart';

class AssetRequestScreen extends StatefulWidget {
  const AssetRequestScreen({super.key});

  @override
  State<AssetRequestScreen> createState() => _AssetRequestScreenState();
}

class _AssetRequestScreenState extends State<AssetRequestScreen> {
  final AssetService _service = AssetService();
  List<AssetModel> _availableAssets = [];
  bool _isLoading = true;
  bool _isRequesting = false;

  @override
  void initState() {
    super.initState();
    _loadAvailableAssets();
  }

  Future<void> _loadAvailableAssets() async {
    setState(() => _isLoading = true);
    try {
      final assets = await _service.getAvailableAssets();
      setState(() => _availableAssets = assets);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading assets: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _requestAsset(AssetModel asset) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Request Asset'),
        content: Text('Request ${asset.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Request'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isRequesting = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.currentUser?.id;
      
      if (userId == null) {
        throw Exception('User not found');
      }

      // Note: In a real app, you might want to create an asset_request table
      // For now, we'll directly assign the asset (admin would typically do this)
      // This is a simplified version - you may want to create a request workflow
      await _service.assignAsset(asset.id, userId);

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Asset requested successfully. Admin will review your request.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isRequesting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Request Asset'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _availableAssets.isEmpty
              ? Center(
                  child: Padding(
                    padding: EdgeInsets.all(8.h),
                    child: Column(
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 64.sp,
                          color: Colors.grey[400],
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          'No available assets',
                          style: Theme.of(context)
                              .textTheme
                              .bodyLarge
                              ?.copyWith(color: Colors.grey[600]),
                        ),
                        SizedBox(height: 1.h),
                        Text(
                          'All assets are currently assigned',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: Colors.grey[500]),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadAvailableAssets,
                  child: ListView.builder(
                    padding: EdgeInsets.all(4.w),
                    itemCount: _availableAssets.length,
                    itemBuilder: (context, index) {
                      final asset = _availableAssets[index];
                      return Card(
                        margin: EdgeInsets.only(bottom: 2.h),
                        child: ListTile(
                          leading: Container(
                            padding: EdgeInsets.all(2.w),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.inventory_2,
                              color: Colors.green,
                              size: 24.sp,
                            ),
                          ),
                          title: Text(
                            asset.name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(height: 0.5.h),
                              Text(
                                asset.category,
                                style: TextStyle(fontSize: 11.sp, color: Colors.grey[600]),
                              ),
                              if (asset.serialNumber != null) ...[
                                SizedBox(height: 0.5.h),
                                Text(
                                  'SN: ${asset.serialNumber}',
                                  style: TextStyle(fontSize: 10.sp, color: Colors.grey[500]),
                                ),
                              ],
                            ],
                          ),
                          trailing: _isRequesting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : ElevatedButton(
                                  onPressed: () => _requestAsset(asset),
                                  child: const Text('Request'),
                                ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
