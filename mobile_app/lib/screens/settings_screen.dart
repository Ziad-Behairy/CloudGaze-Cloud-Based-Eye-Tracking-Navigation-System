import 'package:flutter/material.dart';

/// Settings Screen
/// TODO: Implement user preferences, device pairing, etc.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.device_hub),
            title: const Text('Device ID'),
            subtitle: const Text('ESP32_001'),
            trailing: const Icon(Icons.edit),
            onTap: () {
              // TODO: Edit device ID
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.tune),
            title: const Text('Sensitivity'),
            subtitle: const Text('0.8'),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () {
              // TODO: Adjust sensitivity
            },
          ),
          ListTile(
            leading: const Icon(Icons.timer),
            title: const Text('Dwell Time'),
            subtitle: const Text('1.5 seconds'),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () {
              // TODO: Adjust dwell time
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sign Out'),
            onTap: () {
              // TODO: Sign out
            },
          ),
        ],
      ),
    );
  }
}
