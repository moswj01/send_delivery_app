import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:send/app/config/api_config.dart';

class DeliveryRateService {
  /// Stream for real-time delivery rate updates every 30 seconds
  /// Aligns with API by passing the current `machineSize` as a query param.
  static Stream<DeliveryRate?> deliveryRateStream({
    Duration interval = const Duration(seconds: 30),
  }) async* {
    while (true) {
      yield await fetchDeliveryRate();
      await Future.delayed(interval);
    }
  }

  static const String _baseUrl = '${ApiConfig.api}';

  static Future<DeliveryRate?> fetchDeliveryRate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      final uri = Uri.parse('$_baseUrl/delivery-rates');
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );
      if (kDebugMode) {
        final masked = token.isEmpty
            ? '(empty)'
            : (token.length <= 6
                  ? token
                  : '${token.substring(0, 6)}...(${token.length} chars)');
        print('[DeliveryRate] GET $uri with token: $masked');
      }
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (kDebugMode) {
          print('[DeliveryRate] Response: $data');
        }
        // Support Strapi v5 format: { data: [ { id, documentId, field1, field2, ... } ] }
        // Note: Strapi v5 no longer uses 'attributes' wrapper, fields are directly in the object
        Map<String, dynamic> payload = <String, dynamic>{};
        if (data is Map<String, dynamic>) {
          if (data['data'] is List && (data['data'] as List).isNotEmpty) {
            // Strapi v5 array format - fields are directly in the object (no attributes)
            final firstItem = (data['data'] as List).first;
            if (firstItem is Map<String, dynamic>) {
              payload = Map<String, dynamic>.from(firstItem);
            }
          } else if (data['data'] is Map<String, dynamic>) {
            // Strapi v5 single object format
            payload = Map<String, dynamic>.from(
              data['data'] as Map<String, dynamic>,
            );
          } else {
            // Plain object format
            payload = data;
          }
        }
        if (kDebugMode) {
          print('[DeliveryRate] Parsed payload: $payload');
        }
        final result = DeliveryRate.fromJson(payload);
        if (kDebugMode) {
          print(
            '[DeliveryRate] Result: bikePrice=${result.bikePrice}, carPrice=${result.carPrice}, price=${result.price}',
          );
        }
        return result;
      } else {
        print('Failed to fetch delivery rate: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Error fetching delivery rate: $e');
      return null;
    }
  }
}

class DeliveryRate {
  final int id;
  final double price; // generic price or legacy field
  final double bikePrice; // legacy field when API returns per-vehicle prices
  final double carPrice; // legacy field when API returns per-vehicle prices
  final double fee; // new API field for computed fee
  final String? deliveryType; // 'car' | 'motorcycle' if provided by API
  final DateTime? publishedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  DeliveryRate({
    required this.id,
    required this.price,
    required this.bikePrice,
    required this.carPrice,
    required this.fee,
    this.deliveryType,
    this.publishedAt,
    this.createdAt,
    this.updatedAt,
  });

  factory DeliveryRate.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic value) {
      if (value == null) return 0;
      if (value is int) return value;
      if (value is String) return int.tryParse(value) ?? 0;
      return 0;
    }

    double parseDouble(dynamic value) {
      if (value == null) return 0.0;
      if (value is double) return value;
      if (value is int) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? 0.0;
      return 0.0;
    }

    return DeliveryRate(
      id: parseInt(json['id']),
      // Note: backend may return 'price', 'pice', or 'nomal_price' (typos)
      price: json.containsKey('price')
          ? parseDouble(json['price'])
          : json.containsKey('nomal_price')
          ? parseDouble(json['nomal_price'])
          : parseDouble(json['pice']),
      bikePrice: parseDouble(json['bike_price']),
      carPrice: parseDouble(json['car_price']),
      fee: parseDouble(json['fee']),
      deliveryType: (json['deliveryType'] as String?)?.trim(),
      publishedAt: json['publishedAt'] != null
          ? DateTime.tryParse(json['publishedAt'].toString())
          : json['published_at'] != null
          ? DateTime.tryParse(json['published_at'].toString())
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }
}
