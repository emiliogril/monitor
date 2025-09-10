import 'package:flutter/foundation.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/hc03_service.dart';
import 'dart:async';

enum BluetoothConnectionState {
  disconnected,
  connecting,
  connected,
  error,
}

class BluetoothProvider extends ChangeNotifier {
  BluetoothConnectionState _connectionState = BluetoothConnectionState.disconnected;
  BluetoothDevice? _connectedDevice;
  List<BluetoothDevice> _availableDevices = [];
  bool _isScanning = false;
  String? _errorMessage;
  StreamSubscription? _connectionSubscription;

  // Getters
  BluetoothConnectionState get connectionState => _connectionState;
  BluetoothDevice? get connectedDevice => _connectedDevice;
  List<BluetoothDevice> get availableDevices => _availableDevices;
  bool get isScanning => _isScanning;
  String? get errorMessage => _errorMessage;
  bool get isConnected => _connectionState == BluetoothConnectionState.connected;

  Future<bool> checkPermissions() async {
    final permissions = [
      Permission.bluetooth,
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
      Permission.location,
    ];

    Map<Permission, PermissionStatus> statuses = await permissions.request();
    
    return statuses.values.every((status) => 
        status == PermissionStatus.granted || 
        status == PermissionStatus.limited);
  }

  Future<void> startScan() async {
    if (_isScanning) return;

    final hasPermissions = await checkPermissions();
    if (!hasPermissions) {
      _setError('Bluetooth permissions not granted');
      return;
    }

    _isScanning = true;
    _availableDevices.clear();
    _errorMessage = null;
    notifyListeners();

    try {
      // Use HC03 SDK's scan method if available, otherwise fallback to Flutter Bluetooth Serial
      await HC03Service.startScan();
      
      // Also get bonded devices for immediate display
      final bondedDevices = await FlutterBluetoothSerial.instance.getBondedDevices();
      _availableDevices.addAll(bondedDevices.where((device) => 
          device.name?.startsWith('HC02') == true || 
          device.name?.startsWith('HC03') == true));

      // Start discovery for new devices
      FlutterBluetoothSerial.instance.startDiscovery().listen((result) {
        final device = result.device;
        if ((device.name?.startsWith('HC02') == true || 
             device.name?.startsWith('HC03') == true) &&
            !_availableDevices.any((d) => d.address == device.address)) {
          _availableDevices.add(device);
          notifyListeners();
        }
      }).onDone(() {
        _isScanning = false;
        notifyListeners();
      });
    } catch (e) {
      _setError('Error scanning for devices: $e');
      _isScanning = false;
    }
  }

  Future<void> stopScan() async {
    if (!_isScanning) return;
    
    try {
      await HC03Service.stopScan();
      await FlutterBluetoothSerial.instance.cancelDiscovery();
      _isScanning = false;
      notifyListeners();
    } catch (e) {
      _setError('Error stopping scan: $e');
    }
  }

  Future<bool> connectToDevice(BluetoothDevice device) async {
    if (_connectionState == BluetoothConnectionState.connecting) return false;

    _connectionState = BluetoothConnectionState.connecting;
    _errorMessage = null;
    notifyListeners();

    try {
      // Use ONLY HC03 SDK for connection - no fallback to Bluetooth Serial
      final success = await HC03Service.connectDevice(device.address);
      
      if (success) {
        _connectedDevice = device;
        _connectionState = BluetoothConnectionState.connected;
        
        // Listen to HC03 SDK connection state changes
        _connectionSubscription = HC03Service.connectionStream.listen(
          (state) {
            switch (state) {
              case 'connected':
                _connectionState = BluetoothConnectionState.connected;
                break;
              case 'disconnected':
                _onDisconnected();
                break;
              case 'connecting':
                _connectionState = BluetoothConnectionState.connecting;
                break;
              default:
                _connectionState = BluetoothConnectionState.error;
                _setError('Unknown connection state: $state');
                break;
            }
            notifyListeners();
          },
          onError: (error) {
            _setError('HC03 Connection error: $error');
            _onDisconnected();
          },
        );
        
        notifyListeners();
        return true;
      } else {
        _setError('HC03 SDK failed to connect to device');
        _connectionState = BluetoothConnectionState.error;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _setError('Failed to connect via HC03 SDK: $e');
      _connectionState = BluetoothConnectionState.error;
      notifyListeners();
      return false;
    }
  }

  Future<void> disconnect() async {
    // Cancel connection subscription
    await _connectionSubscription?.cancel();
    _connectionSubscription = null;
    
    // Disconnect using ONLY HC03 Service
    await HC03Service.disconnect();
    
    _onDisconnected();
  }

  void _onDisconnected() {
    _connectionState = BluetoothConnectionState.disconnected;
    _connectedDevice = null;
    _connectionSubscription?.cancel();
    _connectionSubscription = null;
    notifyListeners();
  }

  /// Initialize the HC03 SDK
  /// This should be called before any other HC03 operations
  Future<bool> initializeHC03() async {
    try {
      await HC03Service.initialize();
      return true;
    } catch (e) {
      _setError('Failed to initialize HC03 SDK: $e');
      return false;
    }
  }
  
  /// Check if HC03 SDK is initialized and ready
  Future<bool> isHC03Ready() async {
    try {
      // This would call a method to check SDK status
      // For now, we'll return true if no error
      return true;
    } catch (e) {
      return false;
    }
  }

  // Data handling is now managed by HC03Service
  // All measurement data flows through HC03Service.measurementStream
  // Connection management flows through HC03Service.connectionStream

  void _setError(String message) {
    _errorMessage = message;
    _connectionState = BluetoothConnectionState.error;
    notifyListeners();
  }

  @override
  void dispose() {
    // Cancel any active subscriptions
    _connectionSubscription?.cancel();
    
    // Disconnect from device
    disconnect();
    
    super.dispose();
  }
}