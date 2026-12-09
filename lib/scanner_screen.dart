import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:ai_barcode_scanner/ai_barcode_scanner.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Save website in persistent history
Future<void> saveWebsiteToHistory(String url) async {
  final prefs = await SharedPreferences.getInstance();
  List<String> history = prefs.getStringList('scan_history') ?? [];

  history.remove(url);
  history.insert(0, url);

  await prefs.setStringList('scan_history', history);
}

// Gallery QR code analyzer
Future<void> pickAndScanGallery(BuildContext context) async {
  try {
    final picker = ImagePicker();

    final file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 100,
    );

    if (file == null || !context.mounted) return;

    final bytes = await file.readAsBytes();

    if (bytes.isEmpty) {
      throw Exception('Selected image is empty.');
    }

    final controller = AiBarcodeScannerController(
      autoStart: false,
    );

    try {
      final capture = await controller.analyzeScannerImage(
        ScannerImage.bytes(
          bytes,
          name: file.name,
        ),
        formats: BarcodeFormatSets.qrOnly,
      );

      if (!context.mounted) return;

      final result = capture?.firstRawValue?.trim();

      if (result == null || result.isEmpty) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: const [
                Icon(Icons.qr_code_2_rounded, color: Color(0xFF0F382C)),
                Gap(10),
                Text('QR Code Not Found'),
              ],
            ),
            content: const Text(
              'No QR code could be detected in this image. Please select a clear QR code photo.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK', style: TextStyle(color: Color(0xFF0F382C))),
              ),
            ],
          ),
        );
        return;
      }

      handleQRResult(context, result);
    } finally {
      controller.dispose();
    }
  } catch (e) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Gallery Scan Error: $e'),
        backgroundColor: Colors.red.shade800,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

// Process QR result (Website or Text)
void handleQRResult(BuildContext context, String result) {
  String website = result.trim();

  if (!website.contains('://') &&
      RegExp(r'^[\w-]+(\.[\w-]+)+').hasMatch(website)) {
    website = 'https://$website';
  }

  final uri = Uri.tryParse(website);

  final isWebsite = uri != null &&
      (uri.scheme == 'http' || uri.scheme == 'https') &&
      uri.host.contains('.');

  if (isWebsite) {
    showWebsitePermission(context, website);
  } else {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('QR Code Scanned'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              result,
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.copy, color: Color(0xFF0F382C)),
            tooltip: 'Copy to Clipboard',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: result));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Copied to clipboard'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close', style: TextStyle(color: Color(0xFF0F382C))),
          ),
        ],
      ),
    );
  }
}

// Website launch confirmation dialog
void showWebsitePermission(BuildContext context, String url) {
  showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: const [
          Icon(Icons.language, color: Color(0xFF0F382C)),
          Gap(10),
          Text('Open Website?'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('A website link was found in the QR code:'),
          const Gap(10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: SelectableText(
              url,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F382C),
              ),
            ),
          ),
          const Gap(10),
          const Text('Would you like to open this URL in your browser?'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0F382C),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () async {
            Navigator.pop(dialogContext);

            try {
              final opened = await launchUrl(
                Uri.parse(url),
                mode: LaunchMode.platformDefault,
              );

              if (opened) {
                await saveWebsiteToHistory(url);
              } else if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Unable to open website.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error: $e'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            }
          },
          child: const Text('Open Link'),
        ),
      ],
    ),
  );
}

// Scan History Screen
class ScanHistoryScreen extends StatefulWidget {
  const ScanHistoryScreen({super.key});

  @override
  State<ScanHistoryScreen> createState() => _ScanHistoryScreenState();
}

class _ScanHistoryScreenState extends State<ScanHistoryScreen> {
  List<String> history = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  Future<void> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    setState(() {
      history = prefs.getStringList('scan_history') ?? [];
      loading = false;
    });
  }

  Future<void> deleteHistory(int index) async {
    final prefs = await SharedPreferences.getInstance();

    setState(() {
      history.removeAt(index);
    });

    await prefs.setStringList('scan_history', history);
  }

  Future<void> clearAllHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear All History'),
        content: const Text('Are you sure you want to delete all scan records?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('scan_history');
      setState(() {
        history.clear();
      });
    }
  }

  Future<void> openHistoryWebsite(String url) async {
    try {
      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.platformDefault,
      );

      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to open website.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text(
          'Scan History',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0F382C),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded),
              tooltip: 'Clear All',
              onPressed: clearAllHistory,
            ),
        ],
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF0F382C)),
            )
          : history.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F382C).withOpacity(0.08),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.history_toggle_off_rounded,
                          size: 64,
                          color: Color(0xFF0F382C),
                        ),
                      ),
                      const Gap(16),
                      const Text(
                        'No Scan History Yet',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F382C),
                        ),
                      ),
                      const Gap(6),
                      Text(
                        'Scanned websites and QR codes will appear here.',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: history.length,
                  itemBuilder: (context, index) {
                    final url = history[index];
                    final uri = Uri.tryParse(url);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                      color: Colors.white,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F382C).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.public_rounded,
                            color: Color(0xFF0F382C),
                          ),
                        ),
                        title: Text(
                          uri?.host ?? url,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Color(0xFF0F382C),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          url,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => openHistoryWebsite(url),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                Icons.copy_rounded,
                                size: 20,
                                color: Colors.grey.shade600,
                              ),
                              tooltip: 'Copy Link',
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: url));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Link copied to clipboard'),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              },
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 22,
                                color: Colors.red,
                              ),
                              tooltip: 'Delete',
                              onPressed: () => deleteHistory(index),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

// Camera Scanner Screen
class scanner_screen extends StatefulWidget {
  const scanner_screen({super.key});

  @override
  State<scanner_screen> createState() => _scanner_screenState();
}

class _scanner_screenState extends State<scanner_screen> {
  Future<void> startScanner() async {
    final capture = await showAiBarcodeScanner(
      context,
      formats: BarcodeFormatSets.qrOnly,
      overlayConfig: const ScannerOverlayConfig(
        scannerBorder: ScannerBorder.corner,
        scannerAnimation: ScannerAnimation.fullWidth,
        scannerOverlayBackground: ScannerOverlayBackground.dim,
        animationDuration: Duration(milliseconds: 1500),
      ),
      theme: ScannerTheme.fromColors(
        primary: const Color(0xFF0F382C),
        surface: Colors.black,
      ),
    );

    if (!mounted || capture == null) return;

    final result = capture.firstRawValue?.trim();

    if (result == null || result.isEmpty) return;

    handleQRResult(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text(
          'QR Scanner',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0F382C),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F382C).withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 80,
                    color: Color(0xFF0F382C),
                  ),
                ),
                const Gap(24),
                const Text(
                  "Ready to Scan",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F382C),
                  ),
                ),
                const Gap(8),
                Text(
                  "Choose camera scanner or select an image from your gallery",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
                const Gap(40),

                // Start Scanner Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F382C),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: startScanner,
                    icon: const Icon(Icons.camera_alt_rounded),
                    label: const Text(
                      'Launch Camera Scanner',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const Gap(16),

                // Choose from Gallery Button
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: Color(0xFF0F382C)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () => pickAndScanGallery(context),
                    icon: const Icon(Icons.photo_library_outlined, color: Color(0xFF0F382C)),
                    label: const Text(
                      'Scan Image from Gallery',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F382C),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
