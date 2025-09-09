enum MeasurementType {
  bloodPressure,
  ecg,
  bloodGlucose,
  spo2,
  bodyTemperature,
  cholesterol,
  uricAcid,
}

class HealthMeasurement {
  final String id;
  final MeasurementType type;
  final DateTime timestamp;
  final Map<String, dynamic> values;
  final String? notes;

  HealthMeasurement({
    required this.id,
    required this.type,
    required this.timestamp,
    required this.values,
    this.notes,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.index,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'values': values,
      'notes': notes,
    };
  }

  factory HealthMeasurement.fromJson(Map<String, dynamic> json) {
    return HealthMeasurement(
      id: json['id'],
      type: MeasurementType.values[json['type']],
      timestamp: DateTime.fromMillisecondsSinceEpoch(json['timestamp']),
      values: json['values'],
      notes: json['notes'],
    );
  }
}

class BloodPressureMeasurement {
  final int systolic;
  final int diastolic;
  final int heartRate;

  BloodPressureMeasurement({
    required this.systolic,
    required this.diastolic,
    required this.heartRate,
  });

  Map<String, dynamic> toJson() {
    return {
      'systolic': systolic,
      'diastolic': diastolic,
      'heartRate': heartRate,
    };
  }
}

class ECGMeasurement {
  final int heartRate;
  final int hrv;
  final int mood;
  final int respiratoryRate;
  final int r2r;
  final int heartAge;
  final int heartBeat;
  final int robustHR;
  final int stress;
  final int duration;
  final String waveData;

  ECGMeasurement({
    required this.heartRate,
    required this.hrv,
    required this.mood,
    required this.respiratoryRate,
    required this.r2r,
    required this.heartAge,
    required this.heartBeat,
    required this.robustHR,
    required this.stress,
    required this.duration,
    required this.waveData,
  });

  Map<String, dynamic> toJson() {
    return {
      'heartRate': heartRate,
      'hrv': hrv,
      'mood': mood,
      'respiratoryRate': respiratoryRate,
      'r2r': r2r,
      'heartAge': heartAge,
      'heartBeat': heartBeat,
      'robustHR': robustHR,
      'stress': stress,
      'duration': duration,
      'waveData': waveData,
    };
  }
}

class BloodGlucoseMeasurement {
  final double value;
  final String unit;
  final String testPaperManufacturer;
  final String testPaperCode;

  BloodGlucoseMeasurement({
    required this.value,
    required this.unit,
    required this.testPaperManufacturer,
    required this.testPaperCode,
  });

  Map<String, dynamic> toJson() {
    return {
      'value': value,
      'unit': unit,
      'testPaperManufacturer': testPaperManufacturer,
      'testPaperCode': testPaperCode,
    };
  }
}