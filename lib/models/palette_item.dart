import 'package:flutter/material.dart';

class PaletteItem {
  final String id;
  final String name;
  final Color color;
  final String symbol;
  final String materialCode;
  final String note;

  const PaletteItem({
    required this.id,
    required this.name,
    required this.color,
    required this.symbol,
    this.materialCode = '',
    this.note = '',
  });

  PaletteItem copyWith({
    String? id,
    String? name,
    Color? color,
    String? symbol,
    String? materialCode,
    String? note,
  }) {
    return PaletteItem(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      symbol: symbol ?? this.symbol,
      materialCode: materialCode ?? this.materialCode,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'color': color.toARGB32(),
      'symbol': symbol,
      'materialCode': materialCode,
      'note': note,
    };
  }

  factory PaletteItem.fromJson(Map<String, dynamic> json) {
    final rawColor = json['color'];
    int argb = 0xFF000000;
    if (rawColor is int) {
      argb = rawColor;
    } else if (rawColor is num) {
      argb = rawColor.toInt();
    } else if (rawColor is String) {
      argb = int.tryParse(rawColor) ?? 0xFF000000;
    }

    return PaletteItem(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Barva',
      color: Color(argb),
      symbol: json['symbol'] as String? ?? '',
      materialCode: json['materialCode'] as String? ?? '',
      note: json['note'] as String? ?? '',
    );
  }
}