import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Papar gambar base64. Decode sekali je, bukan setiap rebuild.
class Base64Image extends StatefulWidget {
  final String? data;
  final BoxFit fit;
  final double? width;
  final double? height;

  const Base64Image({
    super.key,
    required this.data,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
  });

  @override
  State<Base64Image> createState() => _Base64ImageState();
}

class _Base64ImageState extends State<Base64Image> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _decode();
  }

  @override
  void didUpdateWidget(covariant Base64Image oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) _decode();
  }

  void _decode() {
    final data = widget.data;
    if (data == null || data.isEmpty) {
      _bytes = null;
      return;
    }
    try {
      _bytes = base64Decode(data);
    } catch (_) {
      _bytes = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    if (bytes == null) {
      return Container(
        width: widget.width,
        height: widget.height,
        color: const Color(0xFFCFCFCF),
        alignment: Alignment.center,
        child: const Icon(LucideIcons.image, color: Color(0xFF8A8A8A)),
      );
    }
    return Image.memory(
      bytes,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      gaplessPlayback: true,
    );
  }
}

/// Full screen viewer untuk poster dan bank QR.
class ImageViewerScreen extends StatelessWidget {
  final String title;
  final String data;

  const ImageViewerScreen({super.key, required this.title, required this.data});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(title),
      ),
      body: Center(
        child: InteractiveViewer(
          maxScale: 5,
          child: Base64Image(data: data, fit: BoxFit.contain),
        ),
      ),
    );
  }
}