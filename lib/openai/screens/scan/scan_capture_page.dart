import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:scanneranimal/nav.dart';
import 'package:scanneranimal/openai/ai_diagnosis_service.dart';
import 'package:scanneranimal/widgets/farm_background_scaffold.dart';

class ScanCapturePage extends StatefulWidget {
  final String animalId;
  final String mode; 

  const ScanCapturePage({
    super.key,
    required this.animalId,
    required this.mode,
  });

  @override
  State<ScanCapturePage> createState() => _ScanCapturePageState();
}

class _ScanCapturePageState extends State<ScanCapturePage> {
  final List<Uint8List> _photos = [];
  bool _isProcessing = false;
  String? _detectedMicrochipId; 
  final ImagePicker _picker = ImagePicker();

  final TextEditingController _microchipController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // El NFC del teléfono (13,56 MHz) no puede leer el microchip implantado
    // (134,2 kHz), así que el número se ingresa a mano.
  }

  @override
  void dispose() {
    _microchipController.dispose();
    super.dispose();
  }

  // --- Lógica de Fotos ---

  Future<void> _pickImageSource() async {
    if (_photos.length >= 3) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.9),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Colors.greenAccent),
                title: const Text("Cámara", style: TextStyle(color: Colors.white)),
                onTap: () { Navigator.pop(context); _processPicker(ImageSource.camera); },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Colors.greenAccent),
                title: const Text("Galería", style: TextStyle(color: Colors.white)),
                onTap: () { Navigator.pop(context); _processPicker(ImageSource.gallery); },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _processPicker(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 35,
        maxWidth: 512,
        maxHeight: 512,
      );

      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() => _photos.add(bytes));
      }
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  Future<void> _processDiagnosis() async {
    if (_photos.isEmpty) return;
    setState(() => _isProcessing = true);

    try {
      const service = AiDiagnosisService();
      final result = await service.diagnose(
        animalId: widget.animalId,
        animalCategory: widget.animalId,
        mode: widget.mode,
        photos: _photos,
        microchipId: _detectedMicrochipId, 
      );

      if (mounted) context.push(AppRoutes.scanResult, extra: result);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isMicrochipMode = widget.mode == 'microchip';

    return FarmBackgroundScaffold(
      title: isMicrochipMode ? 'Identificación Microchip' : 'Captura IA',
      child: Container(
        color: Colors.transparent, 
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            if (isMicrochipMode) _buildMicrochipField(),
            const SizedBox(height: 20),
            Text(
              "Análisis de ${widget.animalId}",
              style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const Text(
              "Captura 3 fotos para un análisis preciso",
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 30),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2, crossAxisSpacing: 15, mainAxisSpacing: 15
                ),
                itemCount: 3,
                itemBuilder: (context, index) {
                  final hasPhoto = index < _photos.length;
                  return GestureDetector(
                    onTap: hasPhoto ? null : _pickImageSource,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.2), 
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(
                          color: hasPhoto ? Colors.greenAccent : Colors.white38, 
                          width: 2
                        ),
                      ),
                      child: hasPhoto 
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(23),
                            child: Stack(
                              children: [
                                Positioned.fill(child: Image.memory(_photos[index], fit: BoxFit.cover)),
                                Positioned(
                                  top: 8, right: 8, 
                                  child: GestureDetector(
                                    onTap: () => setState(() => _photos.removeAt(index)), 
                                    child: const CircleAvatar(
                                      radius: 14, backgroundColor: Colors.red, 
                                      child: Icon(Icons.close, size: 18, color: Colors.white)
                                    )
                                  )
                                ),
                              ],
                            ),
                          )
                        : const Icon(Icons.add_a_photo, color: Colors.white, size: 45),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            if (_isProcessing)
              const Column(
                children: [
                  CircularProgressIndicator(color: Colors.greenAccent),
                  SizedBox(height: 15),
                  Text("Analizando Identidad...", style: TextStyle(color: Colors.white)),
                ],
              )
            else
              Padding(
                padding: const EdgeInsets.only(bottom: 40),
                child: SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: ElevatedButton(
                    onPressed: (_photos.length >= 1) ? _processDiagnosis : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isMicrochipMode ? Colors.blueAccent : Colors.greenAccent.shade700,
                      disabledBackgroundColor: Colors.white10,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                    ),
                    child: Text(
                      isMicrochipMode && _detectedMicrochipId == null 
                        ? "INGRESA EL MICROCHIP" 
                        : "ANALIZAR AHORA", 
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMicrochipField() {
    return TextField(
      controller: _microchipController,
      keyboardType: TextInputType.number,
      maxLength: 15,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: 'Número de microchip (15 dígitos)',
        labelStyle: const TextStyle(color: Colors.white70),
        hintText: 'Ej.: 941000012345678',
        hintStyle: const TextStyle(color: Colors.white38),
        counterStyle: const TextStyle(color: Colors.white38),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Colors.blueAccent),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Colors.blueAccent, width: 2),
        ),
      ),
      onChanged: (value) {
        final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
        setState(() {
          _detectedMicrochipId = digits.length == 15 ? digits : null;
        });
      },
    );
  }
}
