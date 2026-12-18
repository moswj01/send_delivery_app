// To parse this JSON data, do
//
//     final order = orderFromJson(jsonString);

import 'dart:convert';

List<Order> orderFromJson(String str) =>
    List<Order>.from(json.decode(str).map((x) => Order.fromJson(x)));

String orderToJson(List<Order> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class Order {
  int id;
  String? documentId; // Strapi v5 uses documentId for PUT/DELETE operations
  String customerName;
  String customerPhone;
  double customerLat;
  double customerLng;
  double storeLat;
  double storeLng;
  String orderDetails;
  dynamic riderName;
  String orderStatus;
  int totalAmount;
  DateTime publishedAt;
  DateTime createdAt;
  DateTime updatedAt;
  String note;

  Order({
    required this.id,
    this.documentId,
    required this.customerName,
    required this.customerPhone,
    required this.customerLat,
    required this.customerLng,
    required this.storeLat,
    required this.storeLng,
    required this.orderDetails,
    required this.riderName,
    required this.orderStatus,
    required this.totalAmount,
    required this.publishedAt,
    required this.createdAt,
    required this.updatedAt,
    this.note = '',
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    // Helper function to safely parse datetime
    DateTime parseDateTime(dynamic dateStr) {
      if (dateStr == null) return DateTime.now();
      if (dateStr is String) {
        try {
          return DateTime.parse(dateStr);
        } catch (e) {
          print('Error parsing date: $dateStr - $e');
          return DateTime.now();
        }
      }
      return DateTime.now();
    }

    // Helper function to safely parse double
    double parseDouble(dynamic value) {
      if (value == null) return 0.0;
      if (value is double) return value;
      if (value is int) return value.toDouble();
      if (value is String) {
        try {
          return double.parse(value);
        } catch (e) {
          print('Error parsing double: $value - $e');
          return 0.0;
        }
      }
      return 0.0;
    }

    // Helper function to safely parse int
    int parseInt(dynamic value) {
      if (value == null) return 0;
      if (value is int) return value;
      if (value is double) return value.toInt();
      if (value is String) {
        try {
          return int.parse(value);
        } catch (e) {
          try {
            return double.parse(value).toInt();
          } catch (e2) {
            print('Error parsing int: $value - $e2');
            return 0;
          }
        }
      }
      return 0;
    }

    try {
      // Strapi v5 format: { id, documentId, attributes: {...} } or flat { id, documentId, field1, ... }
      final Map<String, dynamic> attributes;
      final int orderId;
      final String? docId;

      if (json.containsKey('attributes')) {
        // Strapi v5 nested format
        attributes = json['attributes'] as Map<String, dynamic>;
        orderId = parseInt(json['id']);
        docId = json['documentId']?.toString();
      } else {
        // Strapi v5 flat format or legacy format
        attributes = json;
        orderId = parseInt(json['id']);
        docId = json['documentId']?.toString();
      }

      return Order(
        id: orderId,
        documentId: docId,
        customerName: attributes["customer_name"]?.toString() ?? '',
        customerPhone: attributes["customer_phone"]?.toString() ?? '',
        customerLat: parseDouble(attributes["customer_lat"]),
        customerLng: parseDouble(attributes["customer_lng"]),
        storeLat: parseDouble(attributes["store_lat"]),
        storeLng: parseDouble(attributes["store_lng"]),
        orderDetails: attributes["order_details"]?.toString() ?? '',
        riderName: attributes["rider_name"],
        orderStatus: attributes["order_status"]?.toString() ?? 'pending',
        totalAmount: parseInt(attributes["total_amount"]),
        publishedAt: parseDateTime(
          attributes["published_at"] ?? attributes["publishedAt"],
        ),
        createdAt: parseDateTime(
          attributes["created_at"] ?? attributes["createdAt"],
        ),
        updatedAt: parseDateTime(
          attributes["updated_at"] ?? attributes["updatedAt"],
        ),
        note: attributes["note"]?.toString() ?? '',
      );
    } catch (e) {
      print('Error creating Order from JSON: $e');
      print('JSON data: $json');
      rethrow;
    }
  }

  Map<String, dynamic> toJson() => {
    "id": id,
    "documentId": documentId,
    "customer_name": customerName,
    "customer_phone": customerPhone,
    "customer_lat": customerLat,
    "customer_lng": customerLng,
    "store_lat": storeLat,
    "store_lng": storeLng,
    "order_details": orderDetails,
    "rider_name": riderName,
    "order_status": orderStatus,
    "total_amount": totalAmount,
    "published_at": publishedAt.toIso8601String(),
    "created_at": createdAt.toIso8601String(),
    "updated_at": updatedAt.toIso8601String(),
    "note": note,
  };
}
