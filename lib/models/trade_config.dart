import 'package:flutter/material.dart';

class TradeConfig {
  final String code, name, icon;
  final Color color, lightColor;
  const TradeConfig({
    required this.code, required this.name, required this.icon,
    required this.color, required this.lightColor,
  });
}

const List<TradeConfig> kTrades = [
  TradeConfig(code:'nag', name:'النجارة',   icon:'🪵', color:Color(0xFF1D5C3A), lightColor:Color(0xFFE8F4ED)),
  TradeConfig(code:'had', name:'الحدادة',   icon:'⚙️', color:Color(0xFF2C3E50), lightColor:Color(0xFFEAF0F6)),
  TradeConfig(code:'sib', name:'السباكة',   icon:'🔧', color:Color(0xFF0E6B8A), lightColor:Color(0xFFE1F4FA)),
  TradeConfig(code:'ele', name:'الكهرباء',  icon:'⚡', color:Color(0xFF856400), lightColor:Color(0xFFFEF9E0)),
  TradeConfig(code:'naq', name:'النقاشة',   icon:'🎨', color:Color(0xFF6B3A8A), lightColor:Color(0xFFF5EEFB)),
  TradeConfig(code:'jbs', name:'جبس بورد',  icon:'🏗',  color:Color(0xFF3A6B5C), lightColor:Color(0xFFEAF6F2)),
  TradeConfig(code:'ser', name:'السيراميك', icon:'🪟', color:Color(0xFF8A3A3A), lightColor:Color(0xFFFBEEEE)),
  TradeConfig(code:'rxm', name:'الرخام',    icon:'💎', color:Color(0xFF2A5A7A), lightColor:Color(0xFFE8F4FB)),
  TradeConfig(code:'mhx', name:'المحارة',   icon:'🧱', color:Color(0xFF7A5A2A), lightColor:Color(0xFFFBF5E8)),
  TradeConfig(code:'mbn', name:'المباني',   icon:'🏢', color:Color(0xFF3A5A8A), lightColor:Color(0xFFEEF2FB)),
  TradeConfig(code:'ard', name:'الأرضيات',  icon:'🟫', color:Color(0xFF5A4A2A), lightColor:Color(0xFFF5F0E8)),
  TradeConfig(code:'khr', name:'الخرسانة',  icon:'🏛',  color:Color(0xFF2A4A2A), lightColor:Color(0xFFEEF5EE)),
];
