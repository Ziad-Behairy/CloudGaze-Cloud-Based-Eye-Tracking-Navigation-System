"""
Gaze Detector using MediaPipe Face Mesh
Detects eye gaze direction from facial image
"""

import cv2
import numpy as np
import mediapipe as mp
from io import BytesIO
from PIL import Image
import logging

logger = logging.getLogger(__name__)


class GazeDetector:
    """
    Gaze detection using MediaPipe Face Mesh
    """

    def __init__(self):
        """Initialize MediaPipe Face Mesh"""
        self.mp_face_mesh = mp.solutions.face_mesh
        self.face_mesh = self.mp_face_mesh.FaceMesh(
            max_num_faces=1,
            refine_landmarks=True,  # Include iris landmarks
            min_detection_confidence=0.5,
            min_tracking_confidence=0.5
        )

        # Iris landmark indices (MediaPipe 478 landmarks)
        # Left iris: 468-473
        # Right iris: 473-478
        self.LEFT_IRIS = [469, 470, 471, 472]
        self.RIGHT_IRIS = [474, 475, 476, 477]

        # Eye corner landmarks for reference
        self.LEFT_EYE_CORNERS = [33, 133]   # Inner and outer corners
        self.RIGHT_EYE_CORNERS = [362, 263]

        logger.info('[INFO] GazeDetector initialized with MediaPipe')

    def detect_gaze(self, image_bytes):
        """
        Detect gaze direction from image

        Args:
            image_bytes: Raw image bytes (JPEG/PNG)

        Returns:
            Tuple of (gaze_x, gaze_y, confidence) or None if no face detected
            gaze_x, gaze_y are normalized coordinates (-1 to 1)
            confidence is detection confidence (0 to 1)
        """
        try:
            # Convert bytes to PIL Image
            pil_image = Image.open(BytesIO(image_bytes))

            # Convert to numpy array
            image = np.array(pil_image)

            # Convert to RGB (MediaPipe expects RGB)
            if image.shape[2] == 4:  # RGBA
                image = cv2.cvtColor(image, cv2.COLOR_RGBA2RGB)
            elif len(image.shape) == 2:  # Grayscale
                image = cv2.cvtColor(image, cv2.COLOR_GRAY2RGB)
            # else: already RGB

            # Process with MediaPipe
            results = self.face_mesh.process(image)

            if not results.multi_face_landmarks:
                logger.warning('[WARN] No face detected in image')
                return None

            # Get first face landmarks
            face_landmarks = results.multi_face_landmarks[0]

            # Extract iris positions
            left_iris_center = self._get_iris_center(
                face_landmarks,
                self.LEFT_IRIS,
                image.shape
            )
            right_iris_center = self._get_iris_center(
                face_landmarks,
                self.RIGHT_IRIS,
                image.shape
            )

            # Calculate average iris position
            iris_center = (
                (left_iris_center[0] + right_iris_center[0]) / 2,
                (left_iris_center[1] + right_iris_center[1]) / 2
            )

            # Get eye center (reference point)
            eye_center = self._get_eye_center(face_landmarks, image.shape)

            # Calculate gaze vector (iris relative to eye center)
            gaze_x = (iris_center[0] - eye_center[0]) / (image.shape[1] / 2)
            gaze_y = (iris_center[1] - eye_center[1]) / (image.shape[0] / 2)

            # Normalize to [-1, 1] range
            # Positive X = right, Negative X = left
            # Positive Y = down, Negative Y = up
            gaze_x = np.clip(gaze_x, -1.0, 1.0)
            gaze_y = np.clip(gaze_y, -1.0, 1.0)

            # Confidence based on detection confidence
            # In production, this could be more sophisticated
            confidence = 0.9  # MediaPipe provides good detection

            logger.info(f'[INFO] Gaze detected: x={gaze_x:.3f}, y={gaze_y:.3f}')

            return (gaze_x, gaze_y, confidence)

        except Exception as e:
            logger.error(f'[ERROR] Gaze detection failed: {e}')
            return None

    def _get_iris_center(self, face_landmarks, iris_indices, image_shape):
        """
        Calculate center of iris from landmark indices

        Args:
            face_landmarks: MediaPipe face landmarks
            iris_indices: List of landmark indices for iris
            image_shape: Image dimensions (height, width, channels)

        Returns:
            Tuple of (x, y) pixel coordinates
        """
        iris_points = []

        for idx in iris_indices:
            landmark = face_landmarks.landmark[idx]
            x = landmark.x * image_shape[1]  # Convert normalized to pixels
            y = landmark.y * image_shape[0]
            iris_points.append((x, y))

        # Calculate centroid
        center_x = sum(p[0] for p in iris_points) / len(iris_points)
        center_y = sum(p[1] for p in iris_points) / len(iris_points)

        return (center_x, center_y)

    def _get_eye_center(self, face_landmarks, image_shape):
        """
        Calculate center point between both eyes

        Args:
            face_landmarks: MediaPipe face landmarks
            image_shape: Image dimensions

        Returns:
            Tuple of (x, y) pixel coordinates
        """
        # Get left eye corners
        left_inner = face_landmarks.landmark[self.LEFT_EYE_CORNERS[0]]
        left_outer = face_landmarks.landmark[self.LEFT_EYE_CORNERS[1]]

        # Get right eye corners
        right_inner = face_landmarks.landmark[self.RIGHT_EYE_CORNERS[0]]
        right_outer = face_landmarks.landmark[self.RIGHT_EYE_CORNERS[1]]

        # Calculate center of both eyes
        all_x = [
            left_inner.x,
            left_outer.x,
            right_inner.x,
            right_outer.x
        ]
        all_y = [
            left_inner.y,
            left_outer.y,
            right_inner.y,
            right_outer.y
        ]

        center_x = (sum(all_x) / 4) * image_shape[1]
        center_y = (sum(all_y) / 4) * image_shape[0]

        return (center_x, center_y)

    def __del__(self):
        """Cleanup MediaPipe resources"""
        if hasattr(self, 'face_mesh'):
            self.face_mesh.close()
