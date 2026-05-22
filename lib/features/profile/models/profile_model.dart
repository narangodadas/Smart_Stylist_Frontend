import 'package:flutter/material.dart';

class ProfileModel {
  final String uid;
  final String fullName;
  final String email;
  final String gender;
  final String age;
  final String? skinColor;
  final String? profession;
  final List<String> preferredOutfits;
  final List<PreferredColor> preferredColors;
  final String? profileImagePath;
  final DateTime createdAt;
  final DateTime updatedAt;

  ProfileModel({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.gender,
    required this.age,
    this.skinColor,
    this.profession,
    required this.preferredOutfits,
    required this.preferredColors,
    this.profileImagePath,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isComplete {
    // Required fields: fullName, email, gender, age, skinColor, profession, preferredColors (at least 1), profileImagePath
    return fullName.trim().isNotEmpty &&
        email.trim().isNotEmpty &&
        gender.trim().isNotEmpty &&
        age.trim().isNotEmpty &&
        (skinColor != null && skinColor!.trim().isNotEmpty) &&
        (profession != null && profession!.trim().isNotEmpty) &&
        preferredColors.isNotEmpty &&
        (profileImagePath != null && profileImagePath!.trim().isNotEmpty);
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'fullName': fullName,
      'email': email,
      'gender': gender,
      'age': age,
      'skinColor': skinColor,
      'profession': profession,
      'preferredOutfits': preferredOutfits,
      'preferredColors': preferredColors.map((c) => c.toJson()).toList(),
      'profileImagePath': profileImagePath,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      uid: json['uid'] ?? '',
      fullName: json['fullName'] ?? '',
      email: json['email'] ?? '',
      gender: json['gender'] ?? '',
      age: json['age'] ?? '',
      skinColor: json['skinColor'],
      profession: json['profession'],
      preferredOutfits: List<String>.from(json['preferredOutfits'] ?? []),
      preferredColors: (json['preferredColors'] as List?)
          ?.map((c) => PreferredColor.fromJson(c))
          .toList() ?? [],
      profileImagePath: json['profileImagePath'],
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? DateTime.now(),
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()) ?? DateTime.now(),
    );
  }

  ProfileModel copyWith({
    String? fullName,
    String? age,
    String? gender,
    String? skinColor,
    String? profession,
    List<String>? preferredOutfits,
    List<PreferredColor>? preferredColors,
    String? profileImagePath,
  }) {
    return ProfileModel(
      uid: uid,
      fullName: fullName ?? this.fullName,
      email: email,
      gender: gender ?? this.gender,
      age: age ?? this.age,
      skinColor: skinColor ?? this.skinColor,
      profession: profession ?? this.profession,
      preferredOutfits: preferredOutfits ?? this.preferredOutfits,
      preferredColors: preferredColors ?? this.preferredColors,
      profileImagePath: profileImagePath ?? this.profileImagePath,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}

// New class for preferred colors
class PreferredColor {
  final String name;
  final int value;
  final String hexCode;

  PreferredColor({
    required this.name,
    required this.value,
    required this.hexCode,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'value': value,
      'hexCode': hexCode,
    };
  }

  factory PreferredColor.fromJson(Map<String, dynamic> json) {
    return PreferredColor(
      name: json['name'] ?? '',
      value: json['value'] ?? 0,
      hexCode: json['hexCode'] ?? '#000000',
    );
  }

  Color get color => Color(value);
}