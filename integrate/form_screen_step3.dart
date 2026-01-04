import 'package:flutter/material.dart';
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
  List<String> fotosExtras = [];
  final wizard = VistoriaWizard.instance;

  @override
  void initState() {
    super.initState();
    // Limpar os controladores ao iniciar
    observacaoPendenciaController.clear();
    observacaoPendenciaSanadaController.clear();
  }

  @override
  void dispose() {
    observacaoPendenciaController.dispose();
    observacaoPendenciaSanadaController.dispose();
    super.dispose();
  }

  void _adicionarFotoExtra() {
    if (fotosExtras.length < 3) {
      setState(() {
        fotosExtras.add('foto_extra_${fotosExtras.length + 1}.jpg');
      });
    }
  }

  void _removerFotoExtra(int index) {
    setState(() {
      fotosExtras.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Suspeita de Fraude')),
      body: SingleChildScrollView(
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
                    'Fotos extras (até 3)',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ...fotosExtras.asMap().entries.map(
                        (entry) => Stack(
                          alignment: Alignment.topRight,
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              color: Colors.grey[300],
                              child: Center(child: Text(entry.value)),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.red),
                              onPressed: () => _removerFotoExtra(entry.key),
                            ),
                          ],
                        ),
                      ),
                      if (fotosExtras.length < 3)
                        GestureDetector(
                          onTap: _adicionarFotoExtra,
                          child: Container(
                            width: 80,
                            height: 80,
                            color: Colors.blue[100],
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
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      child: const Text('Voltar'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        // Persistir no wizard
                        wizard.suspeitaFraude = suspeitaFraude;
                        wizard.fotosFraude = fotosExtras.toList();
                        wizard.existePendenciaComercial = pendenciaComercial;
                        wizard.pendenciaComercialSanada = pendenciaComercialSanada;
                        wizard.observacaoPendencia = observacaoPendenciaController.text.trim().isEmpty ? null : observacaoPendenciaController.text.trim();
                        wizard.observacaoPendenciaSanada = observacaoPendenciaSanadaController.text.trim().isEmpty ? null : observacaoPendenciaSanadaController.text.trim();
                        Navigator.pushNamed(context, '/form4');
                      },
                      child: const Text('Próximo'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
