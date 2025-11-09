# CloudGaze Scripts

Utility scripts for testing, deployment, and development.

## 🧪 test_performance.py

Performance testing and benchmarking tool for the gaze detection system.

### Usage

```bash
# 1. Edit the script and update FUNCTION_URL with your Firebase Cloud Function URL
nano test_performance.py

# 2. Place a test image (your selfie) in the project root
# Name it: test_face.jpg

# 3. Run the test
python test_performance.py
```

### What it tests

- End-to-end latency (mobile → cloud → response)
- Cloud function processing time
- Detection confidence scores
- Success rate
- Command distribution

### Output

Results are displayed in terminal and saved to `performance_results.txt`.

Example output:
```
✅ Success Rate: 20/20 (100.0%)

📊 End-to-End Latency:
   Mean: 156 ms (target: <200ms) ✅ PASS

⚡ Cloud Function Processing Time:
   Mean: 82 ms (target: <100ms) ✅ PASS
```

---

## 🚀 deploy.sh

Automated deployment script for all CloudGaze components.

### Usage

```bash
./deploy.sh
```

### What it does

1. Checks prerequisites (Firebase CLI, Flutter, PlatformIO)
2. Deploys Cloud Functions to Firebase
3. (Optional) Builds mobile app
4. (Optional) Flashes ESP32 firmware

---

## 📋 Requirements

```bash
# Python packages for test_performance.py
pip install requests

# System tools for deploy.sh
npm install -g firebase-tools
flutter doctor
pio --version
```

---

## 🆘 Troubleshooting

**"Module not found" error:**
```bash
pip install requests
```

**"Permission denied" on scripts:**
```bash
chmod +x deploy.sh test_performance.py
```

**"FUNCTION_URL not configured":**
- Edit test_performance.py
- Replace `YOUR_PROJECT_ID` with your actual Firebase project ID
- Get the URL from: `firebase functions:list`

---

For more help, see [docs/TROUBLESHOOTING.md](../docs/TROUBLESHOOTING.md)
