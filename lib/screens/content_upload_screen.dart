import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/utils/responsive_helper.dart';

class ContentUploadScreen extends StatefulWidget {
  static const String routeName = '/content-upload';
  const ContentUploadScreen({super.key});

  @override
  State<ContentUploadScreen> createState() => _ContentUploadScreenState();
}

class _ContentUploadScreenState extends State<ContentUploadScreen> {
  // --- Dummy Data ---
  final List<String> _images = ['hello_sign.jpg', 'water_sign.jpg', 'family_sign.jpg'];
  final List<String> _videos = ['greeting_lesson.mp4', 'food_lesson.mp4'];
  final List<String> _audio = ['hello_pronunciation.mp3', 'water_pronunciation.mp3'];
  // --- End of Dummy Data ---

  void _showUploadSnackbar(String type) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Simulating upload for new $type...')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = const Color(0xFF2C3E50);

    return DefaultTabController(
      length: 3, // The number of tabs
      child: Scaffold(
        backgroundColor: const Color(0xFFECF0F1),
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text('Content Management', style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.image_outlined), text: 'Images'),
              Tab(icon: Icon(Icons.video_collection_outlined), text: 'Videos'),
              Tab(icon: Icon(Icons.audiotrack_outlined), text: 'Audio'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildImageGrid(),
            _buildVideoList(),
            _buildAudioList(),
          ],
        ),
      ),
    );
  }

  // Widget for the Images Tab
  Widget _buildImageGrid() {
    return GridView.builder(
      padding: ResponsiveHelper.responsivePadding(context),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: ResponsiveHelper.responsiveGridCount(
          context,
          mobile: 3,
          tablet: 4,
          desktop: 5,
        ),
        crossAxisSpacing: ResponsiveHelper.responsiveSpacing(
          context,
          mobile: 12,
          tablet: 16,
          desktop: 20,
        ),
        mainAxisSpacing: ResponsiveHelper.responsiveSpacing(
          context,
          mobile: 12,
          tablet: 16,
          desktop: 20,
        ),
      ),
      itemCount: _images.length + 1, // +1 for the upload button
      itemBuilder: (context, index) {
        if (index == _images.length) {
          return _buildUploadCard(
            label: 'Upload Image',
            icon: Icons.add_photo_alternate_outlined,
            onTap: () => _showUploadSnackbar('Image'),
          );
        }
        final image = _images[index];
        return Card(
          clipBehavior: Clip.antiAlias,
          child: GridTile(
            footer: GridTileBar(
              backgroundColor: Colors.black45,
              title: Text(image, style: const TextStyle(fontSize: 10)),
              trailing: const Icon(Icons.delete_outline, color: Colors.white, size: 18),
            ),
            child: const Icon(Icons.image, size: 40, color: Colors.grey),
          ),
        );
      },
    );
  }

  // Widget for the Videos Tab
  Widget _buildVideoList() {
    return _buildAssetList(
      assetList: _videos,
      assetTypeLabel: 'Video',
      icon: Icons.video_collection_outlined,
      iconColor: Colors.red.shade700,
    );
  }

  // Widget for the Audio Tab
  Widget _buildAudioList() {
    return _buildAssetList(
      assetList: _audio,
      assetTypeLabel: 'Audio',
      icon: Icons.audiotrack_outlined,
      iconColor: Colors.blue.shade700,
    );
  }

  // Reusable widget for list-based asset tabs
  Widget _buildAssetList({
    required List<String> assetList,
    required String assetTypeLabel,
    required IconData icon,
    required Color iconColor,
  }) {
    return ListView.builder(
      padding: const EdgeInsets.all(8.0),
      itemCount: assetList.length + 1, // +1 for the upload button
      itemBuilder: (context, index) {
        if (index == 0) {
          // First item is the upload button
          return Card(
            child: ListTile(
              leading: Icon(Icons.upload, color: iconColor),
              title: Text('Upload New $assetTypeLabel'),
              onTap: () => _showUploadSnackbar(assetTypeLabel),
            ),
          );
        }
        final asset = assetList[index - 1];
        return Card(
          child: ListTile(
            leading: Icon(icon, color: iconColor),
            title: Text(asset),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () {},
            ),
          ),
        );
      },
    );
  }

  // Reusable card for the upload button in the grid
  Widget _buildUploadCard({required String label, required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Card(
        color: Colors.grey.shade200,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.grey.shade700, size: 30),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}