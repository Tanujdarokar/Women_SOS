import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:women_sos/main.dart';
import 'package:women_sos/services/api_service.dart';
import 'package:women_sos/services/sms_services.dart';
import 'package:women_sos/services/history_service.dart';
import 'package:women_sos/models/history_model.dart';

class CameraVideoScreen extends StatefulWidget {
  final String mode;
  const CameraVideoScreen({super.key, required this.mode});

  @override
  State<CameraVideoScreen> createState() => _CameraVideoScreenState();
}

class _CameraVideoScreenState extends State<CameraVideoScreen> with WidgetsBindingObserver {
  CameraController? controller;
  bool isInitialized = false;
  bool isRecording = false;
  bool isUploading = false;
  String? _cameraError;
  int _selectedCameraIndex = 0;
  FlashMode _flashMode = FlashMode.off;

  Timer? _recordTimer;
  int _recordSeconds = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    initializeCamera();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final CameraController? cameraController = controller;

    if (state == AppLifecycleState.inactive) {
      if (cameraController != null) {
        controller = null;
        if (mounted) {
          setState(() => isInitialized = false);
        }
        cameraController.dispose();
      }
    } else if (state == AppLifecycleState.resumed) {
      if (controller == null) {
        initializeCamera();
      }
    }
  }

  Future<void> initializeCamera([int? cameraIndex]) async {
    if (cameras.isEmpty) {
      try {
        cameras = await availableCameras();
      } catch (e) {
        debugPrint("Camera lookup error: $e");
      }
    }

    if (cameras.isEmpty) {
      if (mounted) {
        setState(() {
          isInitialized = false;
          _cameraError = "No camera hardware available on this device.";
        });
      }
      return;
    }

    if (cameraIndex != null) {
      _selectedCameraIndex = cameraIndex;
    }

    final previousController = controller;
    controller = null;
    if (mounted) {
      setState(() {
        isInitialized = false;
        _cameraError = null;
      });
    }
    await previousController?.dispose();

    final newController = CameraController(
      cameras[_selectedCameraIndex],
      ResolutionPreset.high,
      enableAudio: widget.mode == "Video",
      imageFormatGroup: ImageFormatGroup.yuv420,
    );
    controller = newController;

    try {
      await newController.initialize();
      await newController.setFlashMode(_flashMode);
      if (mounted) {
        setState(() {
          isInitialized = true;
          _cameraError = null;
        });
      }
    } catch (e) {
      debugPrint("Camera Init Error: $e");
      if (mounted) {
        setState(() {
          isInitialized = false;
          _cameraError =
              "Camera access failed. Please grant camera/microphone permissions.";
        });
      }
    }
  }

  void _switchCamera() {
    if (cameras.length < 2) return;
    final newIndex = (_selectedCameraIndex + 1) % cameras.length;
    initializeCamera(newIndex);
  }

  void _toggleFlash() async {
    if (controller == null || !controller!.value.isInitialized) return;
    final newMode = _flashMode == FlashMode.off ? FlashMode.torch : FlashMode.off;
    try {
      await controller!.setFlashMode(newMode);
      if (mounted) {
        setState(() => _flashMode = newMode);
      }
    } catch (e) {
      debugPrint("Flash Error: $e");
    }
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    controller?.dispose();
    super.dispose();
  }

  Future<void> _handleAction() async {
    if (controller == null || !controller!.value.isInitialized) return;

    if (widget.mode == "Camera") {
      await _takePicture();
    } else {
      if (isRecording) {
        await _stopRecording();
      } else {
        await _startRecording();
      }
    }
  }

  Future<String> _saveLocally(XFile file, String type) async {
    final directory = await getApplicationDocumentsDirectory();
    final evidenceDir = Directory('${directory.path}/evidence');
    if (!await evidenceDir.exists()) {
      await evidenceDir.create(recursive: true);
    }

    String ext = path.extension(file.path);
    if (type == "Video" && (ext.isEmpty || ext == ".temp")) {
      ext = ".mp4";
    } else if (type == "Photo" && (ext.isEmpty || ext == ".temp")) {
      ext = ".jpg";
    }

    final String fileName = '${type}_${DateTime.now().millisecondsSinceEpoch}$ext';
    final String localPath = '${evidenceDir.path}/$fileName';
    await File(file.path).copy(localPath);
    return localPath;
  }

  Future<void> _takePicture() async {
    if (controller == null || !controller!.value.isInitialized) return;

    setState(() => isUploading = true);
    try {
      final XFile photo = await controller!.takePicture();
      await _processEvidence(photo, "Photo");

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Photo evidence captured and saved!"),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      debugPrint("Take Picture Error: $e");
    } finally {
      if (mounted) setState(() => isUploading = false);
    }
  }

  Future<void> _processEvidence(XFile file, String type) async {
    final localPath = await _saveLocally(file, type);
    await ApiService.uploadEvidence(localPath, type);
    final contacts = await ApiService.getContacts();
    await SMSService.sendEvidenceAlert(type, contacts);

    await HistoryService.addHistoryItem(
      title: "$type Evidence Captured",
      description: "Successfully captured and saved $type evidence.",
      type: type == "Photo" ? HistoryType.photoCapture : HistoryType.videoCapture,
    );
  }

  Future<void> _startRecording() async {
    if (controller == null || !controller!.value.isInitialized || isRecording) return;

    try {
      await controller!.startVideoRecording();
      _recordSeconds = 0;
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (mounted) setState(() => _recordSeconds++);
      });
      if (mounted) setState(() => isRecording = true);
    } catch (e) {
      debugPrint("Start Recording Error: $e");
    }
  }

  Future<void> _stopRecording() async {
    if (controller == null || !controller!.value.isInitialized || !isRecording) return;

    _recordTimer?.cancel();
    setState(() {
      isRecording = false;
      isUploading = true;
    });

    try {
      final XFile video = await controller!.stopVideoRecording();
      await _processEvidence(video, "Video");

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Video evidence recorded and saved!"),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      debugPrint("Stop Recording Error: $e");
    } finally {
      if (mounted) setState(() => isUploading = false);
    }
  }

  String _formatTimer(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return "$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_cameraError != null) {
      return Container(
        color: Colors.black,
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.videocam_off_rounded,
                size: 64,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                _cameraError!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => initializeCamera(),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text("RETRY CAMERA"),
              ),
            ],
          ),
        ),
      );
    }

    if (!isInitialized || controller == null) {
      return Container(
        color: Colors.black,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: theme.colorScheme.primary),
              const SizedBox(height: 20),
              Text(
                "Initializing ${widget.mode}...",
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // Camera Preview
          SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: controller!.value.previewSize?.height ?? 1,
                height: controller!.value.previewSize?.width ?? 1,
                child: CameraPreview(controller!),
              ),
            ),
          ),

          // Top Header & Controls Overlay
          Positioned(
            top: 50,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        widget.mode == "Camera"
                            ? Icons.camera_alt_rounded
                            : Icons.videocam_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        widget.mode.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                if (isRecording)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.fiber_manual_record, color: Colors.white, size: 14),
                        const SizedBox(width: 6),
                        Text(
                          "REC ${_formatTimer(_recordSeconds)}",
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Row(
                    children: [
                      IconButton(
                        onPressed: _toggleFlash,
                        icon: Icon(
                          _flashMode == FlashMode.torch
                              ? Icons.flash_on_rounded
                              : Icons.flash_off_rounded,
                          color: Colors.white,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black45,
                        ),
                      ),
                      if (cameras.length > 1) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: _switchCamera,
                          icon: const Icon(Icons.flip_camera_ios_rounded, color: Colors.white),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black45,
                          ),
                        ),
                      ],
                    ],
                  ),
              ],
            ),
          ),

          // Bottom Controls Overlay
          Container(
            padding: const EdgeInsets.fromLTRB(30, 0, 30, 100),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Colors.black54, Colors.transparent],
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildActionButton(theme),
              ],
            ),
          ),

          // Non-blocking Evidence Processing Banner
          if (isUploading)
            Positioned(
              top: 110,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      "Securing Evidence...",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildActionButton(ThemeData theme) {
    final bool isCamera = widget.mode == "Camera";
    final Color btnColor = isRecording
        ? Colors.white
        : (isCamera ? theme.colorScheme.primary : Colors.redAccent);

    return GestureDetector(
      onTap: isUploading ? null : _handleAction,
      child: Container(
        height: 85,
        width: 85,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
        ),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: btnColor,
            boxShadow: [
              BoxShadow(
                color: btnColor.withValues(alpha: 0.4),
                blurRadius: 18,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Icon(
            isRecording
                ? Icons.stop_rounded
                : (isCamera ? Icons.camera_alt_rounded : Icons.videocam_rounded),
            color: isRecording ? Colors.redAccent : Colors.white,
            size: 38,
          ),
        ),
      ),
    );
  }
}
