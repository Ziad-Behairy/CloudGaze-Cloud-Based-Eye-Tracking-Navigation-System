import 'package:flutter/material.dart';

/// Dashboard Screen
/// Shows telemetry data from ESP32 (battery, speed, WiFi signal, etc.)
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
      ),
      body: GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(16),
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        children: [
          _buildTelemetryCard(
            title: 'Battery',
            value: '85%',
            icon: Icons.battery_full,
            color: Colors.green,
          ),
          _buildTelemetryCard(
            title: 'Speed',
            value: '750',
            icon: Icons.speed,
            color: Colors.blue,
          ),
          _buildTelemetryCard(
            title: 'WiFi',
            value: '-45 dBm',
            icon: Icons.wifi,
            color: Colors.orange,
          ),
          _buildTelemetryCard(
            title: 'Uptime',
            value: '1h 23m',
            icon: Icons.timer,
            color: Colors.purple,
          ),
        ],
      ),
    );
  }

  Widget _buildTelemetryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 48, color: color),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
