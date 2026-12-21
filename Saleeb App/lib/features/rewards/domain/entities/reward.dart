import 'package:equatable/equatable.dart';

/// A shop section (tab). Created and renamed by shop managers.
class ShopCategory extends Equatable {
  const ShopCategory({required this.id, required this.name});

  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

class Reward extends Equatable {
  const Reward({
    required this.id,
    required this.title,
    required this.price,
    required this.category,
    required this.image,
    required this.stock,
    this.oldPrice,
    this.subtitle = '',
    this.featured = false,
    this.enabled = true,
    this.archived = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final int price;
  final int? oldPrice;
  /// Id of a [ShopCategory].
  final String category;
  final String image;
  final int stock;
  final bool featured;

  /// Hidden from the shop while `false` (kept for the managers).
  final bool enabled;
  final bool archived;

  bool get visibleToStudents => enabled && !archived;

  @override
  List<Object?> get props => [
    id,
    title,
    subtitle,
    price,
    oldPrice,
    category,
    image,
    stock,
    featured,
    enabled,
    archived,
  ];
}

class RedeemReceipt extends Equatable {
  const RedeemReceipt({required this.reward, required this.newBalance});

  final Reward reward;
  final int newBalance;

  @override
  List<Object?> get props => [reward, newBalance];
}
