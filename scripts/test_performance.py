#!/usr/bin/env python3
"""
CloudGaze Performance Testing Script

Tests the gaze detection cloud function and measures performance metrics.
"""

import requests
import base64
import time
import statistics
import sys
import os
from pathlib import Path

# Configuration
FUNCTION_URL = "https://us-central1-YOUR_PROJECT_ID.cloudfunctions.net/process_gaze"
TEST_IMAGE_PATH = "test_face.jpg"
NUM_ITERATIONS = 20

def load_image_as_base64(image_path):
    """Load image and convert to base64."""
    try:
        with open(image_path, 'rb') as f:
            image_data = f.read()
            return base64.b64encode(image_data).decode('utf-8')
    except FileNotFoundError:
        print(f"❌ Error: Image file not found: {image_path}")
        print("\nPlease:")
        print("1. Take a selfie with your phone (face clearly visible)")
        print("2. Transfer it to this folder")
        print("3. Rename it to 'test_face.jpg'")
        sys.exit(1)

def test_gaze_detection(image_b64, iteration):
    """Test single gaze detection request."""
    start_time = time.time()

    try:
        response = requests.post(
            FUNCTION_URL,
            json={
                'image': image_b64,
                'user_id': 'test_user',
                'device_id': 'test_device',
                'timestamp': int(time.time() * 1000)
            },
            timeout=10
        )

        latency = (time.time() - start_time) * 1000  # Convert to ms

        if response.status_code == 200:
            data = response.json()
            return {
                'success': True,
                'latency': latency,
                'direction': data.get('direction'),
                'confidence': data.get('confidence'),
                'processing_time': data.get('processing_time_ms')
            }
        else:
            return {
                'success': False,
                'latency': latency,
                'error': f"HTTP {response.status_code}: {response.text}"
            }

    except requests.exceptions.Timeout:
        return {
            'success': False,
            'latency': (time.time() - start_time) * 1000,
            'error': 'Request timeout'
        }
    except Exception as e:
        return {
            'success': False,
            'latency': (time.time() - start_time) * 1000,
            'error': str(e)
        }

def print_banner():
    """Print test banner."""
    print("=" * 70)
    print("CloudGaze Performance Testing")
    print("=" * 70)
    print()

def main():
    """Main test function."""
    print_banner()

    # Check if function URL is configured
    if "YOUR_PROJECT_ID" in FUNCTION_URL:
        print("❌ Error: FUNCTION_URL not configured!")
        print("\nPlease edit this script and replace:")
        print("  YOUR_PROJECT_ID")
        print("\nWith your actual Firebase project ID.")
        print("\nYou can find the function URL by running:")
        print("  firebase functions:list")
        sys.exit(1)

    # Load test image
    print(f"📷 Loading test image: {TEST_IMAGE_PATH}")
    image_b64 = load_image_as_base64(TEST_IMAGE_PATH)
    print(f"✅ Image loaded ({len(image_b64)} bytes base64)")
    print()

    # Run tests
    print(f"🧪 Running {NUM_ITERATIONS} test iterations...")
    print()

    results = []
    successful_tests = 0

    for i in range(NUM_ITERATIONS):
        result = test_gaze_detection(image_b64, i + 1)
        results.append(result)

        if result['success']:
            successful_tests += 1
            print(f"Test {i+1:2d}: ✅ {result['direction']:8s} "
                  f"(confidence: {result['confidence']:.2f}, "
                  f"latency: {result['latency']:6.0f}ms, "
                  f"processing: {result['processing_time']:3.0f}ms)")
        else:
            print(f"Test {i+1:2d}: ❌ FAILED - {result['error']}")

        # Small delay between requests
        if i < NUM_ITERATIONS - 1:
            time.sleep(0.5)

    print()
    print("=" * 70)
    print("Performance Summary")
    print("=" * 70)
    print()

    # Calculate statistics
    successful_results = [r for r in results if r['success']]

    if successful_results:
        latencies = [r['latency'] for r in successful_results]
        processing_times = [r['processing_time'] for r in successful_results]
        confidences = [r['confidence'] for r in successful_results]

        print(f"✅ Success Rate: {successful_tests}/{NUM_ITERATIONS} ({successful_tests/NUM_ITERATIONS*100:.1f}%)")
        print()

        print("📊 End-to-End Latency (includes network + processing):")
        print(f"   Min:    {min(latencies):6.0f} ms")
        print(f"   Max:    {max(latencies):6.0f} ms")
        print(f"   Mean:   {statistics.mean(latencies):6.0f} ms")
        print(f"   Median: {statistics.median(latencies):6.0f} ms")
        print(f"   95th percentile: {sorted(latencies)[int(len(latencies)*0.95)]:6.0f} ms")
        print()

        print("⚡ Cloud Function Processing Time:")
        print(f"   Min:    {min(processing_times):6.0f} ms")
        print(f"   Max:    {max(processing_times):6.0f} ms")
        print(f"   Mean:   {statistics.mean(processing_times):6.0f} ms")
        print(f"   Median: {statistics.median(processing_times):6.0f} ms")
        print()

        print("🎯 Detection Confidence:")
        print(f"   Min:    {min(confidences):.3f}")
        print(f"   Max:    {max(confidences):.3f}")
        print(f"   Mean:   {statistics.mean(confidences):.3f}")
        print()

        # Command distribution
        directions = [r['direction'] for r in successful_results]
        direction_counts = {}
        for d in directions:
            direction_counts[d] = direction_counts.get(d, 0) + 1

        print("📈 Command Distribution:")
        for direction, count in sorted(direction_counts.items()):
            print(f"   {direction:12s}: {count:2d} ({count/len(directions)*100:5.1f}%)")
        print()

        # Evaluation against targets
        mean_processing = statistics.mean(processing_times)
        mean_latency = statistics.mean(latencies)
        mean_confidence = statistics.mean(confidences)

        print("🎯 Target Evaluation:")
        print(f"   Processing Time: {mean_processing:6.0f} ms (target: <100ms) "
              f"{'✅ PASS' if mean_processing < 100 else '❌ FAIL'}")
        print(f"   End-to-End Latency: {mean_latency:6.0f} ms (target: <200ms) "
              f"{'✅ PASS' if mean_latency < 200 else '❌ FAIL'}")
        print(f"   Detection Confidence: {mean_confidence:.3f} (target: >0.90) "
              f"{'✅ PASS' if mean_confidence > 0.90 else '❌ FAIL'}")
        print(f"   Success Rate: {successful_tests/NUM_ITERATIONS*100:.1f}% (target: >95%) "
              f"{'✅ PASS' if successful_tests/NUM_ITERATIONS > 0.95 else '❌ FAIL'}")

    else:
        print("❌ All tests failed!")
        print("\nPossible issues:")
        print("- Cloud function URL is incorrect")
        print("- Firebase project not deployed")
        print("- Network connectivity issues")
        print("- Test image doesn't contain a visible face")

    print()
    print("=" * 70)
    print()

    # Save results to file
    output_file = "performance_results.txt"
    with open(output_file, 'w') as f:
        f.write("CloudGaze Performance Test Results\n")
        f.write("=" * 70 + "\n\n")

        if successful_results:
            f.write(f"Success Rate: {successful_tests}/{NUM_ITERATIONS} ({successful_tests/NUM_ITERATIONS*100:.1f}%)\n\n")

            f.write("End-to-End Latency:\n")
            f.write(f"  Min: {min(latencies):.0f} ms\n")
            f.write(f"  Max: {max(latencies):.0f} ms\n")
            f.write(f"  Mean: {statistics.mean(latencies):.0f} ms\n")
            f.write(f"  Median: {statistics.median(latencies):.0f} ms\n\n")

            f.write("Processing Time:\n")
            f.write(f"  Min: {min(processing_times):.0f} ms\n")
            f.write(f"  Max: {max(processing_times):.0f} ms\n")
            f.write(f"  Mean: {statistics.mean(processing_times):.0f} ms\n\n")

            f.write("Detection Confidence:\n")
            f.write(f"  Mean: {statistics.mean(confidences):.3f}\n\n")

            f.write("Command Distribution:\n")
            for direction, count in sorted(direction_counts.items()):
                f.write(f"  {direction}: {count} ({count/len(directions)*100:.1f}%)\n")

    print(f"💾 Results saved to: {output_file}")

if __name__ == "__main__":
    main()
