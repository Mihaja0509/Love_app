import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:love_app/models/memory.dart' as memory_model;
import 'package:love_app/screens/add_memory_screen.dart';
import 'package:screenshot/screenshot.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';

class ViewMemoryScreen extends StatefulWidget {
  final memory_model.Memory memory;

  const ViewMemoryScreen({super.key, required this.memory});

  @override
  State<ViewMemoryScreen> createState() => _ViewMemoryScreenState();
}

class _ViewMemoryScreenState extends State<ViewMemoryScreen> {
  final ScreenshotController _screenshotController = ScreenshotController();

  void _shareMemory(BuildContext context) async {
    final image = await _captureMemory();
    if (image == null) return;

    final directory = await getTemporaryDirectory();
    final imagePath = await File('${directory.path}/memory.png').create();
    await imagePath.writeAsBytes(image);

    await Share.shareXFiles([XFile(imagePath.path)], text: "Regarde ce souvenir que j'ai créé !");
  }

  void _downloadMemory(BuildContext context) async {
    final image = await _captureMemory();
    if (image == null) return;

    final result = await ImageGallerySaverPlus.saveImage(
      image,
      quality: 80,
      name: "souvenir_${DateTime.now().millisecondsSinceEpoch}",
    );

    if (!mounted) return;
    if (result['isSuccess']) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Souvenir sauvegardé dans la galerie !")));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Erreur lors de la sauvegarde.")));
    }
  }

  Future<Uint8List?> _captureMemory() {
    return _screenshotController.capture(pixelRatio: 3.0);
  }

  void _navigateToEditScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AddMemoryScreen(memoryToEdit: widget.memory),
      ),
    ).then((updatedMemory) {
      if (updatedMemory != null) {
        Navigator.of(context).pop(updatedMemory);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(DateFormat('dd MMM yyyy').format(DateTime.parse(widget.memory.date)), style: GoogleFonts.lato()),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: _navigateToEditScreen,
            tooltip: 'Modifier',
          ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => _shareMemory(context),
            tooltip: 'Partager',
          ),
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () => _downloadMemory(context),
            tooltip: 'Télécharger',
          ),
        ],
      ),
      backgroundColor: const Color(0xFFFEE7F0),
      body: Center(
        child: AspectRatio(
          aspectRatio: 1 / 1.414, // A5 paper ratio
          child: Screenshot(
            controller: _screenshotController,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final canvasSize = Size(constraints.maxWidth, constraints.maxHeight);
                
                ImageProvider? backgroundImageProvider;
                if (widget.memory.backgroundImagePath != null) {
                  if (widget.memory.backgroundImagePath!.startsWith('assets')) {
                    backgroundImageProvider = AssetImage(widget.memory.backgroundImagePath!);
                  } else {
                    final file = File(widget.memory.backgroundImagePath!);
                    if (file.existsSync()) {
                      backgroundImageProvider = FileImage(file);
                    }
                  }
                }

                return Container(
                  width: canvasSize.width,
                  height: canvasSize.height,
                  color: const Color(0xFFFEE7F0),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (backgroundImageProvider != null)
                        Transform.scale(
                          scale: widget.memory.backgroundScale,
                          alignment: Alignment.center,
                          child: Transform.translate(
                            offset: Offset(widget.memory.backgroundOffsetX, widget.memory.backgroundOffsetY),
                            child: Opacity(
                              opacity: widget.memory.backgroundOpacity,
                              child: Image(image: backgroundImageProvider, fit: BoxFit.cover),
                            ),
                          ),
                        ),

                      ...widget.memory.images.map((img) => _buildPositionedItem(
                            canvasSize: canvasSize,
                            posX: img.positionX,
                            posY: img.positionY,
                            scale: img.scale,
                            child: _buildShapedImage(img),
                          )),

                      _buildPositionedItem(
                        canvasSize: canvasSize,
                        posX: widget.memory.datePositionX,
                        posY: widget.memory.datePositionY,
                        child: Material(
                          color: Colors.transparent,
                          child: Text(
                            widget.memory.date,
                            style: GoogleFonts.greatVibes(
                                color: widget.memory.dateColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 28,
                                shadows: const [Shadow(blurRadius: 3, color: Colors.black87)]),
                          ),
                        ),
                      ),

                      _buildPositionedItem(
                        canvasSize: canvasSize,
                        posX: widget.memory.textPositionX,
                        posY: widget.memory.textPositionY,
                        child: Material(
                          color: Colors.transparent,
                          child: Container(
                            constraints: BoxConstraints(maxWidth: canvasSize.width * 0.8),
                            child: Text(
                              widget.memory.text,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.greatVibes(
                                  color: widget.memory.textColor,
                                  fontSize: 24,
                                  shadows: const [Shadow(blurRadius: 3, color: Colors.black87)]),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPositionedItem({
    required Size canvasSize,
    required double posX,
    required double posY,
    double scale = 1.0,
    required Widget child,
  }) {
    final left = posX * canvasSize.width;
    final top = posY * canvasSize.height;
    return Positioned(
      left: left,
      top: top,
      child: Transform.scale(scale: scale, child: child),
    );
  }

  Widget _buildShapedImage(memory_model.MemoryImage memoryImage) {
    final imageFile = File(memoryImage.path);
    if (!imageFile.existsSync()) return const SizedBox.shrink();

    Widget imageWidget = SizedBox(
      width: 100,
      height: 100,
      child: ClipRect(
        child: Transform.translate(
          offset: Offset(memoryImage.frameOffsetX, memoryImage.frameOffsetY),
          child: Transform.scale(
            scale: memoryImage.frameScale,
            alignment: Alignment.center,
            child: Image.file(imageFile, fit: BoxFit.cover),
          ),
        ),
      ),
    );

    switch (memoryImage.shape) {
      case memory_model.ImageShape.circle:
        return ClipOval(child: imageWidget);
      case memory_model.ImageShape.heart:
        return ClipPath(clipper: HeartClipper(), child: imageWidget);
      case memory_model.ImageShape.rectangle:
      default:
        return ClipRRect(borderRadius: BorderRadius.circular(12), child: imageWidget);
    }
  }
}

class HeartClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final Path path = Path();
    path.moveTo(size.width / 2, size.height * 0.4);
    path.cubicTo(size.width * 0.2, size.height * 0.1, -size.width * 0.25,
        size.height * 0.6, size.width / 2, size.height);
    path.cubicTo(size.width * 1.25, size.height * 0.6, size.width * 0.8,
        size.height * 0.1, size.width / 2, size.height * 0.4);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
