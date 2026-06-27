import 'package:flutter/material.dart';
import '../../models/category.dart';

class CategoryIconMapper {
  static IconData getIcon(Category? category) {
    if (category == null) return Icons.category_rounded;
    return getIconByEmojiOrName(category.emoji, category.name);
  }

  static IconData getIconByEmojiOrName(String emoji, [String name = '']) {
    final cleanEmoji = emoji.trim();
    final lowerName = name.toLowerCase().trim();

    // Direct Emoji mappings
    switch (cleanEmoji) {
      case '🍔': return Icons.restaurant_rounded;
      case '🍕': return Icons.local_pizza_rounded;
      case '☕': return Icons.local_cafe_rounded;
      case '🚗': return Icons.directions_car_rounded;
      case '🚕': return Icons.local_taxi_rounded;
      case '🛍️': return Icons.shopping_bag_rounded;
      case '🛒': return Icons.shopping_cart_rounded;
      case '🎬': return Icons.movie_rounded;
      case '💊': return Icons.medical_services_rounded;
      case '💡': return Icons.lightbulb_rounded;
      case '🏠': return Icons.home_rounded;
      case '📚': return Icons.school_rounded;
      case '✈️': return Icons.flight_rounded;
      case '💆': return Icons.spa_rounded;
      case '📱': return Icons.smartphone_rounded;
      case '🎁': return Icons.card_giftcard_rounded;
      case '📦': return Icons.inventory_2_rounded;
      case '💵': return Icons.payments_rounded;
      case '💰': return Icons.savings_rounded;
      case '⚡': return Icons.bolt_rounded;
      case '🎯': return Icons.track_changes_rounded;
      case '📈': return Icons.trending_up_rounded;
      case '📊': return Icons.bar_chart_rounded;
      case '🔮': return Icons.auto_awesome_rounded;
      case '🔒': return Icons.lock_rounded;
    }

    // Name keyword fallbacks
    if (lowerName.contains('food') || lowerName.contains('din') || lowerName.contains('eat') || lowerName.contains('lunch')) {
      return Icons.restaurant_rounded;
    }
    if (lowerName.contains('transport') || lowerName.contains('cab') || lowerName.contains('auto') || lowerName.contains('commute')) {
      return Icons.directions_car_rounded;
    }
    if (lowerName.contains('shop') || lowerName.contains('buy')) {
      return Icons.shopping_bag_rounded;
    }
    if (lowerName.contains('grocer') || lowerName.contains('supermarket')) {
      return Icons.shopping_cart_rounded;
    }
    if (lowerName.contains('health') || lowerName.contains('med') || lowerName.contains('doctor')) {
      return Icons.medical_services_rounded;
    }
    if (lowerName.contains('utilit') || lowerName.contains('bill') || lowerName.contains('electric')) {
      return Icons.lightbulb_rounded;
    }
    if (lowerName.contains('rent') || lowerName.contains('home') || lowerName.contains('house')) {
      return Icons.home_rounded;
    }
    if (lowerName.contains('sal')) {
      return Icons.payments_rounded;
    }

    return Icons.category_rounded;
  }
}
