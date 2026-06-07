import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:web3dart/web3dart.dart';
import 'package:http/http.dart' as http;

import 'package:digital_identity_demo/services/env_service.dart';
import 'package:digital_identity_demo/services/secure_storage_service.dart';

/// Service for interacting with blockchain networks
class Web3Service {
  final Web3Client? _client;
  final EnvService _envService;
  final SecureStorageService _secureStorage;
  bool _isInitialized = false;

  /// The contract address for the digital identity smart contract
  late final EthereumAddress _contractAddress;

  /// The ABI of the smart contract (simplified for this demo)
  late final String _contractABI;

  /// The deployed contract
  late final DeployedContract _contract;

  /// Whether the service is initialized
  bool get isInitialized => _isInitialized;

  /// The current blockchain network URL
  String get networkUrl => _envService.blockchainNetworkUrl;

  /// Constructor
  Web3Service({
    required EnvService envService,
    required SecureStorageService secureStorage,
    Web3Client? client,
  })  : _envService = envService,
        _secureStorage = secureStorage,
        _client = client;

  /// Initialize the Web3 service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Make sure secure storage is initialized
      if (!_secureStorage.isInitialized) {
        await _secureStorage.initialize();
      }

      final networkUrl = _envService.blockchainNetworkUrl;

      // Skip initialization if no network URL is provided
      if (networkUrl.isEmpty) {
        debugPrint(
            'Web3Service: No blockchain network URL provided, skipping initialization');
        return;
      }

      final client = _client ?? Web3Client(networkUrl, http.Client());

      // Load contract address
      final contractAddressHex = _envService.contractAddress;
      _contractAddress = EthereumAddress.fromHex(contractAddressHex);

      // Load contract ABI (would typically be loaded from a JSON file)
      _contractABI = await _loadContractABI();

      // Create the contract
      _contract = DeployedContract(
        ContractAbi.fromJson(_contractABI, 'DigitalIdentity'),
        _contractAddress,
      );

      _isInitialized = true;
      debugPrint('Web3Service initialized successfully');
    } catch (e) {
      debugPrint('Error initializing Web3Service: $e');
      rethrow;
    }
  }

  /// Load the contract ABI (simplified for this demo)
  Future<String> _loadContractABI() async {
    // In a real app, this would load from an external JSON file
    // For this demo, we'll use a simplified ABI
    return jsonEncode([
      {
        "inputs": [
          {"internalType": "string", "name": "publicKey", "type": "string"}
        ],
        "name": "registerIdentity",
        "outputs": [
          {"internalType": "uint256", "name": "identityId", "type": "uint256"}
        ],
        "stateMutability": "nonpayable",
        "type": "function"
      },
      {
        "inputs": [
          {"internalType": "string", "name": "publicKey", "type": "string"}
        ],
        "name": "verifyIdentity",
        "outputs": [
          {"internalType": "bool", "name": "isVerified", "type": "bool"}
        ],
        "stateMutability": "view",
        "type": "function"
      },
      {
        "inputs": [
          {"internalType": "uint256", "name": "identityId", "type": "uint256"}
        ],
        "name": "getIdentity",
        "outputs": [
          {"internalType": "string", "name": "publicKey", "type": "string"},
          {"internalType": "address", "name": "owner", "type": "address"},
          {"internalType": "bool", "name": "isVerified", "type": "bool"}
        ],
        "stateMutability": "view",
        "type": "function"
      }
    ]);
  }

  /// Generate a new Ethereum key pair
  Future<Credentials> generateKeyPair() async {
    final credentials = EthPrivateKey.createRandom(Random.secure());
    return credentials;
  }

  /// Store credentials for a user
  Future<void> storeCredentials(String userId, Credentials credentials) async {
    if (credentials is EthPrivateKey) {
      final privateKey = credentials.privateKey;
      final hexKey = bytesToHex(privateKey);
      await _secureStorage.storeString('eth_private_key_$userId', hexKey);
    } else {
      throw Exception('Unsupported credentials type');
    }
  }

  /// Get credentials for a user
  Future<Credentials?> getCredentials(String userId) async {
    final hexKey = await _secureStorage.getString('eth_private_key_$userId');

    if (hexKey == null) {
      return null;
    }

    return EthPrivateKey.fromHex(hexKey);
  }

  /// Convert bytes to hex string
  String bytesToHex(Uint8List bytes) {
    return '0x${bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join('')}';
  }

  /// Convert hex string to bytes
  Uint8List hexToBytes(String hex) {
    hex = hex.startsWith('0x') ? hex.substring(2) : hex;
    final result = Uint8List(hex.length ~/ 2);
    for (var i = 0; i < result.length; i++) {
      final value = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
      result[i] = value;
    }
    return result;
  }

  /// Register a digital identity on the blockchain
  Future<BigInt?> registerIdentity(
    String userId,
    String publicKey,
  ) async {
    _checkInitialized();

    try {
      final credentials = await getCredentials(userId);

      if (credentials == null) {
        throw Exception('No credentials found for user');
      }

      final function = _contract.function('registerIdentity');
      final result = await _client!.sendTransaction(
        credentials,
        Transaction.callContract(
          contract: _contract,
          function: function,
          parameters: [publicKey],
        ),
        chainId: null,
      );

      // In a real app, we would wait for the transaction to be mined
      // and retrieve the event with the identity ID
      // For this demo, we'll return a random ID
      return BigInt.from(DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      debugPrint('Error registering identity: $e');
      rethrow;
    }
  }

  /// Verify an identity on the blockchain
  Future<bool> verifyIdentity(String publicKey) async {
    _checkInitialized();

    try {
      final function = _contract.function('verifyIdentity');
      final result = await _client!.call(
        contract: _contract,
        function: function,
        params: [publicKey],
      );

      return result[0] as bool;
    } catch (e) {
      debugPrint('Error verifying identity: $e');
      return false;
    }
  }

  /// Get an identity from the blockchain
  Future<Map<String, dynamic>?> getIdentity(BigInt identityId) async {
    _checkInitialized();

    try {
      final function = _contract.function('getIdentity');
      final result = await _client!.call(
        contract: _contract,
        function: function,
        params: [identityId],
      );

      return {
        'publicKey': result[0] as String,
        'owner': (result[1] as EthereumAddress).hex,
        'isVerified': result[2] as bool,
      };
    } catch (e) {
      debugPrint('Error getting identity: $e');
      return null;
    }
  }

  /// Get the Ethereum address for a user
  Future<String?> getEthereumAddress(String userId) async {
    try {
      final credentials = await getCredentials(userId);

      if (credentials == null) {
        return null;
      }

      final address = await credentials.extractAddress();
      return address.hex;
    } catch (e) {
      debugPrint('Error getting Ethereum address: $e');
      return null;
    }
  }

  /// Check if the service is initialized
  void _checkInitialized() {
    if (!_isInitialized) {
      throw Exception('Web3Service not initialized. Call initialize() first.');
    }
  }

  /// Dispose resources
  void dispose() {
    _client?.dispose();
    _isInitialized = false;
  }
}
