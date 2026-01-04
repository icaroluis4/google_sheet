import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sheet/wizard/vistoria_wizard.dart';

class FormScreenStep1 extends StatefulWidget {
  const FormScreenStep1({super.key});

  @override
  State<FormScreenStep1> createState() => _FormScreenStep1State();
}

class _FormScreenStep1State extends State<FormScreenStep1> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController seiController = TextEditingController();
  final TextEditingController empreendedorController = TextEditingController();
  final TextEditingController cpfCnpjController = TextEditingController();
  String statusConstrucao = 'Não iniciada';
  String viabilidadeAgua = 'Não';
  String viabilidadeEsgoto = 'Não';
  DateTime? dataVisita;
  final wizard = VistoriaWizard.instance;

  List<Map<String, dynamic>> get matriculas => wizard.matriculas;

  void _addMatricula() {
    setState(() {
      matriculas.add({
        'numero': '',
        'status': 'Existente',
        'debito': false,
        'valor': '',
      });
    });
  }

  void _removeMatricula(int index) {
    setState(() {
      matriculas.removeAt(index);
    });
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        dataVisita = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dados do Imóvel')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Informações principais',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: seiController,
                        decoration: const InputDecoration(
                          labelText: 'Nº do SEI',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        validator: (value) => value == null || value.isEmpty
                            ? 'Informe o Nº do SEI'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: empreendedorController,
                        decoration: const InputDecoration(
                          labelText: 'Empreendedor Solicitante',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) => value == null || value.isEmpty
                            ? 'Informe o empreendedor'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: cpfCnpjController,
                        decoration: const InputDecoration(
                          labelText: 'CPF/CNPJ',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        validator: (value) => value == null || value.isEmpty
                            ? 'Informe o CPF/CNPJ'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: statusConstrucao,
                        decoration: const InputDecoration(
                          labelText: 'Status da construção',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Não iniciada',
                            child: Text('Não iniciada'),
                          ),
                          DropdownMenuItem(
                            value: 'Iniciada',
                            child: Text('Iniciada'),
                          ),
                        ],
                        onChanged: (String? value) {
                          setState(() {
                            statusConstrucao = value ?? 'Não iniciada';
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: viabilidadeAgua,
                        decoration: const InputDecoration(
                          labelText: 'Viabilidade de água?',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Não',
                            child: Text('Não'),
                          ),
                          DropdownMenuItem(
                            value: 'Sim',
                            child: Text('Sim'),
                          ),
                        ],
                        onChanged: (String? value) {
                          setState(() {
                            viabilidadeAgua = value ?? 'Não';
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: viabilidadeEsgoto,
                        decoration: const InputDecoration(
                          labelText: 'Viabilidade de esgoto?',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Não',
                            child: Text('Não'),
                          ),
                          DropdownMenuItem(
                            value: 'Sim',
                            child: Text('Sim'),
                          ),
                        ],
                        onChanged: (String? value) {
                          setState(() {
                            viabilidadeEsgoto = value ?? 'Não';
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              dataVisita == null
                                  ? 'Data da visita: não selecionada'
                                  : 'Data da visita: ${dataVisita!.day}/${dataVisita!.month}/${dataVisita!.year}',
                            ),
                          ),
                          TextButton(
                            onPressed: () => _selectDate(context),
                            child: const Text('Selecionar'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Matrículas',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: _addMatricula,
                          ),
                        ],
                      ),
                      ...matriculas.asMap().entries.map((entry) {
                        final i = entry.key;
                        final matricula = entry.value;
                        return Card(
                          color: Colors.grey[100],
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          child: Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        initialValue: matricula['numero'],
                                        decoration: const InputDecoration(
                                          labelText: 'Número da Matrícula',
                                          border: OutlineInputBorder(),
                                        ),
                                        onChanged: (val) =>
                                            matriculas[i]['numero'] = val,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                      ),
                                      onPressed: () => _removeMatricula(i),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: DropdownButtonFormField<String>(
                                        initialValue: matricula['status'],
                                        items: const [
                                          DropdownMenuItem(
                                            value: 'Existente',
                                            child: Text('Existente'),
                                          ),
                                          DropdownMenuItem(
                                            value: 'Não existe',
                                            child: Text('Não existe'),
                                          ),
                                        ],
                                        onChanged: (val) => setState(
                                          () => matriculas[i]['status'] = val,
                                        ),
                                        decoration: const InputDecoration(
                                          labelText: 'Status',
                                          border: OutlineInputBorder(),
                                        ),
                                      ),
                                    ),
                                    Checkbox(
                                      value: matricula['debito'],
                                      onChanged: (val) => setState(
                                        () => matriculas[i]['debito'] =
                                            val ?? false,
                                      ),
                                    ),
                                    const Text('Débito?'),
                                    const SizedBox(width: 8),
                                    SizedBox(
                                      width: 80,
                                      child: TextFormField(
                                        initialValue: matricula['valor'],
                                        decoration: const InputDecoration(
                                          labelText: 'Valor',
                                          border: OutlineInputBorder(),
                                        ),
                                        keyboardType: TextInputType.number,
                                        onChanged: (val) =>
                                            matriculas[i]['valor'] = val,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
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
                      if (_formKey.currentState!.validate()) {
                        // Persistir no wizard
                        wizard.numeroSei = seiController.text.trim();
                        wizard.empreendedor = empreendedorController.text.trim();
                        wizard.cpfCnpj = cpfCnpjController.text.trim();
                        wizard.statusConstrucao = statusConstrucao;
                        wizard.viabilidadeAgua = viabilidadeAgua;
                        wizard.viabilidadeEsgoto = viabilidadeEsgoto;
                        wizard.dataVisita = dataVisita;
                        Navigator.pushNamed(context, '/form2');
                      }
                    },
                    child: const Text('Próximo'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
