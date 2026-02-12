import 'package:flutter/material.dart';

enum Tool { none, background, image, imageFrame, text, date }
enum ImageShape { rectangle, circle, heart }

class MemoryImage {
  final String path;
  final double positionX;
  final double positionY;
  final double scale;
  final ImageShape shape;
  final double frameOffsetX;
  final double frameOffsetY;
  final double frameScale;

  MemoryImage({
    required this.path,
    required this.positionX,
    required this.positionY,
    this.scale = 1.0,
    this.shape = ImageShape.rectangle,
    this.frameOffsetX = 0.0,
    this.frameOffsetY = 0.0,
    this.frameScale = 1.0,
  });

  factory MemoryImage.fromJson(Map<String, dynamic> json) {
    return MemoryImage(
      path: json['path'],
      positionX: json['positionX'] ?? 0.0,
      positionY: json['positionY'] ?? 0.0,
      scale: json['scale'] ?? 1.0,
      shape: ImageShape.values.firstWhere((e) => e.toString() == json['shape'], orElse: () => ImageShape.rectangle),
      frameOffsetX: json['frameOffsetX'] ?? 0.0,
      frameOffsetY: json['frameOffsetY'] ?? 0.0,
      frameScale: json['frameScale'] ?? 1.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'path': path,
        'positionX': positionX,
        'positionY': positionY,
        'scale': scale,
        'shape': shape.toString(),
        'frameOffsetX': frameOffsetX,
        'frameOffsetY': frameOffsetY,
        'frameScale': frameScale,
      };
}

class Memory {
  final String id;
  final List<MemoryImage> images;
  final String? backgroundImagePath;
  final String date;
  final String text;

  final double textPositionX;
  final double textPositionY;
  final int textColorValue;

  final double datePositionX;
  final double datePositionY;
  final int dateColorValue;

  final double backgroundOpacity;
  final double backgroundScale;
  final double backgroundOffsetX;
  final double backgroundOffsetY;

  Memory({
    String? id,
    this.images = const [],
    this.backgroundImagePath,
    required this.date,
    required this.text,
    this.textPositionX = 0.5,
    this.textPositionY = 0.7,
    this.textColorValue = 0xFFFFFFFF, // Default to white
    this.datePositionX = 0.5,
    this.datePositionY = 0.6,
    this.dateColorValue = 0xFFFFFFFF, // Default to white
    this.backgroundOpacity = 0.3,
    this.backgroundScale = 1.0,
    this.backgroundOffsetX = 0.0,
    this.backgroundOffsetY = 0.0,
  }) : id = id ?? DateTime.now().millisecondsSinceEpoch.toString();

  Color get textColor => Color(textColorValue);
  Color get dateColor => Color(dateColorValue);

  factory Memory.fromJson(Map<String, dynamic> json) {
    var imagesList = json['images'] as List?;
    List<MemoryImage> memoryImages = imagesList != null
        ? imagesList.map((i) => MemoryImage.fromJson(i)).toList()
        : [];

    return Memory(
      id: json['id'],
      images: memoryImages,
      backgroundImagePath: json['backgroundImagePath'],
      date: json['date'],
      text: json['text'],
      textPositionX: json['textPositionX'] ?? 0.5,
      textPositionY: json['textPositionY'] ?? 0.7,
      textColorValue: json['textColorValue'] ?? 0xFFFFFFFF,
      datePositionX: json['datePositionX'] ?? 0.5,
      datePositionY: json['datePositionY'] ?? 0.6,
      dateColorValue: json['dateColorValue'] ?? 0xFFFFFFFF,
      backgroundOpacity: json['backgroundOpacity'] ?? 0.3,
      backgroundScale: json['backgroundScale'] ?? 1.0,
      backgroundOffsetX: json['backgroundOffsetX'] ?? 0.0,
      backgroundOffsetY: json['backgroundOffsetY'] ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'images': images.map((i) => i.toJson()).toList(),
      'backgroundImagePath': backgroundImagePath,
      'date': date,
      'text': text,
      'textPositionX': textPositionX,
      'textPositionY': textPositionY,
      'textColorValue': textColorValue,
      'datePositionX': datePositionX,
      'datePositionY': datePositionY,
      'dateColorValue': dateColorValue,
      'backgroundOpacity': backgroundOpacity,
      'backgroundScale': backgroundScale,
      'backgroundOffsetX': backgroundOffsetX,
      'backgroundOffsetY': backgroundOffsetY,
    };
  }
}
