import 'package:flutter/material.dart';
import 'services/sheets_service.dart';
import 'models/vistoria.dart';
import 'package:google_sheet/wizard/vistoria_wizard.dart';
import 'integrate/dashboard_screen.dart';
import 'integrate/form_screen_step1.dart';
import 'integrate/form_screen_step2.dart';
import 'integrate/form_screen_step3.dart';
import 'integrate/form_screen_step4.dart';
import 'dart:math';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SheetsApp());
}

class SheetsApp extends StatelessWidget {
  const SheetsApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vistorias Sheets',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
      home: const HomePage(),
      routes: {
        '/form1': (_) => const FormScreenStep1(),
        '/form2': (_) => const FormScreenStep2(),
        '/form3': (_) => const FormScreenStep3(),
        '/form4': (_) => const FormScreenStep4(),
      },
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Pré-preenche com o ID padrão informado pelo usuário para agilizar testes.
  final _spreadsheetController = TextEditingController(text: '1hHmWr3jns-1B_0SCQ1smclP_zxJeU0xtyN08Fmb2XyY');
  // Nome da aba (sheet). Agora configurável; default conforme planilha enviada: Página1
  final _sheetNameController = TextEditingController(text: 'Página1');
  final _service = SheetsService.instance;
  String? _error;

  @override
  void dispose() {
    _spreadsheetController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() => _error = null);
    try {
      await _service.signIn();
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  Future<void> _logout() async {
    await _service.signOut();
    setState(() {});
  }

  void _openVistorias() {
    final id = _spreadsheetController.text.trim();
    final sheetName = _sheetNameController.text.trim();
    if (id.isEmpty) {
      setState(() => _error = 'Informe o Spreadsheet ID');
      return;
    }
    if (sheetName.isEmpty) {
      setState(() => _error = 'Informe o nome da aba (ex: Página1)');
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => VistoriasPage(spreadsheetId: id, sheetName: sheetName),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final logged = _service.isLoggedIn;
    return Scaffold(
      appBar: AppBar(title: const Text('Google Sheets - Vistorias')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(logged ? 'Logado como: ${_service.user?.email}' : 'Não autenticado'),
            const SizedBox(height: 12),
            TextField(
              controller: _spreadsheetController,
              decoration: const InputDecoration(
                labelText: 'Spreadsheet ID',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _sheetNameController,
              decoration: const InputDecoration(
                labelText: 'Nome da aba (sheet)',
                helperText: 'Ex: Página1 (será usada para montar o range)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 12, children: [
              ElevatedButton.icon(
                onPressed: logged ? null : _login,
                icon: const Icon(Icons.login),
                label: const Text('Login Google'),
              ),
              ElevatedButton.icon(
                onPressed: logged ? _logout : null,
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
              ),
              ElevatedButton.icon(
                onPressed: logged ? _openVistorias : null,
                icon: const Icon(Icons.table_chart),
                label: const Text('Vistorias'),
              ),
              ElevatedButton.icon(
                onPressed: logged ? () {
                  final id = _spreadsheetController.text.trim();
                  final sheet = _sheetNameController.text.trim();
                  if (id.isEmpty || sheet.isEmpty) {
                    setState(() => _error = 'Informe ID e aba para abrir o dashboard');
                    return;
                  }
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => DashboardScreen(spreadsheetId: id, sheetName: sheet),
                  ));
                } : null,
                icon: const Icon(Icons.dashboard),
                label: const Text('Dashboard'),
              ),
              ElevatedButton.icon(
                onPressed: logged ? () {
                  final id = _spreadsheetController.text.trim();
                  final sheet = _sheetNameController.text.trim();
                  if (id.isEmpty || sheet.isEmpty) {
                    setState(() => _error = 'Informe ID e aba para iniciar wizard');
                    return;
                  }
                  VistoriaWizard.instance.reset(spreadsheetId: id, sheetName: sheet);
                  Navigator.pushNamed(context, '/form1');
                } : null,
                icon: const Icon(Icons.playlist_add),
                label: const Text('Wizard Vistoria'),
              ),
            ]),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 16),
            const Text('1. Faça login\n2. Informe o Spreadsheet ID\n3. Abra a listagem para visualizar ou cadastrar novas vistorias.'),
          ],
        ),
      ),
    );
  }
}

class VistoriasPage extends StatefulWidget {
  final String spreadsheetId;
  final String sheetName;
  const VistoriasPage({super.key, required this.spreadsheetId, required this.sheetName});
  @override
  State<VistoriasPage> createState() => _VistoriasPageState();
}

class _VistoriasPageState extends State<VistoriasPage> {
  final _service = SheetsService.instance;
  List<Vistoria> _vistorias = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      // Construímos o range dinamicamente com base no nome da aba configurada.
      final sheet = widget.sheetName.contains(' ') ? "'${widget.sheetName}'" : widget.sheetName;
      final range = '$sheet!A:AI';
      final list = await _service.listVistorias(
        spreadsheetId: widget.spreadsheetId,
        range: range,
      );
      setState(() { _vistorias = list; });
    } catch (e) {
      var msg = e.toString();
      if (msg.contains('Unable to parse range')) {
        try {
          final sheets = await _service.listSheetTitles(widget.spreadsheetId);
          msg += '\nAbas encontradas: ${sheets.isEmpty ? '(nenhuma?)' : sheets.join(', ')}';
          msg += '\nVerifique se a aba esperada chama-se exatamente "${widget.sheetName}".';
          msg += '\nSe o nome tiver espaço/acentos use apóstrofos: ex: \'Vistórias 2025\'!A:AI';
        } catch (_) {}
      }
      setState(() { _error = msg; });
    } finally {
      setState(() { _loading = false; });
    }
  }

  void _openNovo() async {
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => NovaVistoriaPage(
        spreadsheetId: widget.spreadsheetId,
        sheetName: widget.sheetName,
      ),
    ));
    if (saved == true) {
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
  title: Text('Vistorias (${widget.sheetName})'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
          IconButton(onPressed: _openNovo, icon: const Icon(Icons.add)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : _vistorias.isEmpty
                  ? const Center(child: Text('Nenhuma vistoria.'))
                  : ListView.separated(
                      itemCount: _vistorias.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final v = _vistorias[i];
                        return ListTile(
                          title: Text(v.numeroSei),
                          subtitle: Text('${v.statusConstrucao} • ${v.existePendenciaComercial}/${v.pendenciaSanada}'),
                          trailing: Text(v.statusFinal),
                        );
                      },
                    ),
    );
  }
}

class NovaVistoriaPage extends StatefulWidget {
  final String spreadsheetId;
  final String sheetName;
  const NovaVistoriaPage({super.key, required this.spreadsheetId, required this.sheetName});
  @override
  State<NovaVistoriaPage> createState() => _NovaVistoriaPageState();
}

class _NovaVistoriaPageState extends State<NovaVistoriaPage> {
  final _formKey = GlobalKey<FormState>();
  // Controladores obrigatórios
  final _numeroSei = TextEditingController();
  final _empreendedor = TextEditingController();
  final _cpfCnpj = TextEditingController();
  final _statusConstrucao = TextEditingController();
  final _viabAgua = TextEditingController(text: 'sim');
  final _viabEsgoto = TextEditingController(text: 'sim');
  final _dataVisita = TextEditingController();
  final _matricula1 = TextEditingController();
  final _mat1Debito = TextEditingController(text: 'Não');
  final _mat1Valor = TextEditingController(text: '');
  final _coordenada = TextEditingController();
  final _caminhosFotos = TextEditingController();
  final _video = TextEditingController();
  final _lembrete1 = TextEditingController();
  final _lembrete2 = TextEditingController();
  final _suspeitaFraude = TextEditingController(text: 'Não');
  final _existePendencia = TextEditingController(text: 'Não');
  final _pendenciaSanada = TextEditingController(text: 'Não');
  final _statusFinal = TextEditingController(text: 'Rascunho');
  final _observacao1 = TextEditingController();
  final _observacao2 = TextEditingController();
  // opcionais
  final _matricula2 = TextEditingController();
  final _mat2Debito = TextEditingController();
  final _mat2Valor = TextEditingController();
  final _matricula3 = TextEditingController();
  final _mat3Debito = TextEditingController();
  final _mat3Valor = TextEditingController();
  final _matricula4 = TextEditingController();
  final _mat4Debito = TextEditingController();
  final _mat4Valor = TextEditingController();
  final _matricula5 = TextEditingController();
  final _mat5Debito = TextEditingController();
  final _mat5Valor = TextEditingController();
  final _fotosFraude = TextEditingController();

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [
      _numeroSei,_empreendedor,_cpfCnpj,_statusConstrucao,_viabAgua,_viabEsgoto,_dataVisita,_matricula1,_mat1Debito,_mat1Valor,_coordenada,_caminhosFotos,_video,_lembrete1,_lembrete2,_suspeitaFraude,_existePendencia,_pendenciaSanada,_statusFinal,_observacao1,_observacao2,_matricula2,_mat2Debito,_mat2Valor,_matricula3,_mat3Debito,_mat3Valor,_matricula4,_mat4Debito,_mat4Valor,_matricula5,_mat5Debito,_mat5Valor,_fotosFraude]) { c.dispose(); }
    super.dispose();
  }

  String _req(TextEditingController c) => c.text.trim();

  Future<void> _salvar() async {
    setState(() { _error = null; });
    if (!_formKey.currentState!.validate()) return;
    final precisaObs = _existePendencia.text.toLowerCase() == 'sim' && _pendenciaSanada.text.toLowerCase() == 'sim';
    if (precisaObs && _observacao1.text.trim().isEmpty && _observacao2.text.trim().isEmpty) {
      setState(() { _error = 'Observação obrigatória (uma das colunas) quando há pendência sanada.'; });
      return;
    }
    final vistoria = Vistoria(
      numeroSei: _req(_numeroSei),
      empreendedor: _req(_empreendedor),
      cpfCnpj: _req(_cpfCnpj),
      statusConstrucao: _req(_statusConstrucao),
      viabilidadeAgua: _req(_viabAgua),
      viabilidadeEsgoto: _req(_viabEsgoto),
      dataVisita: _req(_dataVisita),
      matricula1: _req(_matricula1),
      matricula1TemDebito: _req(_mat1Debito),
      valorDebitoMatricula1: _req(_mat1Valor),
      coordenada: _req(_coordenada),
      caminhosFotos: _req(_caminhosFotos),
      video: _req(_video),
      lembreteRevisita: _req(_lembrete1),
      lembreteRevisita2: _req(_lembrete2),
      suspeitaFraude: _req(_suspeitaFraude),
      existePendenciaComercial: _req(_existePendencia),
      pendenciaSanada: _req(_pendenciaSanada),
      statusFinal: _req(_statusFinal),
      idVistoria: 'id-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(999)}',
      observacao: _observacao1.text.trim().isEmpty ? null : _observacao1.text.trim(),
      observacao2: _observacao2.text.trim().isEmpty ? null : _observacao2.text.trim(),
      matricula2: _matricula2.text.trim().isEmpty ? null : _matricula2.text.trim(),
      matricula2TemDebito: _mat2Debito.text.trim().isEmpty ? null : _mat2Debito.text.trim(),
      valorDebitoMatricula2: _mat2Valor.text.trim().isEmpty ? null : _mat2Valor.text.trim(),
      matricula3: _matricula3.text.trim().isEmpty ? null : _matricula3.text.trim(),
      matricula3TemDebito: _mat3Debito.text.trim().isEmpty ? null : _mat3Debito.text.trim(),
      valorDebitoMatricula3: _mat3Valor.text.trim().isEmpty ? null : _mat3Valor.text.trim(),
      matricula4: _matricula4.text.trim().isEmpty ? null : _matricula4.text.trim(),
      matricula4TemDebito: _mat4Debito.text.trim().isEmpty ? null : _mat4Debito.text.trim(),
      valorDebitoMatricula4: _mat4Valor.text.trim().isEmpty ? null : _mat4Valor.text.trim(),
      matricula5: _matricula5.text.trim().isEmpty ? null : _matricula5.text.trim(),
      matricula5TemDebito: _mat5Debito.text.trim().isEmpty ? null : _mat5Debito.text.trim(),
      valorDebitoMatricula5: _mat5Valor.text.trim().isEmpty ? null : _mat5Valor.text.trim(),
      fotosFraude: _fotosFraude.text.trim().isEmpty ? null : _fotosFraude.text.trim(),
    );
    setState(() { _saving = true; });
    try {
      await SheetsService.instance.addVistoria(
        spreadsheetId: widget.spreadsheetId,
        sheetName: widget.sheetName,
        vistoria: vistoria,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() { _error = e.toString(); });
    } finally {
      if (mounted) setState(() { _saving = false; });
    }
  }

  Widget _field(String label, TextEditingController c, {bool required = false, int maxLines = 1}) {
    return TextFormField(
      controller: c,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      validator: required ? (v) => (v==null || v.trim().isEmpty) ? 'Obrigatório' : null : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nova Vistoria')),
      body: AbsorbPointer(
        absorbing: _saving,
        child: Stack(
          children: [
            Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text('Campos obrigatórios'),
                  const SizedBox(height: 8),
                  _field('Número do SEI', _numeroSei, required: true),
                  const SizedBox(height: 8),
                  _field('Empreendedor solicitante', _empreendedor, required: true),
                  const SizedBox(height: 8),
                  _field('CPF/CNPJ', _cpfCnpj, required: true),
                  const SizedBox(height: 8),
                  _field('Status da Construção', _statusConstrucao, required: true),
                  const SizedBox(height: 8),
                  Row(children:[
                    Expanded(child: _field('Viabilidade de água', _viabAgua, required: true)),
                    const SizedBox(width: 8),
                    Expanded(child: _field('Viabilidade de esgoto', _viabEsgoto, required: true)),
                  ]),
                  const SizedBox(height: 8),
                  _field('Data da visita (dd/MM/yyyy)', _dataVisita, required: true),
                  const SizedBox(height: 8),
                  Row(children:[
                    Expanded(child: _field('Matricula 1', _matricula1, required: true)),
                    const SizedBox(width: 8),
                    Expanded(child: _field('Matricula 1 -Tem débito?', _mat1Debito, required: true)),
                  ]),
                  const SizedBox(height: 8),
                  _field('Valor do débito matricula 1', _mat1Valor, required: true),
                  const SizedBox(height: 8),
                  _field('Coordenada', _coordenada, required: true),
                  const SizedBox(height: 8),
                  _field('Caminhos das fotos (; separado)', _caminhosFotos, required: true, maxLines: 2),
                  const SizedBox(height: 8),
                  _field('video', _video, required: true),
                  const SizedBox(height: 8),
                  Row(children:[
                    Expanded(child: _field('Lembrete de revisita', _lembrete1, required: true)),
                    const SizedBox(width: 8),
                    Expanded(child: _field('lembrete de revisita', _lembrete2, required: true)),
                  ]),
                  const SizedBox(height: 8),
                  Row(children:[
                    Expanded(child: _field('Suspeita de fraude', _suspeitaFraude, required: true)),
                    const SizedBox(width: 8),
                    Expanded(child: _field('Existe pendência comercial', _existePendencia, required: true)),
                  ]),
                  const SizedBox(height: 8),
                  Row(children:[
                    Expanded(child: _field('Pendecia comercial foi sanada', _pendenciaSanada, required: true)),
                    const SizedBox(width: 8),
                    Expanded(child: _field('Status Final', _statusFinal, required: true)),
                  ]),
                  const SizedBox(height: 8),
                  Row(children:[
                    Expanded(child: _field('Observação (1)', _observacao1)),
                    const SizedBox(width: 8),
                    Expanded(child: _field('Observação (2)', _observacao2)),
                  ]),
                  const SizedBox(height: 16),
                  const Divider(),
                  const Text('Opcionais'),
                  const SizedBox(height: 8),
                  _field('Matricula 2', _matricula2),
                  const SizedBox(height: 8),
                  _field('Matricula 2 -Tem débito?', _mat2Debito),
                  const SizedBox(height: 8),
                  _field('Valor do débito matricula 2', _mat2Valor),
                  const SizedBox(height: 8),
                  _field('Matricula 3', _matricula3),
                  const SizedBox(height: 8),
                  _field('Matricula 3-Tem débito?', _mat3Debito),
                  const SizedBox(height: 8),
                  _field('Valor do débito matricula 3', _mat3Valor),
                  const SizedBox(height: 8),
                  _field('Matricula 4', _matricula4),
                  const SizedBox(height: 8),
                  _field('Matricula 4-Tem débito?', _mat4Debito),
                  const SizedBox(height: 8),
                  _field('Valor do débito matricula 4', _mat4Valor),
                  const SizedBox(height: 8),
                  _field('Matricula 5', _matricula5),
                  const SizedBox(height: 8),
                  _field('Matricula 5 -Tem débito?', _mat5Debito),
                  const SizedBox(height: 8),
                  _field('Valor do débito matricula 5', _mat5Valor),
                  const SizedBox(height: 8),
                  _field('Fotos da fraude (:) separado', _fotosFraude, maxLines: 2),
                  const SizedBox(height: 16),
                  if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _saving ? null : _salvar,
                    icon: const Icon(Icons.save),
                    label: Text(_saving ? 'Salvando...' : 'Salvar'),
                  ),
                ],
              ),
            ),
            if (_saving)
              const Center(child: CircularProgressIndicator()),
          ],
        ),
      ),
    );
  }
}
