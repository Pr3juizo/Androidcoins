import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../dados.dart';
import '../models/gasto.dart';

class _MoedaPtBrInputFormatter extends TextInputFormatter {
  final NumberFormat _fmt = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
  );

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return const TextEditingValue(text: '');

    final cents = int.parse(digitsOnly);
    final value = cents / 100.0;
    final newText = _fmt.format(value);

    return TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newText.length),
    );
  }
}

class CadastrarGasto extends StatefulWidget {
  final void Function(Gasto gasto, DateTime data) onSalvar;

  const CadastrarGasto({super.key, required this.onSalvar});

  @override
  State<CadastrarGasto> createState() => _CadastrarGastoState();
}

class _CadastrarGastoState extends State<CadastrarGasto> {
  final _fmtMoeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
  final _fmtData = DateFormat('dd/MM/yyyy');

  bool _mesAnoIguais(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  List<MapEntry<int, Gasto>> _lancamentosDoMesAtualOrdenados() {
    final agora = DateTime.now();
    final entries = <MapEntry<int, Gasto>>[];

    for (var i = 0; i < listaDeGastos.length; i++) {
      final g = listaDeGastos[i];
      if (_mesAnoIguais(g.data, agora)) entries.add(MapEntry(i, g));
    }

    entries.sort((a, b) => b.value.data.compareTo(a.value.data));
    return entries;
  }

  Map<String, double> _resumoDoMesAtual() {
    final agora = DateTime.now();
    double entradas = 0.0;
    double gastos = 0.0;

    for (final g in listaDeGastos) {
      if (!_mesAnoIguais(g.data, agora)) continue;

      final tipo = (g.tipo ?? '').toString().trim().toLowerCase();
      if (tipo == 'entrada') {
        entradas += g.valor;
      } else {
        gastos += g.valor;
      }
    }

    return {'entradas': entradas, 'gastos': gastos, 'saldo': entradas - gastos};
  }

  Future<void> _excluirLancamento(int index) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirmar exclusão'),
        content: const Text('Deseja realmente excluir este lançamento?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmado != true) return;
    if (!mounted) return;

    setState(() => listaDeGastos.removeAt(index));
    await salvarGastos();

    // ✅ atualiza o Dashboard
    notificarGastosAtualizados();
  }

  Future<Gasto?> _abrirFormulario({Gasto? existente}) async {
    return Navigator.of(context).push<Gasto?>(
      MaterialPageRoute(
        builder: (_) => _LancamentoFormPage(
          existente: existente,
          categoriasRef: categorias,
        ),
      ),
    );
  }

  Future<void> _inserir() async {
    final novo = await _abrirFormulario();
    if (novo == null) return;

    if (!mounted) return;
    setState(() => listaDeGastos.add(novo));
    await salvarGastos();

    // ✅ atualiza o Dashboard
    notificarGastosAtualizados();
  }

  Future<void> _editar(int indexOriginal, Gasto atual) async {
    final editado = await _abrirFormulario(existente: atual);
    if (editado == null) return;

    if (!mounted) return;
    setState(() => listaDeGastos[indexOriginal] = editado);
    await salvarGastos();

    // ✅ atualiza o Dashboard
    notificarGastosAtualizados();
  }

  @override
  Widget build(BuildContext context) {
    final mesAtual = _lancamentosDoMesAtualOrdenados();
    final resumo = _resumoDoMesAtual();

    final entradasMes = resumo['entradas'] ?? 0.0;
    final gastosMes = resumo['gastos'] ?? 0.0;
    final saldoMes = resumo['saldo'] ?? 0.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Cadastro')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Colors.green, width: 2),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: _ResumoBox(
                        titulo: 'Entradas',
                        valor: _fmtMoeda.format(entradasMes),
                        corValor: Colors.green,
                      ),
                    ),
                    Expanded(
                      child: _ResumoBox(
                        titulo: 'Gastos',
                        valor: _fmtMoeda.format(gastosMes),
                        corValor: Colors.red,
                      ),
                    ),
                    Expanded(
                      child: _ResumoBox(
                        titulo: 'Saldo',
                        valor: _fmtMoeda.format(saldoMes),
                        corValor: saldoMes >= 0 ? Colors.green : Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: mesAtual.isEmpty
                  ? const Center(child: Text('Nenhum lançamento no mês atual.'))
                  : ListView.separated(
                      itemCount: mesAtual.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final indexOriginal = mesAtual[i].key;
                        final g = mesAtual[i].value;

                        final tipo = (g.tipo ?? '')
                            .toString()
                            .trim()
                            .toLowerCase();
                        final isEntrada = tipo == 'entrada';
                        final cor = isEntrada ? Colors.green : Colors.red;
                        final tipoTxt = isEntrada ? 'Entrada' : 'Gasto';

                        return ListTile(
                          onTap: () => _editar(indexOriginal, g),
                          title: Text(
                            g.descricao,
                            style: const TextStyle(color: Colors.black),
                          ),
                          subtitle: Text(
                            '${g.categoria} • ${_fmtData.format(g.data)} • $tipoTxt',
                            style: const TextStyle(color: Colors.black54),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _fmtMoeda.format(g.valor),
                                style: TextStyle(
                                  color: cor,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Editar',
                                icon: const Icon(
                                  Icons.edit,
                                  color: Colors.green,
                                ),
                                onPressed: () => _editar(indexOriginal, g),
                              ),
                              IconButton(
                                tooltip: 'Excluir',
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                onPressed: () =>
                                    _excluirLancamento(indexOriginal),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _inserir,
                  icon: const Icon(Icons.add),
                  label: const Text('Inserir'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResumoBox extends StatelessWidget {
  final String titulo;
  final String valor;
  final Color corValor;

  const _ResumoBox({
    required this.titulo,
    required this.valor,
    required this.corValor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            valor,
            style: TextStyle(color: corValor, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _CategoriasResult {
  final List<String> categorias;
  const _CategoriasResult(this.categorias);
}

class _LancamentoFormPage extends StatefulWidget {
  final Gasto? existente;
  final List<String> categoriasRef;

  const _LancamentoFormPage({
    required this.existente,
    required this.categoriasRef,
  });

  @override
  State<_LancamentoFormPage> createState() => _LancamentoFormPageState();
}

class _LancamentoFormPageState extends State<_LancamentoFormPage> {
  final _formKey = GlobalKey<FormState>();

  final _fmtData = DateFormat('dd/MM/yyyy');
  final _moedaFormatter = _MoedaPtBrInputFormatter();

  late final TextEditingController _descCtrl;
  late final TextEditingController _valorCtrl;
  late final TextEditingController _dataCtrl;

  late List<String> _categoriasLocal;

  String? _categoria;
  bool _entrada = false;
  DateTime? _data;

  static const String _categoriaEntrada = 'Entrada';

  List<String> get _categoriasParaDropdown {
    if (_entrada) return _categoriasLocal;
    return _categoriasLocal.where((c) => c != _categoriaEntrada).toList();
  }

  InputDecoration _decoracao(String label, {Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.black87),
      filled: true,
      fillColor: Colors.white,
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.green, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.green, width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.green, width: 3),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.red, width: 2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.red, width: 3),
      ),
    );
  }

  double? _parseValorMoeda(String texto) {
    final digitsOnly = texto.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return null;
    final cents = int.tryParse(digitsOnly);
    if (cents == null) return null;
    return cents / 100.0;
  }

  void _aplicarRegraCategoriaEntrada({required bool entrada}) {
    if (entrada) {
      _categoria = _categoriaEntrada;
      if (!_categoriasLocal.contains(_categoriaEntrada)) {
        _categoriasLocal = [_categoriaEntrada, ..._categoriasLocal];
      }
      return;
    }

    final disponiveis = _categoriasLocal
        .where((c) => c != _categoriaEntrada)
        .toList();

    if (_categoria == _categoriaEntrada ||
        _categoria == null ||
        !disponiveis.contains(_categoria)) {
      _categoria = disponiveis.isNotEmpty ? disponiveis.first : null;
    }
  }

  @override
  void initState() {
    super.initState();
    final e = widget.existente;

    _categoriasLocal = List<String>.from(widget.categoriasRef);

    _descCtrl = TextEditingController(text: e?.descricao ?? '');
    _valorCtrl = TextEditingController(text: '');
    _dataCtrl = TextEditingController(
      text: e == null ? '' : _fmtData.format(e.data),
    );

    if (e != null) {
      final fmtMoeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
      _valorCtrl.text = fmtMoeda.format(e.valor);
    }

    _categoria =
        e?.categoria ??
        (_categoriasLocal.isNotEmpty ? _categoriasLocal.first : null);

    final tipo = (e?.tipo ?? 'gasto').toString().trim().toLowerCase();
    _entrada = tipo == 'entrada';
    _data = e?.data;

    _aplicarRegraCategoriaEntrada(entrada: _entrada);
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _valorCtrl.dispose();
    _dataCtrl.dispose();
    super.dispose();
  }

  Future<void> _selecionarData() async {
    final agora = DateTime.now();
    final hoje = DateTime(agora.year, agora.month, agora.day);

    final escolhida = await showDatePicker(
      context: context,
      initialDate: _data ?? hoje,
      firstDate: DateTime(2000),
      lastDate: hoje,
      helpText: 'Selecionar data',
    );

    if (escolhida == null) return;

    setState(() {
      _data = escolhida;
      _dataCtrl.text = _fmtData.format(escolhida);
    });
  }

  Future<void> _abrirCategorias() async {
    FocusScope.of(context).unfocus();

    final result = await Navigator.of(context).push<_CategoriasResult?>(
      MaterialPageRoute(
        builder: (_) => _CategoriasPage(categoriasIniciais: _categoriasLocal),
      ),
    );

    if (result == null) return;
    if (!mounted) return;

    setState(() {
      _categoriasLocal = List<String>.from(result.categorias);
      _aplicarRegraCategoriaEntrada(entrada: _entrada);
    });

    widget.categoriasRef
      ..clear()
      ..addAll(_categoriasLocal);
  }

  void _salvar() {
    final ok = _formKey.currentState?.validate() ?? false;
    if (!ok) return;

    final valor = _parseValorMoeda(_valorCtrl.text);
    if (valor == null || valor <= 0) return;
    if (_data == null || _categoria == null) return;

    final agora = DateTime.now();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final dataEscolhida = DateTime(_data!.year, _data!.month, _data!.day);
    if (dataEscolhida.isAfter(hoje)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não é permitido inserir lançamentos em datas futuras.',
          ),
        ),
      );
      return;
    }

    final novo = Gasto(
      categoria: _categoria!,
      descricao: _descCtrl.text.trim(),
      valor: valor,
      data: _data!,
      tipo: _entrada ? 'entrada' : 'gasto',
    );

    FocusScope.of(context).unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context, novo);
    });
  }

  @override
  Widget build(BuildContext context) {
    final titulo = widget.existente == null
        ? 'Inserir lançamento'
        : 'Editar lançamento';

    final categoriaHabilitada = !_entrada;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        title: Text(titulo),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancelar',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Card(
            color: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: Colors.green, width: 2),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Tipo',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Row(
                          children: [
                            Text(
                              'Gasto',
                              style: TextStyle(
                                color: _entrada ? Colors.grey : Colors.red,
                              ),
                            ),
                            Switch(
                              value: _entrada,
                              activeColor: Colors.green,
                              onChanged: (v) {
                                setState(() {
                                  _entrada = v;
                                  _aplicarRegraCategoriaEntrada(entrada: v);
                                });
                              },
                            ),
                            Text(
                              'Entrada',
                              style: TextStyle(
                                color: _entrada ? Colors.green : Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _descCtrl,
                      style: const TextStyle(color: Colors.black),
                      decoration: _decoracao('Descrição'),
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? 'Obrigatório' : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: IgnorePointer(
                            ignoring: !categoriaHabilitada,
                            child: Opacity(
                              opacity: categoriaHabilitada ? 1.0 : 0.55,
                              child: DropdownButtonFormField<String>(
                                key: ValueKey(
                                  '${_categoriasLocal.length}-${_entrada ? 'E' : 'G'}',
                                ),
                                value: _categoria,
                                decoration: _decoracao('Categoria'),
                                dropdownColor: Colors.white,
                                style: const TextStyle(color: Colors.black),
                                items: _categoriasParaDropdown
                                    .map(
                                      (c) => DropdownMenuItem(
                                        value: c,
                                        child: Text(c),
                                      ),
                                    )
                                    .toList(),
                                onChanged: categoriaHabilitada
                                    ? (v) => setState(() => _categoria = v)
                                    : null,
                                validator: (v) =>
                                    v == null ? 'Obrigatório' : null,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        IgnorePointer(
                          ignoring: !categoriaHabilitada,
                          child: Opacity(
                            opacity: categoriaHabilitada ? 1.0 : 0.40,
                            child: IconButton(
                              tooltip: 'Gerenciar categorias',
                              icon: const Icon(Icons.edit, color: Colors.green),
                              onPressed: categoriaHabilitada
                                  ? _abrirCategorias
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _dataCtrl,
                            readOnly: true,
                            style: const TextStyle(color: Colors.black),
                            onTap: _selecionarData,
                            decoration: _decoracao(
                              'Data',
                              suffix: const Icon(
                                Icons.calendar_today,
                                color: Colors.grey,
                              ),
                            ),
                            validator: (_) =>
                                _data == null ? 'Obrigatório' : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _valorCtrl,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: Colors.black),
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              _moedaFormatter,
                            ],
                            decoration: _decoracao('Valor'),
                            validator: (v) {
                              final valor = _parseValorMoeda(v ?? '');
                              if (valor == null || valor <= 0) {
                                return 'Obrigatório';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _salvar,
                        icon: const Icon(Icons.save),
                        label: const Text('Salvar'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoriasPage extends StatefulWidget {
  final List<String> categoriasIniciais;

  const _CategoriasPage({required this.categoriasIniciais});

  @override
  State<_CategoriasPage> createState() => _CategoriasPageState();
}

class _CategoriasPageState extends State<_CategoriasPage> {
  late List<String> _cats;
  final _novoCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cats = List<String>.from(widget.categoriasIniciais);
  }

  @override
  void dispose() {
    _novoCtrl.dispose();
    super.dispose();
  }

  void _add() {
    final txt = _novoCtrl.text.trim();
    if (txt.isEmpty) return;
    if (_cats.contains(txt)) return;

    setState(() {
      _cats.add(txt);
    });
    _novoCtrl.clear();
  }

  void _remover(String c) {
    if (_cats.length <= 1) return;
    setState(() {
      _cats.remove(c);
    });
  }

  void _confirmar() {
    FocusScope.of(context).unfocus();
    Navigator.pop(context, _CategoriasResult(_cats));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Categorias'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Card(
            color: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: Colors.green, width: 2),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _cats.length,
                    itemBuilder: (_, i) {
                      final c = _cats[i];

                      return ListTile(
                        title: Text(
                          c,
                          style: const TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _remover(c),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _novoCtrl,
                    style: const TextStyle(color: Colors.black),
                    decoration: const InputDecoration(
                      labelText: 'Nova categoria',
                      labelStyle: TextStyle(color: Colors.black87),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _add,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text('Adicionar'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _confirmar,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.green,
                        side: const BorderSide(color: Colors.green, width: 2),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text('Salvar e voltar'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
