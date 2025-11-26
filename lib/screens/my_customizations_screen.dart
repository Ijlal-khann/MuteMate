import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/services/shop_service.dart';
import 'package:mutemate/models/avatar_models.dart';
import 'package:mutemate/utils/responsive_helper.dart';

class MyCustomizationsScreen extends StatefulWidget {
  static const String routeName = '/my-customizations';
  
  const MyCustomizationsScreen({super.key});

  @override
  State<MyCustomizationsScreen> createState() => _MyCustomizationsScreenState();
}

class _MyCustomizationsScreenState extends State<MyCustomizationsScreen> {
  List<ShopItemModel> _purchasedItems = [];
  Map<String, List<ShopItemModel>> _itemsByCategory = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPurchasedItems();
  }

  Future<void> _loadPurchasedItems() async {
    setState(() => _isLoading = true);
    
    try {
      final user = SupabaseService.currentUser;
      if (user == null) return;

      // Get user's inventory (purchased items)
      final inventory = await ShopService.getUserInventory(user.id);
      
      // Get all shop items
      final allItems = await ShopService.getAllShopItems();
      
      // Filter to only items in inventory
      final purchasedItemIds = inventory.map((inv) => inv.itemId).toSet();
      final purchased = allItems.where((item) => purchasedItemIds.contains(item.id)).toList();
      
      // Filter to only Fluttermoji customization items (categories: Hair, Eyes, Mouth, Skin Tone, Accessories)
      final customizationItems = purchased.where((item) {
        final category = item.categoryDetails?.name.toLowerCase() ?? '';
        return category.contains('hair') || 
               category.contains('eye') || 
               category.contains('mouth') ||
               category.contains('skin') ||
               category.contains('accessory');
      }).toList();

      // Group by category
      final grouped = <String, List<ShopItemModel>>{};
      for (var item in customizationItems) {
        final category = item.categoryDetails?.name ?? 'Other';
        grouped.putIfAbsent(category, () => []).add(item);
      }

      if (mounted) {
        setState(() {
          _purchasedItems = customizationItems;
          _itemsByCategory = grouped;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading purchased items: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: Text(
          'My Customizations',
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _purchasedItems.isEmpty
              ? _buildEmptyState()
              : _buildCustomizationsList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.shopping_bag_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No Customizations Yet',
            style: GoogleFonts.nunito(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Purchase customization items\nfrom the Shop to see them here!',
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 32),
          FilledButton.icon(
            onPressed: () => Navigator.pushNamed(context, '/shop'),
            icon: const Icon(Icons.store),
            label: const Text('Go to Shop'),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.purple,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomizationsList() {
    final categories = _itemsByCategory.keys.toList()..sort();

    return ListView.builder(
      padding: ResponsiveHelper.responsivePadding(context),
      itemCount: categories.length,
      itemBuilder: (context, categoryIndex) {
        final category = categories[categoryIndex];
        final items = _itemsByCategory[category] ?? [];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category header
            Padding(
              padding: EdgeInsets.only(bottom: 12, top: categoryIndex > 0 ? 24 : 0),
              child: Text(
                category,
                style: GoogleFonts.nunito(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
            ),
            // Items grid
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: ResponsiveHelper.responsiveGridCount(
                  context,
                  mobile: 2,
                  tablet: 3,
                  desktop: 4,
                ),
                crossAxisSpacing: ResponsiveHelper.responsiveSpacing(
                  context,
                  mobile: 10,
                  tablet: 12,
                  desktop: 16,
                ),
                mainAxisSpacing: ResponsiveHelper.responsiveSpacing(
                  context,
                  mobile: 10,
                  tablet: 12,
                  desktop: 16,
                ),
                childAspectRatio: 0.8,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) {
                return _buildCustomizationCard(items[index]);
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildCustomizationCard(ShopItemModel item) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.green.shade300, width: 2),
      ),
      child: Padding(
        padding: ResponsiveHelper.responsivePadding(context),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: Colors.purple.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _getIconForCategory(item.categoryDetails?.name ?? ''),
                size: 35,
                color: Colors.purple.shade600,
              ),
            ),
            const SizedBox(height: 12),
            // Name
            Text(
              item.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            // Purchased badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check, color: Colors.white, size: 14),
                  const SizedBox(width: 4),
                  Text(
                    'Owned',
                    style: GoogleFonts.nunito(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getIconForCategory(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('hair')) return Icons.content_cut;
    if (lower.contains('eye')) return Icons.visibility;
    if (lower.contains('mouth')) return Icons.sentiment_satisfied;
    if (lower.contains('skin')) return Icons.palette;
    if (lower.contains('accessory')) return Icons.star;
    return Icons.shopping_bag;
  }
}

