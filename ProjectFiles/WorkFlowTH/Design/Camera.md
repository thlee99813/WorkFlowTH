# Camera

Check the installed Cinemachine version, active camera, Brain and follow or look-at target. Use the existing camera controller for transitions, shake, zoom and target changes.

Keep input collection and camera behavior separate. Avoid moving Camera.main's transform every frame. For a transition bug, enter the scene through the normal gameplay path and check which camera becomes active.
