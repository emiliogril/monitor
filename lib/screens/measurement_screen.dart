import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/health_provider.dart';
import '../providers/bluetooth_provider.dart';
import '../models/health_measurement.dart';

class MeasurementScreen extends StatefulWidget {
  final MeasurementType? initialType;
  
  const MeasurementScreen({super.key, this.initialType});

  @override
  State<MeasurementScreen> createState() => _MeasurementScreenState();
}

class _MeasurementScreenState extends State<MeasurementScreen> {
  MeasurementType _selectedType = MeasurementType.bloodPressure;

  @override
  void initState() {
    super.initState();
    if (widget.initialType != null) {
      _selectedType = widget.initialType!;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mediciones'),
      ),
      body: Consumer2<HealthProvider, BluetoothProvider>(
        builder: (context, healthProvider, bluetoothProvider, child) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildConnectionWarning(bluetoothProvider),
                const SizedBox(height: 16),
                _buildMeasurementTypeSelector(),
                const SizedBox(height: 20),
                _buildMeasurementCard(healthProvider, bluetoothProvider),
                if (healthProvider.errorMessage != null)
                  _buildErrorCard(healthProvider),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildConnectionWarning(BluetoothProvider bluetoothProvider) {
    if (bluetoothProvider.isConnected) return const SizedBox.shrink();
    
    return Card(
      color: Colors.orange.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.warning, color: Colors.orange.shade700),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dispositivo no conectado',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.orange.shade700,
                    ),
                  ),
                  const Text('Las mediciones serán simuladas para demostración'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMeasurementTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tipo de Medición',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: MeasurementType.values.map((type) {
            return ChoiceChip(
              label: Text(_getMeasurementTypeName(type)),
              selected: _selectedType == type,
              onSelected: (selected) {
                if (selected) {
                  setState(() => _selectedType = type);
                }
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildMeasurementCard(HealthProvider healthProvider, BluetoothProvider bluetoothProvider) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(
              _getIconForMeasurementType(_selectedType),
              size: 64,
              color: Theme.of(context).primaryColor,
            ),
            const SizedBox(height: 16),
            Text(
              _getMeasurementTypeName(_selectedType),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              _getMeasurementDescription(_selectedType),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            _buildMeasurementStatus(healthProvider),
            const SizedBox(height: 20),
            _buildMeasurementButton(healthProvider),
          ],
        ),
      ),
    );
  }

  Widget _buildMeasurementStatus(HealthProvider healthProvider) {
    if (healthProvider.measurementState == MeasurementState.idle) {
      return const Text('Listo para medir');
    } else if (healthProvider.measurementState == MeasurementState.measuring) {
      return Column(
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 12),
          Text(
            'Midiendo...',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Text('Por favor, manténgase quieto'),
        ],
      );
    } else if (healthProvider.measurementState == MeasurementState.completed) {
      return Column(
        children: [
          Icon(
            Icons.check_circle,
            color: Colors.green,
            size: 48,
          ),
          const SizedBox(height: 12),
          const Text('Medición completada'),
          const SizedBox(height: 8),
          _buildMeasurementResults(healthProvider),
        ],
      );
    } else {
      return Column(
        children: [
          Icon(
            Icons.error,
            color: Colors.red,
            size: 48,
          ),
          const SizedBox(height: 12),
          const Text('Error en la medición'),
        ],
      );
    }
  }

  Widget _buildMeasurementResults(HealthProvider healthProvider) {
    final data = healthProvider.currentMeasurementData;
    if (data.isEmpty) return const SizedBox.shrink();

    switch (_selectedType) {
      case MeasurementType.bloodPressure:
        return Column(
          children: [
            Text(
              '${data['systolic']}/${data['diastolic']} mmHg',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Text('Pulso: ${data['heartRate']} bpm'),
          ],
        );
      case MeasurementType.ecg:
        return Column(
          children: [
            Text(
              '${data['heartRate']} bpm',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Text('HRV: ${data['hrv']}'),
            Text('Edad del corazón: ${data['heartAge']} años'),
          ],
        );
      case MeasurementType.bloodGlucose:
        return Text(
          '${data['value']} ${data['unit']}',
          style: Theme.of(context).textTheme.headlineMedium,
        );
      case MeasurementType.spo2:
        return Column(
          children: [
            Text(
              '${data['spo2']}%',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Text('Pulso: ${data['heartRate']} bpm'),
          ],
        );
      case MeasurementType.bodyTemperature:
        return Text(
          '${data['temperature']}${data['unit']}',
          style: Theme.of(context).textTheme.headlineMedium,
        );
      case MeasurementType.cholesterol:
      case MeasurementType.uricAcid:
        return Text(
          '${data['value']} ${data['unit']}',
          style: Theme.of(context).textTheme.headlineMedium,
        );
    }
  }

  Widget _buildMeasurementButton(HealthProvider healthProvider) {
    if (healthProvider.measurementState == MeasurementState.measuring) {
      return ElevatedButton(
        onPressed: () => healthProvider.stopMeasurement(),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
          minimumSize: const Size(200, 50),
        ),
        child: const Text('Detener'),
      );
    } else {
      return ElevatedButton(
        onPressed: () => healthProvider.startMeasurement(_selectedType),
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(200, 50),
        ),
        child: const Text('Iniciar Medición'),
      );
    }
  }

  Widget _buildErrorCard(HealthProvider healthProvider) {
    return Card(
      color: Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.error, color: Colors.red.shade700),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                healthProvider.errorMessage!,
                style: TextStyle(color: Colors.red.shade700),
              ),
            ),
            IconButton(
              onPressed: () => healthProvider.clearError(),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getIconForMeasurementType(MeasurementType type) {
    switch (type) {
      case MeasurementType.bloodPressure:
        return Icons.favorite;
      case MeasurementType.ecg:
        return Icons.monitor_heart;
      case MeasurementType.bloodGlucose:
        return Icons.water_drop;
      case MeasurementType.spo2:
        return Icons.air;
      case MeasurementType.bodyTemperature:
        return Icons.thermostat;
      case MeasurementType.cholesterol:
        return Icons.science;
      case MeasurementType.uricAcid:
        return Icons.biotech;
    }
  }

  String _getMeasurementTypeName(MeasurementType type) {
    switch (type) {
      case MeasurementType.bloodPressure:
        return 'Presión Arterial';
      case MeasurementType.ecg:
        return 'ECG';
      case MeasurementType.bloodGlucose:
        return 'Glucosa';
      case MeasurementType.spo2:
        return 'SpO2';
      case MeasurementType.bodyTemperature:
        return 'Temperatura';
      case MeasurementType.cholesterol:
        return 'Colesterol';
      case MeasurementType.uricAcid:
        return 'Ácido Úrico';
    }
  }

  String _getMeasurementDescription(MeasurementType type) {
    switch (type) {
      case MeasurementType.bloodPressure:
        return 'Mide la presión sistólica y diastólica';
      case MeasurementType.ecg:
        return 'Electrocardiograma para análisis cardíaco';
      case MeasurementType.bloodGlucose:
        return 'Nivel de glucosa en sangre';
      case MeasurementType.spo2:
        return 'Saturación de oxígeno en sangre';
      case MeasurementType.bodyTemperature:
        return 'Temperatura corporal';
      case MeasurementType.cholesterol:
        return 'Nivel de colesterol en sangre';
      case MeasurementType.uricAcid:
        return 'Nivel de ácido úrico en sangre';
    }
  }
}