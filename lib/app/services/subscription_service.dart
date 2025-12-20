import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../modules/pod/views/pod_view.dart';

class Subscription {
  final String dataId;
  final String title;
  final String channel;
  final Color cardColor;
  final PatternType pattern;
  final DateTime subscribedAt;

  Subscription({
    required this.dataId,
    required this.title,
    required this.channel,
    required this.cardColor,
    required this.pattern,
    required this.subscribedAt,
  });

  Map<String, dynamic> toJson() => {
    'dataId': dataId,
    'title': title,
    'channel': channel,
    'cardColor': cardColor.value,
    'pattern': pattern.index,
    'subscribedAt': subscribedAt.toIso8601String(),
  };

  factory Subscription.fromJson(Map<String, dynamic> json) => Subscription(
    dataId: json['dataId'],
    title: json['title'],
    channel: json['channel'],
    cardColor: Color(json['cardColor']),
    pattern: PatternType.values[json['pattern']],
    subscribedAt: DateTime.parse(json['subscribedAt']),
  );
}

class SubscriptionService extends GetxService {
  final subscriptions = <Subscription>[].obs;
  late Box<String> _subsBox;

  Future<SubscriptionService> init() async {
    _subsBox = await Hive.openBox<String>('subscriptions');
    _loadSubscriptions();
    return this;
  }

  void _loadSubscriptions() {
    final subsList = <Subscription>[];
    for (final key in _subsBox.keys) {
      try {
        final jsonStr = _subsBox.get(key);
        if (jsonStr != null) {
          subsList.add(Subscription.fromJson(jsonDecode(jsonStr)));
        }
      } catch (e) {
        print('Error loading subscription $key: $e');
      }
    }
    subsList.sort((a, b) => b.subscribedAt.compareTo(a.subscribedAt));
    subscriptions.value = subsList;
  }

  void _saveSubscriptions() {
    _subsBox.clear();
    for (final sub in subscriptions) {
      _subsBox.put(sub.dataId, jsonEncode(sub.toJson()));
    }
  }

  bool isSubscribed(String dataId) {
    return subscriptions.any((s) => s.dataId == dataId);
  }

  void subscribe({
    required String dataId,
    required String title,
    required String channel,
    required Color cardColor,
    required PatternType pattern,
  }) {
    if (isSubscribed(dataId)) return;
    
    final sub = Subscription(
      dataId: dataId,
      title: title,
      channel: channel,
      cardColor: cardColor,
      pattern: pattern,
      subscribedAt: DateTime.now(),
    );
    subscriptions.insert(0, sub);
    _saveSubscriptions();
  }

  void unsubscribe(String dataId) {
    subscriptions.removeWhere((s) => s.dataId == dataId);
    _saveSubscriptions();
  }
}
