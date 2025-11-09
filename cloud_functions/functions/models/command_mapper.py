"""
Command Mapper
Maps gaze coordinates to wheelchair movement commands
"""

import logging

logger = logging.getLogger(__name__)


class CommandMapper:
    """
    Maps 2D gaze coordinates to wheelchair commands
    """

    def __init__(self, threshold_x=0.15, threshold_y=0.20):
        """
        Initialize command mapper

        Args:
            threshold_x: Horizontal threshold for LEFT/RIGHT (0.0 - 1.0)
            threshold_y: Vertical threshold for UP/DOWN (0.0 - 1.0)
        """
        self.threshold_x = threshold_x
        self.threshold_y = threshold_y

        logger.info(f'[INFO] CommandMapper initialized (threshold_x={threshold_x}, threshold_y={threshold_y})')

    def map_gaze_to_command(self, gaze_x, gaze_y):
        """
        Map gaze coordinates to wheelchair command

        Args:
            gaze_x: Horizontal gaze position (-1.0 to 1.0)
                   Negative = looking left, Positive = looking right
            gaze_y: Vertical gaze position (-1.0 to 1.0)
                   Negative = looking up, Positive = looking down

        Returns:
            Command string: 'FORWARD', 'LEFT', 'RIGHT', or 'STOP'
        """

        # Check horizontal direction first (more important for wheelchair)
        if gaze_x < -self.threshold_x:
            # Looking left
            command = 'LEFT'
        elif gaze_x > self.threshold_x:
            # Looking right
            command = 'RIGHT'
        else:
            # Looking center
            # Check if looking down (could be STOP)
            if gaze_y > self.threshold_y:
                # Looking down = STOP
                command = 'STOP'
            else:
                # Looking forward/center = FORWARD
                command = 'FORWARD'

        logger.info(f'[INFO] Gaze ({gaze_x:.3f}, {gaze_y:.3f}) → Command: {command}')

        return command

    def set_thresholds(self, threshold_x=None, threshold_y=None):
        """
        Update thresholds (for calibration adjustments)

        Args:
            threshold_x: New horizontal threshold (optional)
            threshold_y: New vertical threshold (optional)
        """
        if threshold_x is not None:
            self.threshold_x = threshold_x
            logger.info(f'[INFO] Updated threshold_x to {threshold_x}')

        if threshold_y is not None:
            self.threshold_y = threshold_y
            logger.info(f'[INFO] Updated threshold_y to {threshold_y}')
