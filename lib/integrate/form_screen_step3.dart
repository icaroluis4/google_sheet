import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:google_sheet/wizard/vistoria_wizard.dart';

class FormScreenStep3 extends StatefulWidget {
  const FormScreenStep3({super.key});

  @override
  State<FormScreenStep3> createState() => _FormScreenStep3State();
}

class _FormScreenStep3State extends State<FormScreenStep3> {
  bool suspeitaFraude = false;
  bool pendenciaComercial = false;
  bool pendenciaComercialSanada = false;
  final TextEditingController observacaoPendenciaController = TextEditingController();
  final TextEditingController observacaoPendenciaSanadaController = TextEditingController();
  List<File> fotosFraude = [];
  final wizard = VistoriaWizard.instance;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    // Se estiver editando, carrega os dados do wizard
    if (wizard.isEditing) {
      suspeitaFraude = wizard.suspeitaFraude;
      pendenciaComercial = wizard.existePendenciaComercial;
      pendenciaComercialSanada = wizard.pendenciaComercialSanada;
      observacaoPendenciaController.text = wizard.observacaoPendencia ?? '';
      observacaoPendenciaSanadaController.text = wizard.observacaoPendenciaSanada ?? '';
      fotosFraude = List.from(wizard.fotosFraudeFiles);
    } else {
      observacaoPendenciaController.clear();
      observacaoPendenciaSanadaController.clear();
    }
  }

  @override
  void dispose() {
    observacaoPendenciaController.dispose();
    observacaoPendenciaSanadaController.dispose();
    super.dispose();
  }

  void _adicionarFotoFraude() async {
    if (fotosFraude.length < 3) {
      final picked = await _picker.pickImage(source: ImageSource.gallery);
      if (picked != null) {
        setState(() {
          fotosFraude.add(File(picked.path));
        });
      }
    }
  }

  void _removerFotoFraude(int index) {
    setState(() {
      fotosFraude.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(wizard.isEditing ? 'Editar - Suspeita de Fraude' : 'Suspeita de Fraude')),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Card(
                elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CheckboxListTile(
                          value: suspeitaFraude,
                          onChanged: (val) =>
                              setState(() => suspeitaFraude = val ?? false),
                          title: const Text('Suspeita de fraude?'),
                        ),
                  if (suspeitaFraude) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Fotos de fraude (até 3)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        ...fotosFraude.asMap().entries.map(
                          (entry) => Stack(
                            alignment: Alignment.topRight,
                            children: [
                              Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  image: DecorationImage(
                                    image: FileImage(entry.value),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close, color: Colors.red),
                                onPressed: () => _removerFotoFraude(entry.key),
                              ),
                            ],
                          ),
                        ),
                        if (fotosFraude.length < 3)
                          GestureDetector(
                            onTap: _adicionarFotoFraude,
                            child: Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: Colors.blue[100],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.add_a_photo),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Existe pendência comercial?',
                        style: TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          ElevatedButton(
                            onPressed: () {
                              setState(() {
                                pendenciaComercial = true;
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: pendenciaComercial
                                  ? Colors.blue
                                  : Colors.grey[300],
                            ),
                            child: const Text('Sim'),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () {
                              setState(() {
                                pendenciaComercial = false;
                                pendenciaComercialSanada = false;
                                observacaoPendenciaController.clear();
                                observacaoPendenciaSanadaController.clear();
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: !pendenciaComercial
                                  ? Colors.blue
                                  : Colors.grey[300],
                            ),
                            child: const Text('Não'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (pendenciaComercial) ...[
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: observacaoPendenciaController,
                      decoration: const InputDecoration(
                        labelText: 'Observação',
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                      maxLength: 400,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pendência comercial foi sanada?',
                          style: TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  pendenciaComercialSanada = true;
                                });
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: pendenciaComercialSanada
                                    ? Colors.blue
                                    : Colors.grey[300],
                              ),
                              child: const Text('Sim'),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  pendenciaComercialSanada = false;
                                });
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: !pendenciaComercialSanada
                                    ? Colors.blue
                                    : Colors.grey[300],
                              ),
                              child: const Text('Não'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: observacaoPendenciaSanadaController,
                          decoration: const InputDecoration(
                            labelText: 'Observação',
                            border: OutlineInputBorder(),
                            alignLabelWithHint: true,
                          ),
                          maxLength: 400,
                          maxLines: 3,
                        ),
                      ],
                    ),
                  ],
                      ],
                    ),
                  ),
              ),
            ),
          ),
          // Botões fixos na parte inferior
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Voltar'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        wizard.suspeitaFraude = suspeitaFraude;
                        wizard.fotosFraudeFiles = fotosFraude.toList();
                        wizard.existePendenciaComercial = pendenciaComercial;
                        wizard.pendenciaComercialSanada = pendenciaComercialSanada;
                        wizard.observacaoPendencia = observacaoPendenciaController.text.trim().isEmpty ? null : observacaoPendenciaController.text.trim();
                        wizard.observacaoPendenciaSanada = observacaoPendenciaSanadaController.text.trim().isEmpty ? null : observacaoPendenciaSanadaController.text.trim();
                        Navigator.pushNamed(context, '/form4');
                      },
                      icon: const Icon(Icons.arrow_forward),
                      label: const Text('Próximo'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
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
}
