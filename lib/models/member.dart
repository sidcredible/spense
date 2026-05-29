import 'package:flutter/material.dart';

class Member {
  final String id;
  final String name;
  final String? phone;
  final String? avatarUrl;
  final Color color;

  const Member({
    required this.id,
    required this.name,
    this.phone,
    this.avatarUrl,
    required this.color,
  });

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'avatarUrl': avatarUrl,
        'color': color.value,
      };

  factory Member.fromJson(Map<String, dynamic> json) => Member(
        id: json['id'] as String,
        name: json['name'] as String,
        phone: json['phone'] as String?,
        avatarUrl: json['avatarUrl'] as String?,
        color: Color(json['color'] as int),
      );
}
