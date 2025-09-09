import 'package:flutter/foundation.dart';
import '../models/health_measurement.dart';
import '../models/user_profile.dart';
import '../services/database_service.dart';
import '../services/hc03_service.dart';
import 'dart:async';

enum MeasurementState {
  idle,
  measuring,
  completed,
  error,
}

class HealthProvider extends ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService();
  
  MeasurementState _measurementState = MeasurementState.idle;
  MeasurementType? _currentMeasurementType;
  List<HealthMeasurement> _measurements = [];
  UserProfile? _userProfile;
  String? _errorMessage;
  
  // Current measurement data
  Map<String, dynamic> _currentMeasurementData = {};
  
  // HC03 Service streams
  StreamSubscription? _measurementSubscription;
  StreamSubscription? _errorSubscription;
  StreamSubscription? _connectionSubscription;
  
  // Getters
  MeasurementState get measurementState => _measurementState;
  MeasurementType? get currentMeasurementType => _currentMeasurementType;
  List<HealthMeasurement> get measurements => _measurements;
  UserProfile? get userProfile => _userProfile;
  String? get errorMessage => _errorMessage;
  Map<String, dynamic> get currentMeasurementData => _currentMeasurementData;
  
  bool get isMeasuring => _measurementState == MeasurementState.measuring;

  Future<void> initialize() async {
    await _databaseService.initialize();
    await loadMeasurements();
    await loadUserProfile();
    await _initializeHC03Service();
  }
  
  Future<void> _initializeHC03Service() async {
    try {
      await HC03Service.initialize();
      
      // Listen to measurement results
      _measurementSubscription = HC03Service.measurementStream.listen((data) {
        _handleMeasurementResult(data);
      });
      
      // Listen to errors
      _errorSubscription = HC03Service.errorStream.listen((error) {
        _setError(error);
      });
      
      // Listen to connection changes
      _connectionSubscription = HC03Service.connectionStream.listen((state) {
        if (kDebugMode) {
          print('HC03 Connection state: $state');
        }
      });
      
    } catch (e) {
      if (kDebugMode) {
        print('Error initializing HC03 Service: $e');
      }
      // Fall back to simulation mode
    }
  }
  
  void _handleMeasurementResult(Map<String, dynamic> data) {
    final type = data['type'] as String?;
    
    if (type == 'ecg_wave' || type == 'finger_detection' || 
        type == 'signal_quality' || type == 'test_paper_event') {
      // Handle real-time data updates
      notifyListeners();
      return;
    }
    
    // Handle measurement completion
    switch (type) {
      case 'bloodPressure':
        _currentMeasurementData = {
          'systolic': data['systolic'],
          'diastolic': data['diastolic'],
          'heartRate': data['heartRate'],
        };
        break;
      case 'ecg':
        _handleECGResult(data);
        break;
      case 'bloodGlucose':
        _currentMeasurementData = {
          'value': data['value'],
          'unit': 'mg/dL',
          'testPaperManufacturer': 'YI_CHENG',
          'testPaperCode': 'C20',
        };
        break;
      case 'spo2':
        _currentMeasurementData = {
          'spo2': data['spo2'],
          'heartRate': data['heartRate'],
        };
        break;
      case 'bodyTemperature':
        _currentMeasurementData = {
          'temperature': data['temperature'],
          'unit': '°C',
        };
        break;
    }
    
    if (_currentMeasurementData.isNotEmpty) {
      saveMeasurement();
    }
  }
  
  void _handleECGResult(Map<String, dynamic> data) {
    final key = int.tryParse(data['key'].toString());
    final value = int.tryParse(data['value'].toString());
    
    if (key == null || value == null) return;
    
    // Initialize ECG data if not exists
    if (_currentMeasurementData.isEmpty) {
      _currentMeasurementData = {
        'heartRate': 0,
        'hrv': 0,
        'mood': 0,
        'respiratoryRate': 0,
        'r2r': 0,
        'heartAge': 0,
        'heartBeat': 0,
        'robustHR': 0,
        'stress': 0,
        'duration': 30,
        'waveData': '',
      };
    }
    
    // Map ECG keys to our data structure
    switch (key) {
      case 1: // Constants.ECG_KEY_HEART_RATE
        _currentMeasurementData['heartRate'] = value;
        break;
      case 2: // Constants.ECG_KEY_HRV
        _currentMeasurementData['hrv'] = value;
        break;
      case 3: // Constants.ECG_KEY_MOOD
        _currentMeasurementData['mood'] = value;
        break;
      case 4: // Constants.ECG_KEY_RESPIRATORY_RATE
        _currentMeasurementData['respiratoryRate'] = value;
        break;
      case 5: // Constants.ECG_KEY_R2R
        _currentMeasurementData['r2r'] = value;
        break;
      case 6: // Constants.ECG_KEY_HEART_AGE
        _currentMeasurementData['heartAge'] = value;
        break;
      case 7: // Constants.ECG_KEY_HEART_BEAT
        _currentMeasurementData['heartBeat'] = value;
        break;
      case 8: // Constants.ECG_KEY_ROBUST_HR
        _currentMeasurementData['robustHR'] = value;
        break;
      case 9: // Constants.ECG_KEY_STRESS
        _currentMeasurementData['stress'] = value;
        break;
    }
    
    notifyListeners();
  }

  Future<void> loadMeasurements() async {
    try {
      _measurements = await _databaseService.getAllMeasurements();
      notifyListeners();
    } catch (e) {
      _setError('Error loading measurements: $e');
    }
  }

  Future<void> loadUserProfile() async {
    try {
      _userProfile = await _databaseService.getUserProfile();
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('No user profile found: $e');
      }
    }
  }

  Future<void> saveUserProfile(UserProfile profile) async {
    try {
      await _databaseService.saveUserProfile(profile);
      _userProfile = profile;
      
      // Update HC03 SDK with user profile
      await HC03Service.setUserProfile(
        name: profile.name,
        gender: profile.gender,
        birthTimestamp: (profile.birthDate.millisecondsSinceEpoch / 1000).round(),
        height: profile.height,
        weight: profile.weight,
      );
      
      notifyListeners();
    } catch (e) {
      _setError('Error saving user profile: $e');
    }
  }

  void startMeasurement(MeasurementType type) {
    if (_measurementState == MeasurementState.measuring) return;
    
    _measurementState = MeasurementState.measuring;
    _currentMeasurementType = type;
    _currentMeasurementData.clear();
    _errorMessage = null;
    notifyListeners();
    
    // Use HC03 SDK or fall back to simulation
    _startRealMeasurement(type);
  }
  
  Future<void> _startRealMeasurement(MeasurementType type) async {
    try {
      String measurementType;
      switch (type) {
        case MeasurementType.bloodPressure:
          measurementType = 'bloodPressure';
          break;
        case MeasurementType.ecg:
          measurementType = 'ecg';
          break;
        case MeasurementType.bloodGlucose:
          measurementType = 'bloodGlucose';
          break;
        case MeasurementType.spo2:
          measurementType = 'spo2';
          break;
        case MeasurementType.bodyTemperature:
          measurementType = 'bodyTemperature';
          break;
        case MeasurementType.cholesterol:
          measurementType = 'cholesterol';
          break;
        case MeasurementType.uricAcid:
          measurementType = 'uricAcid';
          break;
      }
      
      await HC03Service.startMeasurement(measurementType);
    } catch (e) {
      if (kDebugMode) {
        print('HC03 Service not available, using simulation: $e');
      }
      // Fall back to simulation
      _simulateMeasurement(type);
    }
  }

  void stopMeasurement() {
    if (_measurementState != MeasurementState.measuring) return;
    
    _measurementState = MeasurementState.idle;
    _currentMeasurementType = null;
    _currentMeasurementData.clear();
    
    // Stop HC03 measurement
    HC03Service.stopMeasurement();
    
    notifyListeners();
  }

  Future<void> saveMeasurement() async {
    if (_currentMeasurementType == null || _currentMeasurementData.isEmpty) return;
    
    try {
      final measurement = HealthMeasurement(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        type: _currentMeasurementType!,
        timestamp: DateTime.now(),
        values: Map<String, dynamic>.from(_currentMeasurementData),
      );
      
      await _databaseService.saveMeasurement(measurement);
      _measurements.insert(0, measurement);
      
      _measurementState = MeasurementState.completed;
      notifyListeners();
      
      // Auto reset after 3 seconds
      Future.delayed(const Duration(seconds: 3), () {
        if (_measurementState == MeasurementState.completed) {
          _measurementState = MeasurementState.idle;
          _currentMeasurementType = null;
          _currentMeasurementData.clear();
          notifyListeners();
        }
      });
    } catch (e) {
      _setError('Error saving measurement: $e');
    }
  }

  Future<void> deleteMeasurement(String id) async {
    try {
      await _databaseService.deleteMeasurement(id);
      _measurements.removeWhere((m) => m.id == id);
      notifyListeners();
    } catch (e) {
      _setError('Error deleting measurement: $e');
    }
  }

  List<HealthMeasurement> getMeasurementsByType(MeasurementType type) {
    return _measurements.where((m) => m.type == type).toList();
  }

  // Simulate measurement for demo purposes
  // In real implementation, this would be replaced with HC03 SDK integration
  void _simulateMeasurement(MeasurementType type) {
    Future.delayed(const Duration(seconds: 3), () {
      if (_measurementState != MeasurementState.measuring) return;
      
      switch (type) {
        case MeasurementType.bloodPressure:
          _currentMeasurementData = {
            'systolic': 120 + (DateTime.now().millisecond % 40),
            'diastolic': 80 + (DateTime.now().millisecond % 20),
            'heartRate': 70 + (DateTime.now().millisecond % 30),
          };
          break;
        case MeasurementType.ecg:
          _currentMeasurementData = {
            'heartRate': 75 + (DateTime.now().millisecond % 25),
            'hrv': 30 + (DateTime.now().millisecond % 20),
            'mood': 3,
            'respiratoryRate': 16 + (DateTime.now().millisecond % 8),
            'r2r': 800 + (DateTime.now().millisecond % 200),
            'heartAge': 25 + (DateTime.now().millisecond % 30),
            'heartBeat': 75,
            'robustHR': 75,
            'stress': 2,
            'duration': 30,
            'waveData': 'simulated_wave_data',
          };
          break;
        case MeasurementType.bloodGlucose:
          _currentMeasurementData = {
            'value': 90.0 + (DateTime.now().millisecond % 50),
            'unit': 'mg/dL',
            'testPaperManufacturer': 'YI_CHENG',
            'testPaperCode': 'C20',
          };
          break;
        case MeasurementType.spo2:
          _currentMeasurementData = {
            'spo2': 95 + (DateTime.now().millisecond % 5),
            'heartRate': 70 + (DateTime.now().millisecond % 30),
          };
          break;
        case MeasurementType.bodyTemperature:
          _currentMeasurementData = {
            'temperature': 36.5 + (DateTime.now().millisecond % 20) / 10.0,
            'unit': '°C',
          };
          break;
        case MeasurementType.cholesterol:
          _currentMeasurementData = {
            'value': 180.0 + (DateTime.now().millisecond % 80),
            'unit': 'mg/dL',
          };
          break;
        case MeasurementType.uricAcid:
          _currentMeasurementData = {
            'value': 5.0 + (DateTime.now().millisecond % 30) / 10.0,
            'unit': 'mg/dL',
          };
          break;
      }
      
      saveMeasurement();
    });
  }

  void _setError(String message) {
    _errorMessage = message;
    _measurementState = MeasurementState.error;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    if (_measurementState == MeasurementState.error) {
      _measurementState = MeasurementState.idle;
    }
    notifyListeners();
  }
  
  @override
  void dispose() {
    _measurementSubscription?.cancel();
    _errorSubscription?.cancel();
    _connectionSubscription?.cancel();
    HC03Service.dispose();
    super.dispose();
  }
}