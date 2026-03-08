import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/models/certificate_model.dart';
import 'package:mutemate/utils/responsive_helper.dart';
import 'package:mutemate/services/certificate_service.dart';
import 'package:intl/intl.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:share_plus/share_plus.dart';
import 'package:cross_file/cross_file.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

class CertificatesScreen extends StatefulWidget {
  static const String routeName = '/certificates';
  const CertificatesScreen({super.key});

  @override
  State<CertificatesScreen> createState() => _CertificatesScreenState();
}

class _CertificatesScreenState extends State<CertificatesScreen> {
  List<CertificateModel> _certificates = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCertificates();
  }

  Future<void> _loadCertificates() async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null) {
        if (mounted) {
          setState(() => _isLoading = false);
        }
        return;
      }

      final certificates = await RewardService.getUserCertificates(user.id);

      if (mounted) {
        setState(() {
          _certificates = certificates;
          _isLoading = false;
        });
      }
    } catch (e) {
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
        title: Text('Certificates', style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showTestCertificateDialog,
        backgroundColor: Colors.purple,
        icon: const Icon(Icons.science),
        label: const Text('Test Certificate'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _certificates.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.card_membership, size: 80, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text(
                        'No certificates yet',
                        style: GoogleFonts.nunito(
                          fontSize: 18,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Complete achievements to earn certificates!',
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _certificates.length,
                  itemBuilder: (context, index) {
                    final certificate = _certificates[index];
                    return _buildCertificateCard(certificate);
                  },
                ),
    );
  }

  Widget _buildCertificateCard(CertificateModel certificate) {
    IconData icon;
    Color color;

    switch (certificate.certificateType) {
      case 'badge':
        icon = Icons.military_tech;
        color = Colors.blue;
        break;
      case 'title':
        icon = Icons.emoji_events;
        color = Colors.amber;
        break;
      case 'milestone':
        icon = Icons.flag;
        color = Colors.green;
        break;
      case 'course_completion':
        icon = Icons.school;
        color = Colors.purple;
        break;
      default:
        icon = Icons.card_membership;
        color = Colors.grey;
    }

    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: () => _showCertificateDetails(certificate),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 30, color: color),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      certificate.certificateName,
                      style: GoogleFonts.nunito(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    if (certificate.description != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        certificate.description!,
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      'Issued: ${_formatDate(certificate.issuedAt)}',
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  void _showCertificateDetails(CertificateModel certificate) {
    IconData icon;
    Color color;

    switch (certificate.certificateType) {
      case 'badge':
        icon = Icons.military_tech;
        color = Colors.blue;
        break;
      case 'title':
        icon = Icons.emoji_events;
        color = Colors.amber;
        break;
      case 'milestone':
        icon = Icons.flag;
        color = Colors.green;
        break;
      case 'course_completion':
        icon = Icons.school;
        color = Colors.purple;
        break;
      default:
        icon = Icons.card_membership;
        color = Colors.grey;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          certificate.certificateName,
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 60, color: color),
            ),
            const SizedBox(height: 16),
            if (certificate.description != null) ...[
              Text(
                certificate.description!,
                style: GoogleFonts.nunito(),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
            ],
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Text(
                    'Certificate Type',
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  Text(
                    certificate.certificateType.toUpperCase(),
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Issued Date',
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  Text(
                    _formatDate(certificate.issuedAt),
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showTestCertificateDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Test Certificate Generation',
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.workspace_premium,
              size: 60,
              color: Colors.purple,
            ),
            const SizedBox(height: 16),
            Text(
              'Generate a test certificate with your name and today\'s date.',
              style: GoogleFonts.nunito(),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'The certificate will be ready to share!',
              style: GoogleFonts.nunito(
                fontSize: 12,
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () => _generateTestCertificate(),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
            icon: const Icon(Icons.download),
            label: const Text('Download'),
          ),
        ],
      ),
    );
  }

  Future<void> _generateTestCertificate() async {
    // Close the dialog
    Navigator.pop(context);

    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      // Get current user name
      final user = SupabaseService.currentUser;
      final userProfile = await SupabaseService.getCurrentUserProfile();
      final childName = userProfile?.name ?? 'Student';

      // Get today's date
      final date = DateFormat('MMMM dd, yyyy').format(DateTime.now());

      // Generate certificate
      final imageBytes = await CertificateService.generateCertificate(
        childName,
        date,
      );

      // Close loading indicator
      if (mounted) Navigator.pop(context);

      // For mobile, save and share the certificate
      if (!kIsWeb) {
        // Save file to temporary directory
        final directory = await getTemporaryDirectory();
        final filePath = '${directory.path}/certificate_${DateTime.now().millisecondsSinceEpoch}.png';
        final file = File(filePath);
        await file.writeAsBytes(imageBytes);

        // Share the file
        await Share.shareXFiles(
          [XFile(filePath)],
          text: 'My Certificate - $childName',
        );
      }

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              kIsWeb 
                ? 'Certificate generated successfully! Check your downloads.'
                : 'Certificate generated successfully! Share it with others.',
              style: GoogleFonts.nunito(),
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      // Close loading indicator
      if (mounted) Navigator.pop(context);

      // Show error message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: ${e.toString()}',
              style: GoogleFonts.nunito(),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}

