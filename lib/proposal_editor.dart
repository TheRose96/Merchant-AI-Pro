// lib/proposal_editor.dart
import 'package:flutter/material.dart';

class ProposalEditor extends StatefulWidget {
  final double currentEffectiveRate;  // from OCR
  final Function(double) onConfirm;

  const ProposalEditor({
    super.key,
    required this.currentEffectiveRate,
    required this.onConfirm,
  });

  @override
  State<ProposalEditor> createState() => _ProposalEditorState();
}

class _ProposalEditorState extends State<ProposalEditor> {
  late double proposedMarkup;

  @override
  void initState() {
    super.initState();
    // Default: 0.80% markup above interchange (you can tweak)
    proposedMarkup = 0.80;
  }

  @override
  Widget build(BuildContext context) {
    double proposedRate = widget.currentEffectiveRate - 0.30 + proposedMarkup; // rough example

    return Scaffold(
      appBar: AppBar(title: const Text("Set Your Margin")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              "Meat on the Bone Slider",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 30),

            Text(
              "Current effective rate: ${widget.currentEffectiveRate.toStringAsFixed(2)}%",
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 20),

            Text(
              "Your proposed rate: ${proposedRate.toStringAsFixed(2)}%",
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.green),
            ),
            const SizedBox(height: 40),

            const Text("Markup above interchange (Meat on the Bone)", style: TextStyle(fontSize: 16)),
            Slider(
              value: proposedMarkup,
              min: 0.30,
              max: 2.00,
              divisions: 34,
              label: "${proposedMarkup.toStringAsFixed(2)}%",
              onChanged: (val) => setState(() => proposedMarkup = val),
            ),
            Text("${proposedMarkup.toStringAsFixed(2)}%", style: const TextStyle(fontSize: 20)),

            const Spacer(),

            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 56),
                backgroundColor: Colors.green,
              ),
              onPressed: () {
                widget.onConfirm(proposedMarkup);
                Navigator.pop(context);
              },
              child: const Text("Generate AI Proposal with This Rate", style: TextStyle(fontSize: 18)),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
