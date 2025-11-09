# CloudGaze Calibration Guide

Comprehensive guide to calibrating CloudGaze for optimal gaze tracking accuracy.

## Why Calibration is Important

Every user's eyes are unique - eye shape, distance between eyes, eyelid position, and gaze patterns vary significantly. Calibration creates a personalized mapping between detected gaze positions and intended directions, dramatically improving accuracy.

**Expected Improvement**:
- Without calibration: ~60-70% accuracy
- With calibration: ~90-95% accuracy

---

## Table of Contents

- [Calibration Overview](#calibration-overview)
- [When to Calibrate](#when-to-calibrate)
- [Calibration Procedure](#calibration-procedure)
- [Best Practices](#best-practices)
- [Troubleshooting](#troubleshooting-calibration)
- [Advanced Calibration](#advanced-calibration)
- [Recalibration](#recalibration)

---

## Calibration Overview

### What is Calibrated?

Calibration creates a mathematical model that maps:
- **Raw gaze coordinates** (detected by MediaPipe) →
- **Screen coordinates** (intended gaze target) →
- **Wheelchair commands** (FORWARD, LEFT, RIGHT, STOP)

### Calibration Process Flow

```
┌─────────────────────────────────────────────────────────────┐
│  1. User looks at specific calibration points on screen     │
│     (9 points: center + 8 directions)                       │
└────────────────┬────────────────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────────────────┐
│  2. App captures gaze data for each point:                  │
│     - Screen position (x, y)                                │
│     - Detected iris position (left/right eye)               │
│     - Face landmarks                                        │
└────────────────┬────────────────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────────────────┐
│  3. Cloud Function calculates transformation matrix         │
│     - Polynomial regression or neural network mapping       │
│     - Compensates for individual eye characteristics        │
└────────────────┬────────────────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────────────────┐
│  4. Calibration profile saved to Firebase Storage           │
│     - Unique ID: calib_{user_id}_{timestamp}                │
│     - Applied to all future gaze processing                 │
└─────────────────────────────────────────────────────────────┘
```

---

## When to Calibrate

### Required Calibration

Calibrate in these scenarios:

1. **First-time setup** - Initial use of CloudGaze
2. **New user** - Each user needs their own calibration
3. **Device change** - Switching to a different phone
4. **Major position change** - Different seating position or phone mounting

### Recommended Recalibration

Recalibrate if you notice:

- **Accuracy decline** - Commands not matching intended gaze
- **After extended break** - Haven't used system for >1 week
- **Lighting change** - Moving from indoor to outdoor or vice versa
- **Vision changes** - New glasses, contacts, or eye conditions
- **Fatigue** - Eyes feel tired (may affect gaze patterns)

---

## Calibration Procedure

### Prerequisites

- [ ] Good lighting (not too bright or dark)
- [ ] Comfortable seating position
- [ ] Phone mounted at typical usage position
- [ ] 2-3 minutes of uninterrupted time
- [ ] Alert and focused (not tired)

### Step-by-Step Instructions

#### 1. Launch Calibration

1. Open CloudGaze mobile app
2. Navigate to **Settings** → **Calibration**
3. Read on-screen instructions
4. Click **"Start Calibration"**

#### 2. Position Yourself

```
        Phone Screen
   ┌─────────────────┐
   │                 │
   │                 │
   │                 │
   └─────────────────┘
         │
         │ 30-50cm
         │ distance
         │
         ▼
   ┌─────────────────┐
   │   Your Face     │
   │   ( O   O )     │
   └─────────────────┘
```

**Optimal Setup**:
- Distance: 30-50cm from phone camera
- Angle: Look straight at screen (perpendicular)
- Head position: Centered relative to camera
- Eyes: Level with center of screen

#### 3. Calibration Points

You'll be asked to look at **9 calibration points**:

```
        Screen Layout
   ┌─────────────────┐
   │  1    2    3    │  1 = Top-Left
   │                 │  2 = Top-Center
   │  4    5    6    │  3 = Top-Right
   │                 │  4 = Middle-Left
   │  7    8    9    │  5 = Center (most important!)
   │                 │  6 = Middle-Right
   └─────────────────┘  7 = Bottom-Left
                        8 = Bottom-Center
                        9 = Bottom-Right
```

#### 4. For Each Point

**Procedure per point** (~5 seconds each):

1. **Point appears** on screen (large circle)
2. **Look at the point** - focus your gaze directly at it
3. **Hold steady** for 2-3 seconds
   - Don't move your head
   - Keep eyes focused on point
   - Blink naturally (it's OK)
4. **Point changes color** (green) when captured
5. **Next point appears** automatically

**What the system captures**:
- 10-15 video frames per point
- Average iris positions (reduces noise)
- Confidence scores for quality check

#### 5. Review & Confirm

After all 9 points:

1. App shows **calibration quality score** (0-100%)
   - >90%: Excellent
   - 80-89%: Good
   - 70-79%: Acceptable
   - <70%: Poor (should recalibrate)

2. **Preview mode**: Test calibration before saving
   - Look around screen
   - Visual overlay shows detected gaze
   - Verify it matches your actual gaze

3. **Save or Retry**:
   - If satisfied: Click **"Save Calibration"**
   - If not accurate: Click **"Retry Calibration"**

#### 6. Calibration Complete

✓ Calibration profile uploaded to cloud
✓ Applied to all future gaze commands
✓ You're ready to use CloudGaze!

---

## Best Practices

### Environment

✓ **Lighting**:
- Moderate, even lighting (not too bright or dark)
- Avoid direct sunlight on face
- No strong backlighting (window behind phone)

✓ **Background**:
- Uncluttered background
- Avoid moving people/objects behind you

✓ **Reflections**:
- Minimize screen reflections (adjust angle)
- If wearing glasses, ensure no glare

### Physical Position

✓ **Seating**:
- Sit comfortably in your normal wheelchair position
- Back supported, head relaxed
- Same position you'll use during actual navigation

✓ **Phone Position**:
- Securely mounted (won't move during use)
- Camera at eye level (or slightly above)
- 30-50cm distance (about arm's length)

✓ **Head Position**:
- Keep head still during calibration
- Face camera directly (not tilted)
- Chin level, not up or down

### Gaze Technique

✓ **Focus**:
- Look directly at each calibration point
- Focus on the center of the circle
- Don't just use peripheral vision

✓ **Natural**:
- Blink naturally (don't force eyes open)
- Relax face muscles
- Breathe normally

✓ **Consistency**:
- Use same eye gaze pattern you'll use during navigation
- If you wear glasses, wear them during calibration too
- Maintain consistent distance throughout

---

## Troubleshooting Calibration

### "No Face Detected" Error

**Causes**:
- Too far from camera
- Poor lighting
- Camera blocked

**Solutions**:
- Move closer (30-50cm range)
- Improve lighting
- Clean camera lens
- Check camera permissions in app

### Low Quality Score (<70%)

**Causes**:
- Inconsistent gaze during calibration
- Head movement
- Poor lighting
- Vision issues (tired eyes, uncorrected vision)

**Solutions**:
- Retry calibration in better conditions
- Take a short break if eyes feel tired
- Ensure you're wearing corrective lenses if needed
- Ask someone to verify you're looking at the points correctly

### Gaze Offset (Detected Gaze Doesn't Match Actual)

**Causes**:
- Improper phone position during calibration
- Head tilt
- Glasses causing refraction

**Solutions**:
- Recalibrate with phone at exact usage position
- Ensure head is level during calibration
- If wearing glasses, calibrate with them on
- Adjust phone angle slightly

### Jittery/Unstable Gaze

**Causes**:
- Poor WiFi connection
- Insufficient calibration data
- Eye fatigue

**Solutions**:
- Check WiFi signal strength
- Recalibrate with more precise focus
- Increase dwell time in settings (Settings → Sensitivity → Dwell Time)
- Take breaks to reduce eye strain

---

## Advanced Calibration

### Multi-Position Calibration

For users who change positions frequently:

1. Create separate calibration profiles:
   - Profile A: Indoor, seated upright
   - Profile B: Outdoor, reclined
   - Profile C: Different phone mount

2. Name profiles descriptively in app

3. Switch profiles based on current scenario

### Fine-Tuning

After initial calibration, you can fine-tune:

**Sensitivity** (Settings → Sensitivity):
- **High (0.9-1.0)**: Small eye movements trigger commands (more responsive)
- **Medium (0.7-0.8)**: Default, balanced
- **Low (0.5-0.6)**: Requires larger eye movements (more stable)

**Dwell Time** (Settings → Dwell Time):
- **Short (1.0s)**: Faster commands, may have accidental triggers
- **Medium (1.5s)**: Default, good balance
- **Long (2.0-3.0s)**: Slower but very deliberate commands

### Calibration for Special Needs

**Users with Limited Eye Movement**:
- Use fewer calibration points (5 instead of 9)
- Increase dwell time (2-3 seconds)
- Reduce sensitivity

**Users with Involuntary Eye Movements**:
- Increase dwell time significantly (3-5 seconds)
- Lower sensitivity
- Use temporal averaging (enable in advanced settings)

**Users with Glasses/Contacts**:
- Always calibrate while wearing them
- If using bifocals, calibrate while looking through primary lens
- Avoid highly reflective frames

---

## Recalibration

### When to Recalibrate

**Mandatory**:
- Switching users
- New phone or camera
- Major position change

**Recommended**:
- Weekly for regular users
- After long break (>1 week)
- When accuracy noticeably decreases
- When changing glasses/contacts

### Quick Recalibration (3-Point)

For minor adjustments:

1. Settings → Calibration → **"Quick Recalibrate"**
2. Only calibrates 3 points: Center, Left, Right
3. Takes ~30 seconds
4. Updates existing calibration without replacing it

### Full Recalibration (9-Point)

For major changes or poor accuracy:

1. Settings → Calibration → **"Full Recalibration"**
2. Replaces existing calibration completely
3. All 9 points captured
4. Takes ~3 minutes

---

## Calibration Data Management

### View Calibration History

Settings → Calibration → **"Calibration History"**

Shows:
- All past calibrations
- Quality scores
- Creation dates
- Active calibration (marked with ✓)

### Switch Between Calibrations

Useful if you have multiple profiles:

1. Settings → Calibration → **"Calibration History"**
2. Select desired calibration
3. Click **"Activate"**
4. Gaze processing now uses selected calibration

### Delete Old Calibrations

To free up storage:

1. Settings → Calibration → **"Calibration History"**
2. Swipe left on calibration
3. Click **"Delete"**
4. Confirm deletion

**Note**: Cannot delete currently active calibration

---

## Calibration Quality Metrics

### Understanding Your Score

**Quality Score Breakdown**:

```
100% - Perfect calibration (very rare)
90-99% - Excellent (production-ready)
80-89% - Good (acceptable for normal use)
70-79% - Fair (may have occasional errors)
60-69% - Poor (recalibration recommended)
<60% - Failed (must recalibrate)
```

**Quality Factors**:
1. **Consistency** (40%): How steady your gaze was at each point
2. **Coverage** (30%): How well calibration covers all directions
3. **Confidence** (20%): MediaPipe's confidence in face detection
4. **Repeatability** (10%): Consistency across multiple frames

### Improving Quality Score

**Tips**:
- Ensure excellent lighting
- Keep head perfectly still
- Focus intently on each point
- Don't rush (take full 2-3 seconds per point)
- Be well-rested (not tired eyes)
- Use comfortable seating position

---

## FAQ

**Q: How long does calibration last?**
A: Indefinitely, until conditions change (new phone, different position, etc.)

**Q: Can I skip calibration?**
A: Not recommended. System will work but with ~60-70% accuracy vs 90-95% with calibration.

**Q: Do I need to recalibrate if I change WiFi networks?**
A: No, calibration is independent of network.

**Q: Can two users share a calibration?**
A: No, each user needs their own calibration (eyes are unique).

**Q: What if I wear glasses sometimes and not others?**
A: Create two calibration profiles - one with glasses, one without.

**Q: How is calibration data stored?**
A: Encrypted in Firebase Cloud Storage, accessible only by you.

**Q: Can I export my calibration?**
A: Yes, Settings → Calibration → Export (creates JSON file).

---

## Support

For calibration issues not covered here:
- See [TROUBLESHOOTING.md](TROUBLESHOOTING.md)
- Check app logs (Settings → About → View Logs)
- Open GitHub issue with calibration quality report

---

**Remember**: Good calibration is the foundation of accurate gaze control. Take your time and ensure quality!
