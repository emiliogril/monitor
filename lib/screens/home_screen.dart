import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/health_provider.dart';
import '../providers/bluetooth_provider.dart';
import '../models/health_measurement.dart';
import 'measurement_screen.dart';
import 'history_screen.dart';
import 'profile_screen.dart';
import 'bluetooth_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HealthProvider>().initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: const [
          DashboardTab(),
          MeasurementScreen(),
          HistoryScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.monitor_heart),
            label: 'Medición',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'Historial',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

class DashboardTab extends StatelessWidget {
  const DashboardTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Monitor de Salud'),
        actions: [
          Consumer<BluetoothProvider>(
            builder: (context, bluetoothProvider, child) {
              return IconButton(
                icon: Icon(
                  bluetoothProvider.isConnected 
                    ? Icons.bluetooth_connected 
                    : Icons.bluetooth_disabled,
                  color: bluetoothProvider.isConnected 
                    ? Colors.green 
                    : Colors.red,
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const BluetoothScreen()),
                  );
                },
              );
            },
          ),
        ],
      ),
      body: Consumer<HealthProvider>(
        builder: (context, healthProvider, child) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildConnectionStatus(),
                const SizedBox(height: 20),
                _buildQuickMeasurements(context),
                const SizedBox(height: 20),
                _buildRecentMeasurements(context, healthProvider),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildConnectionStatus() {
    return Consumer<BluetoothProvider>(
      builder: (context, bluetoothProvider, child) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  bluetoothProvider.isConnected 
                    ? Icons.bluetooth_connected 
                    : Icons.bluetooth_disabled,
                  color: bluetoothProvider.isConnected 
                    ? Colors.green 
                    : Colors.red,
                  size: 32,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bluetoothProvider.isConnected 
                          ? 'Dispositivo Conectado' 
                          : 'Dispositivo Desconectado',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (bluetoothProvider.connectedDevice != null)
                        Text(
                          bluetoothProvider.connectedDevice!.name ?? 'Dispositivo HC03',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                    ],
                  ),
                ),
                if (!bluetoothProvider.isConnected)
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const BluetoothScreen()),
                      );
                    },
                    child: const Text('Conectar'),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuickMeasurements(BuildContext context) {
    final measurements = [
      {'type': MeasurementType.bloodPressure, 'icon': Icons.favorite, 'name': 'Presión Arterial'},
      {'type': MeasurementType.ecg, 'icon': Icons.monitor_heart, 'name': 'ECG'},
      {'type': MeasurementType.bloodGlucose, 'icon': Icons.water_drop, 'name': 'Glucosa'},
      {'type': MeasurementType.spo2, 'icon': Icons.air, 'name': 'SpO2'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Mediciones Rápidas',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.5,
          ),
          itemCount: measurements.length,
          itemBuilder: (context, index) {
            final measurement = measurements[index];
            return Card(
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MeasurementScreen(
                        initialType: measurement['type'] as MeasurementType,
                      ),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        measurement['icon'] as IconData,
                        size: 32,
                        color: Theme.of(context).primaryColor,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        measurement['name'] as String,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildRecentMeasurements(BuildContext context, HealthProvider healthProvider) {
    final recentMeasurements = healthProvider.measurements.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Mediciones Recientes',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            TextButton(
              onPressed: () {
                // Navigate to history
              },
              child: const Text('Ver Todo'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (recentMeasurements.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: Text('No hay mediciones recientes'),
              ),
            ),
          )
        else
          ...recentMeasurements.map((measurement) => Card(
            child: ListTile(
              leading: Icon(_getIconForMeasurementType(measurement.type)),
              title: Text(_getMeasurementTypeName(measurement.type)),
              subtitle: Text(_formatMeasurementValues(measurement)),
              trailing: Text(
                '${measurement.timestamp.day}/${measurement.timestamp.month}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          )),
      ],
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