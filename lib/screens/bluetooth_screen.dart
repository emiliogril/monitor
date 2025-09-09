import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/bluetooth_provider.dart';

class BluetoothScreen extends StatefulWidget {
  const BluetoothScreen({super.key});

  @override
  State<BluetoothScreen> createState() => _BluetoothScreenState();
}

class _BluetoothScreenState extends State<BluetoothScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BluetoothProvider>().startScan();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Conexión Bluetooth'),
        actions: [
          Consumer<BluetoothProvider>(
            builder: (context, bluetoothProvider, child) {
              return IconButton(
                icon: Icon(
                  bluetoothProvider.isScanning 
                    ? Icons.stop 
                    : Icons.refresh,
                ),
                onPressed: bluetoothProvider.isScanning
                  ? () => bluetoothProvider.stopScan()
                  : () => bluetoothProvider.startScan(),
              );
            },
          ),
        ],
      ),
      body: Consumer<BluetoothProvider>(
        builder: (context, bluetoothProvider, child) {
          return Column(
            children: [
              _buildConnectionStatus(bluetoothProvider),
              if (bluetoothProvider.errorMessage != null)
                _buildErrorCard(bluetoothProvider),
              Expanded(
                child: _buildDeviceList(bluetoothProvider),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildConnectionStatus(BluetoothProvider bluetoothProvider) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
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
                          ? 'Conectado' 
                          : 'Desconectado',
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
                if (bluetoothProvider.isConnected)
                  ElevatedButton(
                    onPressed: () => bluetoothProvider.disconnect(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Desconectar'),
                  ),
              ],
            ),
            if (bluetoothProvider.isScanning)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 12),
                    Text('Buscando dispositivos...'),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorCard(BluetoothProvider bluetoothProvider) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      color: Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.error, color: Colors.red.shade700),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                bluetoothProvider.errorMessage!,
                style: TextStyle(color: Colors.red.shade700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeviceList(BluetoothProvider bluetoothProvider) {
    if (bluetoothProvider.availableDevices.isEmpty && !bluetoothProvider.isScanning) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bluetooth_searching, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No se encontraron dispositivos HC03',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Asegúrate de que el dispositivo esté encendido\ny en modo de emparejamiento',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: bluetoothProvider.availableDevices.length,
      itemBuilder: (context, index) {
        final device = bluetoothProvider.availableDevices[index];
        final isConnected = bluetoothProvider.connectedDevice?.address == device.address;
        
        return Card(
          child: ListTile(
            leading: Icon(
              isConnected ? Icons.bluetooth_connected : Icons.bluetooth,
              color: isConnected ? Colors.green : Colors.blue,
            ),
            title: Text(device.name ?? 'Dispositivo HC03'),
            subtitle: Text(device.address),
            trailing: isConnected
              ? const Icon(Icons.check_circle, color: Colors.green)
              : ElevatedButton(
                  onPressed: bluetoothProvider.connectionState == BluetoothConnectionState.connecting
                    ? null
                    : () async {
                        final success = await bluetoothProvider.connectToDevice(device);
                        if (success && mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Dispositivo conectado exitosamente'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      },
                  child: bluetoothProvider.connectionState == BluetoothConnectionState.connecting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Conectar'),
                ),
          ),
        );
      },
    );
  }
}