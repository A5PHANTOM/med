import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:medilingo/screens/results_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _processImage(BuildContext context, String imagePath) async {
    final textRecognizer = TextRecognizer();
    final recognizedText = await textRecognizer.processImage(
      InputImage.fromFilePath(imagePath),
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ResultsScreen(extractedText: recognizedText.text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.green.shade50,
      appBar: AppBar(
        title: const Text('MediLingo'),
        centerTitle: true,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildScanButton(
                context,
                label: 'Scan with Camera',
                icon: Icons.camera_alt,
                color: Colors.green,
                onTap: () async {
                  final picker = ImagePicker();
                  final image = await picker.pickImage(source: ImageSource.camera);
                  if (image != null) _processImage(context, image.path);
                },
              ),
              const SizedBox(height: 20),
              _buildScanButton(
                context,
                label: 'Upload from Gallery',
                icon: Icons.photo_library,
                color: Colors.blue,
                onTap: () async {
                  final picker = ImagePicker();
                  final image = await picker.pickImage(source: ImageSource.gallery);
                  if (image != null) _processImage(context, image.path);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScanButton(BuildContext context,
      {required String label,
      required IconData icon,
      required Color color,
      required VoidCallback onTap}) {
    return ElevatedButton.icon(
      icon: Icon(icon, size: 22),
      label: Text(label, style: const TextStyle(fontSize: 18)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 55),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: onTap,
    );
  }
}
