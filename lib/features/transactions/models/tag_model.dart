import 'package:equatable/equatable.dart';

/// Entitas Tag Transaksi (`#tag`) untuk pengelompokan fleksibel lintas kategori.
class TagModel extends Equatable {
  const TagModel({
    required this.id,
    required this.name,
    this.colorHex = '#0F5247',
  });

  factory TagModel.fromMap(Map<String, Object?> map) {
    return TagModel(
      id: (map['id'] as int?) ?? 0,
      name: (map['name'] as String?) ?? '',
      colorHex: (map['color_hex'] as String?) ?? '#0F5247',
    );
  }

  final int id;
  final String name;
  final String colorHex;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'name': name,
        'color_hex': colorHex,
      };

  @override
  List<Object?> get props => <Object?>[id, name, colorHex];
}
