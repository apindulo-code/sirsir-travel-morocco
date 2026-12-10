import 'package:flutter/material.dart';

class TouristPlace {
  final String name;
  final String city;
  final String description;
  final double latitude;
  final double longitude;
  final String? sourceUrl;
  final String? imageAsset;
  const TouristPlace({
    required this.name,
    required this.city,
    required this.description,
    required this.latitude,
    required this.longitude,
    this.sourceUrl,
    this.imageAsset,
  });

  IconData get icon {
    if (name.contains('قصبة') || name.contains('قصر')) {
      return Icons.account_balance_rounded;
    }
    if (name.contains('شلال') || name.contains('خليج') || name.contains('رأس الماء')) {
      return Icons.water_rounded;
    }
    if (name.contains('مغارة')) {
      return Icons.landscape_rounded;
    }
    if (name.contains('مدينة') || name.contains('مركب')) {
      return Icons.location_city_rounded;
    }
    return Icons.place_rounded;
  }
}
