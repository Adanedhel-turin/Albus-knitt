import 'package:flutter/material.dart';

class PaletteItem {
  final String id;
  final String name;
  final Color color;
  final String symbol;

  const PaletteItem({
    required this.id,
    required this.name,
    required this.color,
    required this.symbol,
  });

  PaletteItem copyWith({
    String? id,
    String? name,
    Color? color,
    String? symbol,
  }) {
    return PaletteItem(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      symbol: symbol ?? this.symbol,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'color': color.toARGB32(),
      'symbol': symbol,
    };
  }

  factory PaletteItem.fromJson(Map<String, dynamic> json) {
    return PaletteItem(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Barva',
      color: Color((json['color'] as int?) ?? 0xFF000000),
      symbol: json['symbol'] as String? ?? '',
    );
  }
}