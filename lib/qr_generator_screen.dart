import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gap/gap.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';

import 'storage_service.dart';
import 'created_qr_service.dart';
import 'helpers/qr_download_helper.dart';

class QrGeneratorScreen extends StatefulWidget {
  final String? initialContent;
  final String? initialType;
  final String? initialTitle;

  const QrGeneratorScreen({
    super.key,
    this.initialContent,
    this.initialType,
    this.initialTitle,
  });

  @override
  State<QrGeneratorScreen> createState() => _QrGeneratorScreenState();
}

class _QrGeneratorScreenState extends State<QrGeneratorScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final GlobalKey _qrRepaintKey = GlobalKey();

  // Controllers
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _textController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();

  // Color options
  Color _foregroundColor = const Color(0xFF0F382C);
  Color _backgroundColor = Colors.white;

  final List<Color> _foregroundOptions = const [
    Color(0xFF0F382C),
    Colors.black,
    Color(0xFF1B4D3E),
    Color(0xFF2D6A4F),
    Color(0xFF1D3557),
    Color(0xFF6B705C),
    Color(0xFF6A040F),
  ];

  final List<Color> _backgroundOptions = const [
    Colors.white,
    Color(0xFFFFFDF5),
    Color(0xFFF4F6F8),
    Color(0xFFE8F5E9),
    Color(0xFFEDF2F4),
  ];

  // Image Upload State
  XFile? _selectedImage;
  Uint8List? _selectedImageBytes;
  bool _isUploadingImage = false;
  double _uploadProgress = 0.0;
  String? _uploadedImageUrl;

  final StorageService _storageService = StorageService();

  // Generated QR Content
  String _activeQrContent = '';
  String _activeType = 'url'; // 'url', 'text', 'image'

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    if (widget.initialContent != null && widget.initialContent!.isNotEmpty) {
      _activeQrContent = widget.initialContent!;
      _activeType = widget.initialType ?? 'url';
      _titleController.text = widget.initialTitle ?? '';

      if (_activeType == 'url') {
        _urlController.text = widget.initialContent!;
        _tabController.index = 0;
      } else if (_activeType == 'text') {
        _textController.text = widget.initialContent!;
        _tabController.index = 1;
      } else if (_activeType == 'image') {
        _uploadedImageUrl = widget.initialContent!;
        _tabController.index = 2;
      }
    } else {
      _urlController.text = 'https://';
      _activeQrContent = 'https://myqrscanner.web.app';
      _activeType = 'url';
    }

    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;

      setState(() {
        if (_tabController.index == 0) {
          _activeType = 'url';
          _updateQrFromUrl();
        } else if (_tabController.index == 1) {
          _activeType = 'text';
          _updateQrFromText();
        } else if (_tabController.index == 2) {
          _activeType = 'image';
          if (_uploadedImageUrl != null && _uploadedImageUrl!.isNotEmpty) {
            _activeQrContent = _uploadedImageUrl!;
          }
        }
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _urlController.dispose();
    _textController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  void _updateQrFromUrl() {
    String url = _urlController.text.trim();
    if (url.isNotEmpty && !url.contains('://') && RegExp(r'^[\w-]+(\.[\w-]+)+').hasMatch(url)) {
      url = 'https://$url';
    }
    setState(() {
      _activeQrContent = url.isEmpty ? 'https://myqrscanner.web.app' : url;
    });
  }

  void _updateQrFromText() {
    final text = _textController.text.trim();
    setState(() {
      _activeQrContent = text.isEmpty ? 'Hello, QR Scanner!' : text;
    });
  }

  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? file = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (file == null) return;

      final Uint8List bytes = await file.readAsBytes();

      setState(() {
        _selectedImage = file;
        _selectedImageBytes = bytes;
        _uploadedImageUrl = null;
      });
    } catch (e) {
      _showSnackBar('Error selecting image: $e', isError: true);
    }
  }

  Future<void> _uploadImageToFirebase() async {
    if (_selectedImageBytes == null || _selectedImage == null) {
      _showSnackBar('Please select an image from gallery first.', isError: true);
      return;
    }

    setState(() {
      _isUploadingImage = true;
      _uploadProgress = 0.0;
    });

    try {
      final String downloadUrl = await _storageService.uploadImageBytes(
        bytes: _selectedImageBytes!,
        filename: _selectedImage!.name,
        onProgress: (p) => setState(() => _uploadProgress = p),
      );

      setState(() {
        _uploadedImageUrl = downloadUrl;
        _activeQrContent = downloadUrl;
        _activeType = 'image';
      });

      _showSnackBar('Image uploaded successfully! QR code ready.');
      _autoSaveQrHistory();
    } catch (e) {
      _showSnackBar(e.toString().replaceAll('Exception: ', ''), isError: true);
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  Future<Uint8List?> _captureQrPng() async {
    try {
      final RenderRepaintBoundary? boundary =
          _qrRepaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;

      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      return null;
    }
  }

  Future<void> _downloadQrCode() async {
    if (_activeQrContent.isEmpty) {
      _showSnackBar('No QR code content to download.', isError: true);
      return;
    }

    try {
      final Uint8List? pngBytes = await _captureQrPng();
      if (pngBytes == null || pngBytes.isEmpty) {
        _showSnackBar('Unable to render QR code image.', isError: true);
        return;
      }

      final String filename = 'my_qr_code_${DateTime.now().millisecondsSinceEpoch}.png';

      if (kIsWeb) {
        // Direct Browser File Download without Gal / MissingPluginException
        await downloadQrImageWeb(pngBytes, filename);
        _showSnackBar('QR Code downloaded to your Downloads folder!');
      } else {
        // Native Android / iOS Gallery Download with Gal
        bool hasAccess = await Gal.hasAccess();
        if (!hasAccess) {
          hasAccess = await Gal.requestAccess();
        }

        if (!hasAccess) {
          _showSnackBar('Gallery permission denied. Unable to save image.', isError: true);
          return;
        }

        await Gal.putImageBytes(
          pngBytes,
          name: filename,
        );

        _showSnackBar('QR Code saved to Gallery!');
      }

      _autoSaveQrHistory();
    } catch (e) {
      _showSnackBar('Failed to download QR image: $e', isError: true);
    }
  }

  Future<void> _shareQrCode() async {
    if (_activeQrContent.isEmpty) return;

    try {
      final Uint8List? pngBytes = await _captureQrPng();
      if (pngBytes == null) {
        await Share.share(
          _activeQrContent,
          subject: _titleController.text.trim().isNotEmpty ? _titleController.text : 'QR Code',
        );
        return;
      }

      final String title =
          _titleController.text.trim().isNotEmpty ? _titleController.text.trim() : 'QR Code';

      await Share.shareXFiles(
        [
          XFile.fromData(
            pngBytes,
            name: 'my_qr_code.png',
            mimeType: 'image/png',
          ),
        ],
        text: 'Scan this QR Code for: $title\n$_activeQrContent',
      );

      _autoSaveQrHistory();
    } catch (e) {
      _showSnackBar('Share error: $e', isError: true);
    }
  }

  Future<void> _autoSaveQrHistory() async {
    if (_activeQrContent.isEmpty) return;

    final String title = _titleController.text.trim().isNotEmpty
        ? _titleController.text.trim()
        : (_activeType == 'url'
            ? 'Web Link'
            : (_activeType == 'image' ? 'Image File' : 'Text Note'));

    final item = CreatedQrItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      content: _activeQrContent,
      type: _activeType,
      foregroundColor: _foregroundColor.value,
      backgroundColor: _backgroundColor.value,
      createdAt: DateTime.now(),
    );

    await CreatedQrService.saveItem(item);
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red.shade800 : const Color(0xFF0F382C),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text(
          'Create QR Code',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0F382C),
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF52B788),
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.link_rounded), text: 'URL / Link'),
            Tab(icon: Icon(Icons.text_fields_rounded), text: 'Text'),
            Tab(icon: Icon(Icons.image_rounded), text: 'Image'),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Tab Content Area
              SizedBox(
                height: 220,
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    // URL Input View
                    _buildUrlTab(),
                    // Text Input View
                    _buildTextTab(),
                    // Image Upload View
                    _buildImageTab(),
                  ],
                ),
              ),

              const Gap(20),

              // Title / Label Input
              TextField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'QR Title / Label (Optional)',
                  prefixIcon: const Icon(Icons.label_outline, color: Color(0xFF0F382C)),
                  hintText: 'e.g., My Portfolio Website',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFF0F382C), width: 2),
                  ),
                ),
              ),

              const Gap(20),

              // Color Customization Panel
              _buildColorCustomizationCard(),

              const Gap(24),

              // Live QR Code Preview Card
              _buildQrPreviewCard(),

              const Gap(24),

              // Download and Share Buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F382C),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _downloadQrCode,
                      icon: const Icon(Icons.download_rounded),
                      label: const Text(
                        'Download PNG',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const Gap(12),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: const BorderSide(color: Color(0xFF0F382C), width: 2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _shareQrCode,
                      icon: const Icon(Icons.share_rounded, color: Color(0xFF0F382C)),
                      label: const Text(
                        'Share QR',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F382C),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUrlTab() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Enter Website or Media Link',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0F382C)),
          ),
          const Gap(4),
          Text(
            'Supports Websites, YouTube, Instagram, TikTok, Facebook, etc.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const Gap(12),
          TextField(
            controller: _urlController,
            keyboardType: TextInputType.url,
            onChanged: (_) => _updateQrFromUrl(),
            decoration: InputDecoration(
              hintText: 'https://example.com',
              prefixIcon: const Icon(Icons.language_rounded, color: Color(0xFF0F382C)),
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear, color: Colors.grey),
                onPressed: () {
                  _urlController.clear();
                  _updateQrFromUrl();
                },
              ),
              filled: true,
              fillColor: const Color(0xFFFAFAFA),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextTab() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Enter Custom Text or Message',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0F382C)),
          ),
          const Gap(4),
          Text(
            'Enter notes, contact details, WiFi passwords, or text messages.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const Gap(12),
          TextField(
            controller: _textController,
            maxLines: 3,
            maxLength: 500,
            onChanged: (_) => _updateQrFromText(),
            decoration: InputDecoration(
              hintText: 'Type your message here...',
              filled: true,
              fillColor: const Color(0xFFFAFAFA),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageTab() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isUploadingImage ? null : _pickImage,
                  icon: const Icon(Icons.photo_library_rounded, color: Color(0xFF0F382C)),
                  label: Text(_selectedImage != null ? 'Change Image' : 'Select Photo'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const Gap(12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: (_isUploadingImage || _selectedImageBytes == null)
                      ? null
                      : _uploadImageToFirebase,
                  icon: const Icon(Icons.cloud_upload_rounded),
                  label: const Text('Upload & QR'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F382C),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
          const Gap(12),
          if (_isUploadingImage) ...[
            LinearProgressIndicator(value: _uploadProgress, color: const Color(0xFF0F382C)),
            const Gap(6),
            Text(
              'Uploading to Firebase Storage (${(_uploadProgress * 100).toInt()}%)...',
              style: const TextStyle(fontSize: 12, color: Color(0xFF0F382C)),
            ),
          ] else if (_uploadedImageUrl != null) ...[
            Row(
              children: const [
                Icon(Icons.check_circle_rounded, color: Colors.green, size: 20),
                Gap(8),
                Expanded(
                  child: Text(
                    'Image uploaded! QR code generated with image URL.',
                    style: TextStyle(fontSize: 12, color: Colors.green, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ] else if (_selectedImage != null) ...[
            Text(
              'Selected: ${_selectedImage!.name} (Tap "Upload & QR" to host online)',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
          ] else ...[
            Text(
              'Select an image from your device to host online via Firebase Storage & generate a shareable QR code.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildColorCustomizationCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Customize QR Colors',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF0F382C)),
          ),
          const Gap(12),

          // Foreground Color Options
          Row(
            children: [
              const Text('QR Code Color: ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const Gap(8),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _foregroundOptions.map((color) {
                      final isSelected = _foregroundColor.value == color.value;
                      return GestureDetector(
                        onTap: () => setState(() => _foregroundColor = color),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected ? const Color(0xFF52B788) : Colors.grey.shade300,
                              width: isSelected ? 3 : 1,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
          const Gap(12),

          // Background Color Options
          Row(
            children: [
              const Text('Background Color: ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const Gap(8),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _backgroundOptions.map((color) {
                      final isSelected = _backgroundColor.value == color.value;
                      return GestureDetector(
                        onTap: () => setState(() => _backgroundColor = color),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected ? const Color(0xFF0F382C) : Colors.grey.shade400,
                              width: isSelected ? 3 : 1,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQrPreviewCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          if (_titleController.text.trim().isNotEmpty) ...[
            Text(
              _titleController.text.trim(),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F382C),
              ),
            ),
            const Gap(12),
          ],

          // Repaint Boundary for PNG Export
          RepaintBoundary(
            key: _qrRepaintKey,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _backgroundColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: QrImageView(
                data: _activeQrContent.isEmpty ? 'https://myqrscanner.web.app' : _activeQrContent,
                version: QrVersions.auto,
                size: 200.0,
                eyeStyle: QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: _foregroundColor,
                ),
                dataModuleStyle: QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: _foregroundColor,
                ),
                backgroundColor: _backgroundColor,
              ),
            ),
          ),
          const Gap(16),

          // Content Preview String
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F6F8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: SelectableText(
              _activeQrContent,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF0F382C),
                fontWeight: FontWeight.w500,
              ),
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }
}
