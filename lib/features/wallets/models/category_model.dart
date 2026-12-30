import 'package:equatable/equatable.dart';

class CategoryModel extends Equatable {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.type,
    required this.iconName,
    required this.colorHex,
    this.isDefault = false,
    this.sortOrder = 0,
  });

  factory CategoryModel.fromMap(Map<String, Object?> map) {
    return CategoryModel(
      id: (map['id'] as int?) ?? 0,
      name: (map['name'] as String?) ?? '',
      type: (map['type'] as String?) ?? 'EXPENSE',
      iconName: (map['icon_name'] as String?) ?? 'more_horizontal',
      colorHex: (map['color_hex'] as String?) ?? '#0F5247',
      isDefault: ((map['is_default'] as int?) ?? 0) == 1,
      sortOrder: (map['sort_order'] as int?) ?? (map['id'] as int?) ?? 0,
    );
  }

  final int id;
  final String name;
  final String type; // 'INCOME' or 'EXPENSE'
  final String iconName;
  final String colorHex;
  final bool isDefault;
  final int sortOrder;

  CategoryModel copyWith({
    int? id,
    String? name,
    String? type,
    String? iconName,
    String? colorHex,
    bool? isDefault,
    int? sortOrder,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      iconName: iconName ?? this.iconName,
      colorHex: colorHex ?? this.colorHex,
      isDefault: isDefault ?? this.isDefault,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'name': name,
      'type': type,
      'icon_name': iconName,
      'color_hex': colorHex,
      'is_default': isDefault ? 1 : 0,
      'sort_order': sortOrder,
    };
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        name,
        type,
        iconName,
        colorHex,
        isDefault,
        sortOrder,
      ];
}

