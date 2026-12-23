MediaPipe Tasks Vision 0.10.14 (npm: @mediapipe/tasks-vision) and the Face Landmarker model (float16/1), for the face scan.
License: Apache 2.0, see LICENSE. The files load only when a person opens the face scan; the picture never leaves the device.
The app reads the model from `face_landmarker.json` (base64), because some hosts do not serve the `.task` extension.
