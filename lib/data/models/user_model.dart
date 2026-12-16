import '../../core/constants/app_constants.dart';

/// Filter options for sorting/filtering users by age category.
enum AgeCategoryFilter {
  all,
  older,
  younger,
}

extension AgeCategoryFilterLabel on AgeCategoryFilter {
  String get label {
    switch (this) {
      case AgeCategoryFilter.all:
        return 'All';
      case AgeCategoryFilter.older:
        return 'Age: Older (Above ${AppConstants.olderAgeThreshold})';
      case AgeCategoryFilter.younger:
        return 'Age: Younger (Below ${AppConstants.olderAgeThreshold})';
    }
  }
}

/// Domain model representing a user entry in the Total-X directory.
class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.phoneNumber,
    required this.age,
    this.imageUrl,
    this.localImagePath,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String phoneNumber;
  final int age;
  final String? imageUrl;
  final String? localImagePath;
  final DateTime createdAt;

  bool get isOlder => age > AppConstants.olderAgeThreshold;

  bool get isYounger => age < AppConstants.olderAgeThreshold;

  UserModel copyWith({
    String? id,
    String? name,
    String? phoneNumber,
    int? age,
    String? imageUrl,
    String? localImagePath,
    DateTime? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      age: age ?? this.age,
      imageUrl: imageUrl ?? this.imageUrl,
      localImagePath: localImagePath ?? this.localImagePath,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phoneNumber': phoneNumber,
      'age': age,
      'imageUrl': imageUrl,
      'localImagePath': localImagePath,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory UserModel.fromMap(String id, Map<String, dynamic> map) {
    return UserModel(
      id: id.isNotEmpty ? id : ((map['id'] as String?) ?? ''),
      name: (map['name'] as String?) ?? '',
      phoneNumber: (map['phoneNumber'] as String?) ?? '',
      age: (map['age'] as num?)?.toInt() ?? 0,
      imageUrl: map['imageUrl'] as String?,
      localImagePath: map['localImagePath'] as String?,
      createdAt: DateTime.tryParse((map['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
