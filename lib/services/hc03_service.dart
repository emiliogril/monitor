import 'package:flutter/services.dart';
import 'dart:async';

class HC03Service {
  static const MethodChannel _channel = MethodChannel('hc03_channel');
  
  // Stream controllers for real-time data
  static final StreamController<Map<String, dynamic>> _measurementController = 
      StreamController<Map<String, dynamic>>.broadcast();
  static final StreamController<String> _errorController = 
      StreamController<String>.broadcast();
  static final StreamController<String> _connectionController = 
      StreamController<String>.broadcast();

  // Streams
  static Stream<Map<String, dynamic>> get measurementStream => _measurementController.stream;
  static Stream<String> get errorStream => _errorController.stream;
  static Stream<String> get connectionStream => _connectionController.stream;

  static bool _isInitialized = false;

  static Future<void> initialize() async {
    if (_isInitialized) return;
    
    _channel.setMethodCallHandler(_handleMethodCall);
    
    try {
      await _channel.invokeMethod('initializeSDK');
      _isInitialized = true;
    } catch (e) {
      _errorController.add('Error initializing HC03 SDK: $e');
    }
  }

  static Future<bool> connectDevice(String deviceAddress) async {
    try {
      final result = await _channel.invokeMethod('connectToDevice', {
        'address': deviceAddress,
      });
      return result == true;
    } catch (e) {
      _errorController.add('Error connecting to device: $e');
      return false;
    }
  }

  static Future<void> disconnect() async {
    try {
      await _channel.invokeMethod('disconnect');
    } catch (e) {
      _errorController.add('Error disconnecting: $e');
    }
  }

  static Future<void> startMeasurement(String measurementType) async {
    try {
      await _channel.invokeMethod('startMeasurement', {
        'type': measurementType,
      });
    } catch (e) {
      _errorController.add('Error starting measurement: $e');
    }
  }

  static Future<void> stopMeasurement() async {
    try {
      await _channel.invokeMethod('stopMeasurement');
    } catch (e) {
      _errorController.add('Error stopping measurement: $e');
    }
  }

  static Future<void> setUserProfile({
    required String name,
    required int gender,
    required int birthTimestamp,
    required int height,
    required int weight,
  }) async {
    try {
      await _channel.invokeMethod('setUserProfile', {
        'name': name,
        'gender': gender,
        'birthTimestamp': birthTimestamp,
        'height': height,
        'weight': weight,
      });
    } catch (e) {
      _errorController.add('Error setting user profile: $e');
    }
  }

  static Future<void> startScan() async {
    try {
      await _channel.invokeMethod('scanDevices');
    } catch (e) {
      _errorController.add('Error starting device scan: $e');
    }
  }
  
  static Future<List<Map<String, String>>> scanDevices() async {
    try {
      final result = await _channel.invokeMethod('scanDevices');
      return List<Map<String, String>>.from(result ?? []);
    } catch (e) {
      _errorController.add('Error scanning devices: $e');
      return [];
    }
  }

  static Future<void> stopScan() async {
    try {
      await _channel.invokeMethod('stopScan');
    } catch (e) {
      _errorController.add('Error stopping scan: $e');
    }
  }

  static Future<Map<String, dynamic>?> getDeviceInfo() async {
    try {
      final result = await _channel.invokeMethod('getDeviceInfo');
      return Map<String, dynamic>.from(result ?? {});
    } catch (e) {
      _errorController.add('Error getting device info: $e');
      return null;
    }
  }

  static Future<int> getBatteryLevel() async {
    try {
      final result = await _channel.invokeMethod('getBatteryLevel');
      return result ?? 0;
    } catch (e) {
      _errorController.add('Error getting battery level: $e');
      return 0;
    }
  }

  // Handle method calls from native side
  static Future<void> _handleMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'onMeasurementResult':
        final data = Map<String, dynamic>.from(call.arguments);
        _measurementController.add(data);
        break;
        
      case 'onMeasurementError':
        final error = call.arguments as String;
        _errorController.add(error);
        break;
        
      case 'onConnectionStateChanged':
        final state = call.arguments as String;
        _connectionController.add(state);
        break;
        
      case 'onDeviceFound':
        // Handle device discovery
        break;
        
      case 'onECGWaveData':
        final waveData = Map<String, dynamic>.from(call.arguments);
        _measurementController.add({
          'type': 'ecg_wave',
          'data': waveData,
        });
        break;
        
      case 'onFingerDetection':
        final detected = call.arguments as bool;
        _measurementController.add({
          'type': 'finger_detection',
          'detected': detected,
        });
        break;
        
      case 'onSignalQuality':
        final quality = call.arguments as int;
        _measurementController.add({
          'type': 'signal_quality',
          'quality': quality,
        });
        break;
        
      case 'onTestPaperEvent':
        final eventData = Map<String, dynamic>.from(call.arguments);
        _measurementController.add({
          'type': 'test_paper_event',
          'data': eventData,
        });
        break;
        
      default:
        print('Unknown method call: ${call.method}');
    }
  }

  static void dispose() {
    _measurementController.close();
    _errorController.close();
    _connectionController.close();
  }
}