
import 'package:flutter/material.dart';
import 'package:ai_barcode_scanner/ai_barcode_scanner.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Save website in history
Future<void> saveWebsiteToHistory(String url) async {
  final prefs = await SharedPreferences.getInstance();

  List<String> history = prefs.getStringList('scan_history') ?? [];

  history.remove(url);
  history.insert(0, url);

  await prefs.setStringList('scan_history', history);
}

// Dashboard aur Scanner dono se Gallery scan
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
      throw Exception('Image is empty.');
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
            title: const Text('QR Code Not Found'),
            content: const Text(
              'No QR code found in this image. Please select a clear QR code image.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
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
        duration: const Duration(seconds: 8),
      ),
    );
  }
}

// Camera aur Gallery dono ke results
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
        title: const Text('QR Code Scanned'),
        content: SelectableText(result),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

// Website permission
void showWebsitePermission(BuildContext context, String url) {
  showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Open Website?'),
      content: SelectableText(
        'A website was found in the QR code:\n\n$url\n\nWould you like to open this website?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green.shade900,
            foregroundColor: Colors.white,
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
                    content: Text('Unable to open the website.'),
                  ),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            }
          },
          child: const Text('Open Website'),
        ),
      ],
    ),
  );
}

// History Screen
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

  Future<void> openHistoryWebsite(String url) async {
    try {
      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.platformDefault,
      );

      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to open the website.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan History'),
        backgroundColor: Colors.green.shade900,
        foregroundColor: Colors.white,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : history.isEmpty
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.history,
              size: 70,
              color: Colors.grey,
            ),
            SizedBox(height: 12),
            Text(
              'No scan history yet',
              style: TextStyle(
                fontSize: 17,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      )
          : ListView.builder(
        itemCount: history.length,
        itemBuilder: (context, index) {
          final url = history[index];
          final uri = Uri.tryParse(url);

          return Card(
            margin: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            child: ListTile(
              leading: Icon(
                Icons.language,
                color: Colors.green.shade900,
              ),
              title: Text(
                uri?.host ?? url,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                url,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () => openHistoryWebsite(url),
              trailing: IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.red,
                ),
                onPressed: () => deleteHistory(index),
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
        primary: Colors.green.shade900,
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
      appBar: AppBar(
        title: const Text('QR Scanner'),
        backgroundColor: Colors.green.shade900,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade900,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 25,
                  vertical: 16,
                ),
              ),
              onPressed: startScanner,
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Start Scanner'),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade900,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 25,
                  vertical: 16,
                ),
              ),
              onPressed: () => pickAndScanGallery(context),
              icon: const Icon(Icons.photo_library),
              label: const Text('Choose from Gallery'),
            ),
          ],
        ),
      ),
    );
  }
}
