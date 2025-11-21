// lib/main.dart
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:merchant_ai_pro/api.dart';
import 'package:merchant_ai_pro/proposal_editor.dart';
import 'package:merchant_ai_pro/realtime.dart';

import 'ocr.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'AI Merchant Proposal',
      home: HomePage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _processorCtrl = TextEditingController();
  Uint8List? _fileBytes;
  String _fileName = '';
  String _status = 'Ready';

  final ImagePicker _picker = ImagePicker();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _processorCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Merchant Analyzer')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: <Widget>[
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Merchant Name'),
            ),
            TextField(
              controller: _processorCtrl,
              decoration: const InputDecoration(labelText: 'Current Processor'),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: <Widget>[
                ElevatedButton.icon(
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Take Photo'),
                  onPressed: () => _pickImage(ImageSource.camera),
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.attach_file),
                  label: const Text('Upload PDF'),
                  onPressed: _pickPdf,
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_fileName.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Loaded: $_fileName',
                  style: const TextStyle(fontSize: 12, color: Colors.green),
                ),
              ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fileBytes == null ? null : _analyze,
              child: const Text('Analyze & Generate Proposal'),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: SingleChildScrollView(
                child: Text(
                  _status,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- CAMERA ----------
  Future<void> _pickImage(ImageSource source) async {
    final XFile? photo = await _picker.pickImage(source: source);
    if (photo != null) {
      final Uint8List bytes = await photo.readAsBytes();
      setState(() {
        _fileBytes = bytes;
        _fileName = photo.name;
        _status = 'Photo captured: ${photo.name}';
      });
    }
  }

  // ---------- FILE PICKER ----------
  Future<void> _pickPdf() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: <String>['pdf'],
    );
    if (result != null && result.files.single.bytes != null) {
      final Uint8List bytes = result.files.single.bytes!;
      setState(() {
        _fileBytes = bytes;
        _fileName = result.files.single.name;
        _status = 'PDF loaded: ${result.files.single.name}';
      });
    }
  }

Future<void> _analyze() async {
  setState(() => _status = 'Running OCR...');

  // 1. Run OCR
  final String ocrText = await extractText(_fileBytes!);

  // 2. Extract current effective rate (simple but works)
  double currentRate = 2.90; // fallback
  final match = RegExp(r'(\d+\.\d+)%').firstMatch(ocrText);
  if (match != null) {
    currentRate = double.tryParse(match.group(1)!) ?? currentRate;
  }

  setState(() {
    _status = 'OCR Complete! Detected rate: ${currentRate.toStringAsFixed(2)}%';
  });

  // 3. Show the Meat-on-the-Bone slider
  final double? selectedMarkup = await showModalBottomSheet<double>(
    // ignore: use_build_context_synchronously
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => DraggableScrollableSheet(
      initialChildSize: 0.9,
      maxChildSize: 0.95,
      builder: (_, controller) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: ProposalEditor(
          currentRate: currentRate,
          onConfirm: (markup) {
            Navigator.pop(context, markup);  // ← THIS WAS THE BUG!
          },
        ),
      ),
    ),
  );

  if (selectedMarkup == null) {
    setState(() => _status = 'Proposal cancelled');
    return;
  }

  setState(() => _status = 'Generating AI proposal with ${selectedMarkup.toStringAsFixed(2)}% markup...');

  // 4. Upload with selected markup
  try {
    final statementId = await ApiService.uploadStatement(
      merchantName: _nameCtrl.text.trim(),
      processor: _processorCtrl.text.trim(),
      fileBytes: _fileBytes!,
      ocrText: ocrText,
      agentMarkup: selectedMarkup,
    );

    RealtimeService.onProposalUpdate = (text) {
      setState(() as VoidCallback);
    };
    RealtimeService.connect(statementId);

    setState(() => _status = 'Proposal streaming live...');
  } catch (e) {
    setState(() => _status = 'Error: $e');
  }
}


}