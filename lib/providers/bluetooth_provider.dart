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
  BluetoothConnection? _connection;
  List<BluetoothDevice> _availableDevices = [];
  bool _isScanning = false;
  String? _errorMessage;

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
      // Get bonded devices first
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
      // Try HC03 Service first
      final success = await HC03Service.connectDevice(device.address);
      if (success) {
        _connectedDevice = device;
        _connectionState = BluetoothConnectionState.connected;
        notifyListeners();
        return true;
      }
      
      // Fall back to Flutter Bluetooth Serial
      _connection = await BluetoothConnection.toAddress(device.address);
      _connectedDevice = device;
      _connectionState = BluetoothConnectionState.connected;
      
      // Listen for disconnection
      _connection!.input!.listen(
        _onDataReceived,
        onDone: () {
          _onDisconnected();
        },
        onError: (error) {
          _setError('Connection error: $error');
          _onDisconnected();
        },
      );

      notifyListeners();
      return true;
    } catch (e) {
      _setError('Failed to connect: $e');
      _connectionState = BluetoothConnectionState.error;
      notifyListeners();
      return false;
    }
  }

  Future<void> disconnect() async {
    // Disconnect HC03 Service
    await HC03Service.disconnect();
    
    if (_connection != null) {
      await _connection!.close();
      _connection = null;
    }
    _onDisconnected();
  }

  void _onDisconnected() {
    _connectionState = BluetoothConnectionState.disconnected;
    _connectedDevice = null;
    _connection = null;
    notifyListeners();
  }

  void _onDataReceived(dynamic data) {
    // This will be handled by the HealthProvider
    // Data received from the HC03 device
    if (kDebugMode) {
      print('Received data: $data');
    }
  }

  Future<void> sendData(List<int> data) async {
    if (_connection != null && _connectionState == BluetoothConnectionState.connected) {
      try {
        _connection!.output.add(Uint8List.fromList(data));
        await _connection!.output.allSent;
      } catch (e) {
        _setError('Error sending data: $e');
      }
    }
  }

  void _setError(String message) {
    _errorMessage = message;
    _connectionState = BluetoothConnectionState.error;
    notifyListeners();
  }

  @override
  void dispose() {
    disconnect();
    super.dispose();
  }
}