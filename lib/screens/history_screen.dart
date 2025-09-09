import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/health_provider.dart';
import '../models/health_measurement.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  MeasurementType? _selectedFilter;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial de Mediciones'),
        actions: [
          PopupMenuButton<MeasurementType?>(
            icon: const Icon(Icons.filter_list),
            onSelected: (type) {
              setState(() => _selectedFilter = type);
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: null,
                child: Text('Todas las mediciones'),
              ),
              ...MeasurementType.values.map((type) => PopupMenuItem(
                value: type,
                child: Text(_getMeasurementTypeName(type)),
              )),
            ],
          ),
        ],
      ),
      body: Consumer<HealthProvider>(
        builder: (context, healthProvider, child) {
          final measurements = _selectedFilter == null
            ? healthProvider.measurements
            : healthProvider.getMeasurementsByType(_selectedFilter!);

          if (measurements.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.history,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _selectedFilter == null
                      ? 'No hay mediciones registradas'
                      : 'No hay mediciones de ${_getMeasurementTypeName(_selectedFilter!)}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Las mediciones aparecerán aquí después de realizarlas',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: measurements.length,
            itemBuilder: (context, index) {
              final measurement = measurements[index];
              return _buildMeasurementCard(measurement, healthProvider);
            },
          );
        },
      ),
    );
  }

  Widget _buildMeasurementCard(HealthMeasurement measurement, HealthProvider healthProvider) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: Icon(
          _getIconForMeasurementType(measurement.type),
          color: Theme.of(context).primaryColor,
        ),
        title: Text(_getMeasurementTypeName(measurement.type)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_formatMeasurementValues(measurement)),
            const SizedBox(height: 4),
            Text(
              DateFormat('dd/MM/yyyy HH:mm').format(measurement.timestamp),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        trailing: PopupMenuButton(
          itemBuilder: (context) => [
            PopupMenuItem(
              onTap: () => _showMeasurementDetails(measurement),
              child: const Row(
                children: [
                  Icon(Icons.info_outline),
                  SizedBox(width: 8),
                  Text('Ver detalles'),
                ],
              ),
            ),
            PopupMenuItem(
              onTap: () => _deleteMeasurement(measurement, healthProvider),
              child: const Row(
                children: [
                  Icon(Icons.delete_outline, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Eliminar', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: _buildDetailedValues(measurement),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedValues(HealthMeasurement measurement) {
    switch (measurement.type) {
      case MeasurementType.bloodPressure:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildValueRow('Presión Sistólica', '${measurement.values['systolic']} mmHg'),
            _buildValueRow('Presión Diastólica', '${measurement.values['diastolic']} mmHg'),
            _buildValueRow('Frecuencia Cardíaca', '${measurement.values['heartRate']} bpm'),
          ],
        );
      case MeasurementType.ecg:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildValueRow('Frecuencia Cardíaca', '${measurement.values['heartRate']} bpm'),
            _buildValueRow('HRV', '${measurement.values['hrv']}'),
            _buildValueRow('Estado de Ánimo', '${measurement.values['mood']}/5'),
            _buildValueRow('Frecuencia Respiratoria', '${measurement.values['respiratoryRate']} rpm'),
            _buildValueRow('Edad del Corazón', '${measurement.values['heartAge']} años'),
            _buildValueRow('Estrés', '${measurement.values['stress']}/5'),
            _buildValueRow('Duración', '${measurement.values['duration']} segundos'),
          ],
        );
      case MeasurementType.bloodGlucose:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildValueRow('Glucosa', '${measurement.values['value']} ${measurement.values['unit']}'),
            _buildValueRow('Fabricante', '${measurement.values['testPaperManufacturer']}'),
            _buildValueRow('Código de Tira', '${measurement.values['testPaperCode']}'),
          ],
        );
      case MeasurementType.spo2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildValueRow('SpO2', '${measurement.values['spo2']}%'),
            _buildValueRow('Frecuencia Cardíaca', '${measurement.values['heartRate']} bpm'),
          ],
        );
      case MeasurementType.bodyTemperature:
        return _buildValueRow('Temperatura', '${measurement.values['temperature']}${measurement.values['unit']}');
      case MeasurementType.cholesterol:
      case MeasurementType.uricAcid:
        return _buildValueRow(
          _getMeasurementTypeName(measurement.type),
          '${measurement.values['value']} ${measurement.values['unit']}',
        );
    }
  }

  Widget _buildValueRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          Text(value),
        ],
      ),
    );
  }

  void _showMeasurementDetails(HealthMeasurement measurement) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_getMeasurementTypeName(measurement.type)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Fecha: ${DateFormat('dd/MM/yyyy HH:mm').format(measurement.timestamp)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildDetailedValues(measurement),
            if (measurement.notes != null) ...[
              const SizedBox(height: 16),
              const Text(
                'Notas:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(measurement.notes!),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  void _deleteMeasurement(HealthMeasurement measurement, HealthProvider healthProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Medición'),
        content: Text(
          '¿Estás seguro de que quieres eliminar esta medición de ${_getMeasurementTypeName(measurement.type)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              healthProvider.deleteMeasurement(measurement.id);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Medición eliminada'),
                  backgroundColor: Colors.red,
                ),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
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

  String _formatMeasurementValues(HealthMeasurement measurement) {
    switch (measurement.type) {
      case MeasurementType.bloodPressure:
        return '${measurement.values['systolic']}/${measurement.values['diastolic']} mmHg';
      case MeasurementType.ecg:
        return '${measurement.values['heartRate']} bpm';
      case MeasurementType.bloodGlucose:
        return '${measurement.values['value']} ${measurement.values['unit']}';
      case MeasurementType.spo2:
        return '${measurement.values['spo2']}%';
      case MeasurementType.bodyTemperature:
        return '${measurement.values['temperature']}${measurement.values['unit']}';
      case MeasurementType.cholesterol:
        return '${measurement.values['value']} ${measurement.values['unit']}';
      case MeasurementType.uricAcid:
        return '${measurement.values['value']} ${measurement.values['unit']}';
    }
  }
}