import 'dart:convert';
import 'package:flutter/foundation.dart';

/// A model class representing a user's digital identity
class DigitalIdentity {
  /// Unique identifier for the digital identity
  final String id;

  /// User ID associated with this digital identity
  final String userId;

  /// Public key of the user's blockchain identity
  final String publicKey;

  /// Optional blockchain address of the user (Ethereum address)
  final String? blockchainAddress;

  /// Whether this identity has been verified
  final bool isVerified;

  /// Timestamp when this identity was created
  final DateTime createdAt;

  /// Timestamp when this identity was last updated
  final DateTime updatedAt;

  /// Additional metadata about this identity
  final Map<String, dynamic> metadata;

  /// Creates a new digital identity
  DigitalIdentity({
    required this.id,
    required this.userId,
    required this.publicKey,
    this.blockchainAddress,
    this.isVerified = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    Map<String, dynamic>? metadata,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now(),
        metadata = metadata ?? {};

  /// Creates a copy of this identity with updated fields
  DigitalIdentity copyWith({
    String? id,
    String? userId,
    String? publicKey,
    String? blockchainAddress,
    bool? isVerified,
    DateTime? createdAt,
    DateTime? updatedAt,
    Map<String, dynamic>? metadata,
  }) {
    return DigitalIdentity(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      publicKey: publicKey ?? this.publicKey,
      blockchainAddress: blockchainAddress ?? this.blockchainAddress,
      isVerified: isVerified ?? this.isVerified,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      metadata: metadata ?? this.metadata,
    );
  }

  /// Creates a digital identity from a JSON map
  factory DigitalIdentity.fromJson(Map<String, dynamic> json) {
    return DigitalIdentity(
      id: json['id'] as String,
      userId: json['userId'] as String,
      publicKey: json['publicKey'] as String,
      blockchainAddress: json['blockchainAddress'] as String?,
      isVerified: json['isVerified'] as bool? ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
      metadata: json['metadata'] != null
          ? Map<String, dynamic>.from(json['metadata'] as Map)
          : null,
    );
  }

  /// Converts this digital identity to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'publicKey': publicKey,
      'blockchainAddress': blockchainAddress,
      'isVerified': isVerified,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'metadata': metadata,
    };
  }

  /// Converts this digital identity to a QR code format
  String toQrData() {
    final Map<String, dynamic> qrData = {
      'id': id,
      'userId': userId,
      'publicKey': publicKey,
      'isVerified': isVerified,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };

    return jsonEncode(qrData);
  }

  /// Creates a digital identity from QR code data
  static DigitalIdentity? fromQrData(String qrData) {
    try {
      final Map<String, dynamic> data =
          jsonDecode(qrData) as Map<String, dynamic>;

      // Validate required fields
      if (!data.containsKey('id') ||
          !data.containsKey('userId') ||
          !data.containsKey('publicKey')) {
        debugPrint('Invalid QR data: missing required fields');
        return null;
      }

      return DigitalIdentity(
        id: data['id'] as String,
        userId: data['userId'] as String,
        publicKey: data['publicKey'] as String,
        isVerified: data['isVerified'] as bool? ?? false,
        blockchainAddress: data['blockchainAddress'] as String?,
        metadata: {'qrTimestamp': data['timestamp']},
      );
    } catch (e) {
      debugPrint('Error parsing QR data: $e');
      return null;
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is DigitalIdentity &&
        other.id == id &&
        other.userId == userId &&
        other.publicKey == publicKey &&
        other.blockchainAddress == blockchainAddress &&
        other.isVerified == isVerified;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        userId.hashCode ^
        publicKey.hashCode ^
        blockchainAddress.hashCode ^
        isVerified.hashCode;
  }

  @override
  String toString() {
    return 'DigitalIdentity(id: $id, userId: $userId, isVerified: $isVerified)';
  }
}
