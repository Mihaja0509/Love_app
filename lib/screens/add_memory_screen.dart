import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:love_app/models/memory.dart' as memory_model;

class ImageItem {
  final int id;
  final File file;
  Offset offset;
  double scale;
  memory_model.ImageShape shape;
  Offset frameOffset;
  double frameScale;

  ImageItem({
    required this.id,
    required this.file,
    required this.offset,
    this.scale = 1.0,
    this.shape = memory_model.ImageShape.rectangle,
    this.frameOffset = Offset.zero,
    this.frameScale = 1.0,
  });
}

class AddMemoryScreen extends StatefulWidget {
  final memory_model.Memory? memoryToEdit;

  const AddMemoryScreen({super.key, this.memoryToEdit});

  @override
  State<AddMemoryScreen> createState() => _AddMemoryScreenState();
}

class _AddMemoryScreenState extends State<AddMemoryScreen> {
  final _textController = TextEditingController();
  late DateTime _selectedDate;
  File? _backgroundImage;
  bool _usesDefaultBackground = true;

  List<ImageItem> _images = [];
  int _nextId = 0;
  int? _selectedItemId;

  memory_model.Tool _activeTool = memory_model.Tool.none;
  final GlobalKey _canvasKey = GlobalKey();

  Offset _textOffset = Offset.zero;
  double _textScale = 1.0;
  Color _textColor = Colors.white;

  Offset _dateOffset = Offset.zero;
  double _dateScale = 1.0;
  Color _dateColor = Colors.white;

  double _backgroundOpacity = 0.5;
  bool _isBackgroundLocked = false;
  double _backgroundScale = 1.0;
  Offset _backgroundOffset = Offset.zero;

  double _baseScale = 1.0;
  Offset _baseOffset = Offset.zero;
  Offset _panStartFocalPoint = Offset.zero;

  final List<Color> _colorPalette = [
    Colors.white,
    Colors.black,
    Colors.pink.shade200,
    Colors.red.shade400,
    Colors.blue.shade300,
    Colors.green.shade300,
    Colors.purple.shade300,
    Colors.orange.shade300,
  ];

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.memoryToEdit != null ? DateTime.parse(widget.memoryToEdit!.date) : DateTime.now();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final size = _canvasKey.currentContext?.size;
      if (size == null) return;

      if (widget.memoryToEdit != null) {
        _loadMemoryForEditing(size);
      } else {
        setState(() {
          _textOffset = Offset(size.width / 2 - 100, size.height * 0.6);
          _dateOffset = Offset(size.width / 2 - 70, size.height * 0.7);
        });
      }
    });

    if (widget.memoryToEdit != null) {
      _textController.text = widget.memoryToEdit!.text;
    }

    _textController.addListener(() => setState(() {}));
  }

  void _loadMemoryForEditing(Size canvasSize) {
    final memory = widget.memoryToEdit!;
    if (memory.backgroundImagePath != null && !memory.backgroundImagePath!.startsWith('assets')) {
      _backgroundImage = File(memory.backgroundImagePath!);
      _usesDefaultBackground = false;
    }

    setState(() {
      _textOffset = Offset(memory.textPositionX * canvasSize.width, memory.textPositionY * canvasSize.height);
      _dateOffset = Offset(memory.datePositionX * canvasSize.width, memory.datePositionY * canvasSize.height);
      _textColor = memory.textColor;
      _dateColor = memory.dateColor;
      _backgroundOpacity = memory.backgroundOpacity;
      _backgroundScale = memory.backgroundScale;
      _backgroundOffset = Offset(memory.backgroundOffsetX, memory.backgroundOffsetY);

      _images = memory.images.map((img) {
        return ImageItem(
          id: _nextId++,
          file: File(img.path),
          offset: Offset(img.positionX * canvasSize.width, img.positionY * canvasSize.height),
          scale: img.scale,
          shape: img.shape,
          frameOffset: Offset(img.frameOffsetX, img.frameOffsetY),
          frameScale: img.frameScale,
        );
      }).toList();
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _pickImage(bool isBackground) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile == null) return;

    final size = _canvasKey.currentContext?.size;
    if (size == null) return;

    setState(() {
      if (isBackground) {
        _backgroundImage = File(pickedFile.path);
        _usesDefaultBackground = false;
      } else {
        final newItem = ImageItem(
          id: _nextId++,
          file: File(pickedFile.path),
          offset: Offset(size.width / 2 - 50, size.height / 2 - 50),
        );
        _images.add(newItem);
        _selectedItemId = newItem.id;
        _activeTool = memory_model.Tool.image;
      }
    });
  }

  void _deleteSelectedImage() {
    if (_selectedItemId == null) return;
    setState(() {
      _images.removeWhere((item) => item.id == _selectedItemId);
      _selectedItemId = null;
      _activeTool = memory_model.Tool.none;
    });
  }

  void _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
    }
  }

  void _saveMemory() {
    final size = _canvasKey.currentContext?.size;
    if (size == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Erreur: Impossible de déterminer la taille du canevas.")),
      );
      return;
    }

    final memory = memory_model.Memory(
      id: widget.memoryToEdit?.id,
      backgroundImagePath: _usesDefaultBackground ? 'assets/images/background_default.png' : _backgroundImage?.path,
      date: DateFormat('yyyy-MM-dd').format(_selectedDate),
      text: _textController.text,
      textPositionX: _textOffset.dx / size.width,
      textPositionY: _textOffset.dy / size.height,
      textColorValue: _textColor.value,
      datePositionX: _dateOffset.dx / size.width,
      datePositionY: _dateOffset.dy / size.height,
      dateColorValue: _dateColor.value,
      backgroundOpacity: _backgroundOpacity,
      backgroundScale: _backgroundScale,
      backgroundOffsetX: _backgroundOffset.dx,
      backgroundOffsetY: _backgroundOffset.dy,
      images: _images
          .map((item) => memory_model.MemoryImage(
                path: item.file.path,
                positionX: item.offset.dx / size.width,
                positionY: item.offset.dy / size.height,
                scale: item.scale,
                shape: item.shape,
                frameOffsetX: item.frameOffset.dx,
                frameOffsetY: item.frameOffset.dy,
                frameScale: item.frameScale,
              ))
          .toList(),
    );

    Navigator.of(context).pop(memory);
  }

  ImageItem? get _selectedImage {
    if (_selectedItemId == null) {
      return null;
    }
    final index = _images.indexWhere((item) => item.id == _selectedItemId);
    return index != -1 ? _images[index] : null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(title: Text(widget.memoryToEdit == null ? 'Nouveau Souvenir' : 'Modifier le Souvenir')),
      body: Column(
        children: [
          Expanded(child: _buildInteractiveCanvas()),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildTextField(),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12.0,
                  runSpacing: 8.0,
                  alignment: WrapAlignment.center,
                  children: [
                     TextButton.icon(
                        onPressed: () => _pickImage(true),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text("Fond")),
                    TextButton.icon(
                        onPressed: () => _pickImage(false),
                        icon: const Icon(Icons.add_a_photo_outlined),
                        label: const Text("Ajouter")),
                    TextButton.icon(
                        onPressed: () => _selectDate(context),
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(DateFormat('dd MMM yyyy').format(_selectedDate))),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildToolbar(),
    );
  }

  Widget _buildInteractiveCanvas() {
    return GestureDetector(
      onTap: () => setState(() {
        _activeTool = memory_model.Tool.none;
        _selectedItemId = null;
      }),
      onScaleStart: (details) {
        _panStartFocalPoint = details.focalPoint;
        _baseScale = 1.0;
        final selectedImg = _selectedImage;

        switch (_activeTool) {
          case memory_model.Tool.background:
            _baseScale = _backgroundScale;
            _baseOffset = _backgroundOffset;
            break;
          case memory_model.Tool.image:
            if (selectedImg != null) {
              _baseScale = selectedImg.scale;
              _baseOffset = selectedImg.offset;
            }
            break;
          case memory_model.Tool.imageFrame:
            if (selectedImg != null) {
              _baseScale = selectedImg.frameScale;
              _baseOffset = selectedImg.frameOffset;
            }
            break;
          case memory_model.Tool.text:
            _baseScale = _textScale;
            _baseOffset = _textOffset;
            break;
          case memory_model.Tool.date:
            _baseScale = _dateScale;
            _baseOffset = _dateOffset;
            break;
          case memory_model.Tool.none:
            break;
        }
      },
      onScaleUpdate: (details) {
        final panDelta = details.focalPoint - _panStartFocalPoint;
        final selectedImg = _selectedImage;

        setState(() {
          switch (_activeTool) {
            case memory_model.Tool.background:
              if (!_isBackgroundLocked) {
                _backgroundScale = (_baseScale * details.scale).clamp(0.5, 5.0);
                _backgroundOffset = _baseOffset + panDelta;
              }
              break;
            case memory_model.Tool.image:
              if (selectedImg != null) {
                selectedImg.scale = (_baseScale * details.scale).clamp(0.5, 4.0);
                selectedImg.offset = _baseOffset + panDelta;
              }
              break;
            case memory_model.Tool.imageFrame:
              if (selectedImg != null) {
                selectedImg.frameScale = (_baseScale * details.scale).clamp(0.5, 5.0);
                selectedImg.frameOffset = _baseOffset + panDelta;
              }
              break;
            case memory_model.Tool.text:
              _textScale = (_baseScale * details.scale).clamp(0.5, 4.0);
              _textOffset = _baseOffset + panDelta;
              break;
            case memory_model.Tool.date:
              _dateScale = (_baseScale * details.scale).clamp(0.5, 4.0);
              _dateOffset = _baseOffset + panDelta;
              break;
            case memory_model.Tool.none:
              break;
          }
        });
      },
      child: Container(
        key: _canvasKey,
        margin: const EdgeInsets.all(16),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15.0),
          color: const Color(0xFFFEE7F0),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Transform.scale(
              scale: _backgroundScale,
              alignment: Alignment.center,
              child: Transform.translate(
                offset: _backgroundOffset,
                child: Opacity(
                  opacity: _backgroundOpacity,
                  child: _backgroundImage != null
                      ? Image.file(_backgroundImage!, fit: BoxFit.cover)
                      : Image.asset('assets/images/background_default.png', fit: BoxFit.cover),
                ),
              ),
            ),
            ..._images.map((item) => Positioned(
                  left: item.offset.dx,
                  top: item.offset.dy,
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _selectedItemId = item.id;
                      _activeTool = memory_model.Tool.image;
                    }),
                    child: Transform.scale(
                      scale: item.scale,
                      child: _buildShapedImage(item),
                    ),
                  ),
                )),
            Positioned(
              left: _dateOffset.dx,
              top: _dateOffset.dy,
              child: GestureDetector(
                onTap: () => setState(() => _activeTool = memory_model.Tool.date),
                child: Transform.scale(
                  scale: _dateScale,
                  child: Material(
                    color: Colors.transparent,
                    child: Text(
                      DateFormat('dd MMMM yyyy').format(_selectedDate),
                      style: GoogleFonts.greatVibes(
                        color: _dateColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 28,
                        shadows: [const Shadow(blurRadius: 3, color: Colors.black87)],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: _textOffset.dx,
              top: _textOffset.dy,
              child: GestureDetector(
                onTap: () => setState(() => _activeTool = memory_model.Tool.text),
                child: Transform.scale(
                  scale: _textScale,
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 200),
                      child: Text(
                        _textController.text,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.greatVibes(
                          color: _textColor,
                          fontSize: 24,
                          shadows: [const Shadow(blurRadius: 3, color: Colors.black87)],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            _buildHighlight(),
          ],
        ),
      ),
    );
  }

  Widget _buildHighlight() {
    if (_activeTool == memory_model.Tool.none) return const SizedBox.shrink();

    if (_activeTool == memory_model.Tool.image || _activeTool == memory_model.Tool.imageFrame) {
      final selectedImg = _selectedImage;
      if (selectedImg == null) return const SizedBox.shrink();

      Widget highlightShape;
      switch (selectedImg.shape) {
        case memory_model.ImageShape.heart:
          highlightShape = ClipPath(
            clipper: HeartClipper(),
            child: Container(decoration: BoxDecoration(border: Border.all(color: Colors.pinkAccent, width: 2))),
          );
          break;
        case memory_model.ImageShape.circle:
          highlightShape = Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.pinkAccent, width: 2),
            ),
          );
          break;
        default:
          highlightShape = Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.pinkAccent, width: 2),
            ),
          );
      }
      return Positioned(
        left: selectedImg.offset.dx - 2,
        top: selectedImg.offset.dy - 2,
        child: Transform.scale(
          scale: selectedImg.scale,
          child: SizedBox(width: 104, height: 104, child: highlightShape),
        ),
      );
    }

    // Generic highlight for text and date
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.pinkAccent.withOpacity(0.7), width: 2),
        borderRadius: BorderRadius.circular(15.0),
      ),
    );
  }

  Widget _buildShapedImage(ImageItem item) {
    Widget imageWidget = SizedBox(
      width: 100,
      height: 100,
      child: ClipRect(
        child: Transform.translate(
          offset: item.frameOffset,
          child: Transform.scale(
            scale: item.frameScale,
            alignment: Alignment.center,
            child: Image.file(item.file, fit: BoxFit.cover),
          ),
        ),
      ),
    );

    switch (item.shape) {
      case memory_model.ImageShape.circle:
        return ClipOval(child: imageWidget);
      case memory_model.ImageShape.heart:
        return ClipPath(clipper: HeartClipper(), child: imageWidget);
      case memory_model.ImageShape.rectangle:
      default:
        return ClipRRect(borderRadius: BorderRadius.circular(12), child: imageWidget);
    }
  }

  Widget _buildTextField() => TextField(
      controller: _textController,
      decoration: const InputDecoration(labelText: 'Racontez votre souvenir...'),
      maxLines: 2,
      minLines: 1);

  Widget _buildToolbar() => Container(
        color: Colors.white,
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildToolSelectionRow(),
              if (_activeTool != memory_model.Tool.none) const Divider(height: 1, indent: 16, endIndent: 16),
              if (_activeTool == memory_model.Tool.background) _buildBackgroundControls(),
              if ((_activeTool == memory_model.Tool.image || _activeTool == memory_model.Tool.imageFrame) &&
                  _selectedImage != null)
                _buildImageControls(),
              if (_activeTool == memory_model.Tool.text) _buildTextControls(),
              if (_activeTool == memory_model.Tool.date) _buildDateControls(),
            ],
          ),
        ),
      );

  Widget _buildToolSelectionRow() => Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildIconButton(
              icon: Icons.photo_library_outlined,
              label: 'Fond',
              isSelected: _activeTool == memory_model.Tool.background,
              onPressed: () => setState(() {
                    _activeTool = _activeTool == memory_model.Tool.background
                        ? memory_model.Tool.none
                        : memory_model.Tool.background;
                    _selectedItemId = null;
                  })),
          _buildIconButton(
              icon: Icons.image_outlined,
              label: 'Image',
              isSelected: _activeTool == memory_model.Tool.image || _activeTool == memory_model.Tool.imageFrame,
              onPressed: () => setState(() {
                if (_selectedItemId != null) {
                   _activeTool = _activeTool == memory_model.Tool.image ? memory_model.Tool.none : memory_model.Tool.image;
                } else if (_images.isNotEmpty) {
                  _selectedItemId = _images.last.id;
                  _activeTool = memory_model.Tool.image;
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Ajoutez d'abord une image.")));
                }
              })),
          _buildIconButton(
              icon: Icons.text_fields_rounded,
              label: 'Texte',
              isSelected: _activeTool == memory_model.Tool.text,
              onPressed: () => setState(() {
                    _activeTool = _activeTool == memory_model.Tool.text ? memory_model.Tool.none : memory_model.Tool.text;
                    _selectedItemId = null;
                  })),
          _buildIconButton(
              icon: Icons.calendar_today_outlined,
              label: 'Date',
              isSelected: _activeTool == memory_model.Tool.date,
              onPressed: () => setState(() {
                    _activeTool = _activeTool == memory_model.Tool.date ? memory_model.Tool.none : memory_model.Tool.date;
                    _selectedItemId = null;
                  })),
          _buildIconButton(icon: Icons.save_alt_rounded, label: 'Sauver', onPressed: _saveMemory),
        ],
      );

  Widget _buildBackgroundControls() => Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          Text('Opacité', style: GoogleFonts.lato(fontWeight: FontWeight.bold)),
          IconButton(
              icon: Icon(_isBackgroundLocked ? Icons.lock_outline : Icons.lock_open_outlined),
              color: _isBackgroundLocked ? Colors.grey : Colors.pinkAccent,
              tooltip: "Verrouiller le fond",
              onPressed: () => setState(() => _isBackgroundLocked = !_isBackgroundLocked))
        ]),
        Slider(
            value: _backgroundOpacity,
            min: 0.0,
            max: 1.0,
            activeColor: Colors.pinkAccent,
            inactiveColor: Colors.pink[100],
            onChanged: (v) => setState(() => _backgroundOpacity = v))
      ]);

  Widget _buildImageControls() => Column(children: [
        Text("Outils Image", style: GoogleFonts.lato(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          _buildShapeButton(memory_model.ImageShape.rectangle, Icons.crop_square),
          _buildShapeButton(memory_model.ImageShape.circle, Icons.circle_outlined),
          _buildShapeButton(memory_model.ImageShape.heart, Icons.favorite_border),
          const SizedBox(height: 48, child: VerticalDivider(thickness: 1, width: 20)),
          IconButton(
              icon: const Icon(Icons.center_focus_strong_outlined),
              tooltip: "Recadrer l'image",
              color: _activeTool == memory_model.Tool.imageFrame ? Colors.pinkAccent : Colors.grey,
              onPressed: () => setState(() => _activeTool =
                  _activeTool == memory_model.Tool.imageFrame ? memory_model.Tool.image : memory_model.Tool.imageFrame)),
          IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: "Supprimer l'image",
              color: Colors.redAccent,
              onPressed: _deleteSelectedImage)
        ])
      ]);

  Widget _buildTextControls() {
    return Column(
      children: [
        Text("Couleur du Texte", style: GoogleFonts.lato(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: _colorPalette
                .map((color) => _buildColorChoiceButton(
                    color, _textColor == color, () => setState(() => _textColor = color)))
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildDateControls() {
    return Column(
      children: [
        Text("Couleur de la Date", style: GoogleFonts.lato(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: _colorPalette
                .map((color) => _buildColorChoiceButton(
                    color, _dateColor == color, () => setState(() => _dateColor = color)))
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildColorChoiceButton(Color color, bool isSelected, VoidCallback onPressed) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? Colors.pinkAccent : Colors.grey.shade300,
            width: 3,
          ),
        ),
      ),
    );
  }

  Widget _buildShapeButton(memory_model.ImageShape shape, IconData icon) => ElevatedButton(
        onPressed: () => setState(() {
          final selectedImg = _selectedImage;
          if (selectedImg != null) selectedImg.shape = shape;
        }),
        style: ElevatedButton.styleFrom(
          shape: const CircleBorder(),
          padding: const EdgeInsets.all(16),
          backgroundColor: _selectedImage?.shape == shape ? Colors.pinkAccent : Colors.white,
          foregroundColor: _selectedImage?.shape == shape ? Colors.white : Colors.pinkAccent,
          side: const BorderSide(color: Colors.pinkAccent),
        ),
        child: Icon(icon, size: 28),
      );

  Widget _buildIconButton(
          {required IconData icon, required String label, bool isSelected = false, required VoidCallback onPressed}) =>
      InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: isSelected ? Colors.pinkAccent : Colors.grey[700]!, size: 28),
            const SizedBox(height: 4),
            Text(label,
                style: GoogleFonts.lato(
                    color: isSelected ? Colors.pinkAccent : Colors.grey[700]!,
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal))
          ]),
        ),
      );
}

class HeartClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final Path path = Path();
    path.moveTo(size.width / 2, size.height * 0.4);
    path.cubicTo(size.width * 0.2, size.height * 0.1, -size.width * 0.25, size.height * 0.6, size.width / 2, size.height);
    path.cubicTo(size.width * 1.25, size.height * 0.6, size.width * 0.8, size.height * 0.1, size.width / 2, size.height * 0.4);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
