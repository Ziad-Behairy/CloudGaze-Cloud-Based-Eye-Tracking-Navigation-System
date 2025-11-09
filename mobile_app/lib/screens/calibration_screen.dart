import 'package:flutter/material.dart';

/// Calibration Screen
/// TODO: Implement full calibration procedure (9-point calibration)
class CalibrationScreen extends StatefulWidget {
  const CalibrationScreen({super.key});

  @override
  State<CalibrationScreen> createState() => _CalibrationScreenState();
}

class _CalibrationScreenState extends State<CalibrationScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Calibration'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.remove_red_eye, size: 100, color: Colors.blue),
            const SizedBox(height: 24),
            const Text(
              'Calibration Screen',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Padding(
              padding: EdgeInsets.all(24.0),
              child: Text(
                'This screen will guide you through the calibration process.\n\n'
                'You will be asked to look at 9 points on the screen.\n\n'
                'Implementation coming soon!',
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                // TODO: Start calibration
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Calibration not yet implemented'),
                  ),
                );
              },
              child: const Text('Start Calibration'),
            ),
          ],
        ),
      ),
    );
  }
}
