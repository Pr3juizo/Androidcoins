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

class Historico extends StatefulWidget {
  final Function(int) onExcluir;

  const Historico({super.key, required this.onExcluir});

  @override
  State<Historico> createState() => _HistoricoState();
}

class _HistoricoState extends State<Historico> {
  final fmtMoeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
  final fmtData = DateFormat('dd/MM/yyyy');

  // ======= FILTROS =======
  DateTime? _dataInicio;
  DateTime? _dataFim;
  String _tipoFiltro = 'todos'; // 'todos' | 'entrada' | 'gasto'
  String? _categoriaFiltro; // null = todas

  String _mesAnoLabel(DateTime d) => DateFormat('MMMM yyyy', 'pt_BR').format(d);

  DateTime _inicioDoDia(DateTime d) => DateTime(d.year, d.month, d.day);
  DateTime _fimDoDia(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59, 999);

  bool _passaFiltro(Gasto g) {
    // 1) NÃO mostrar mês atual
    final agora = DateTime.now();
    if (g.data.year == agora.year && g.data.month == agora.month) {
      return false;
    }

    // 2) aplicar filtros normais
    final tipo = g.tipo.toString().trim().toLowerCase();

    if (_tipoFiltro != 'todos' && tipo != _tipoFiltro) return false;

    if (_categoriaFiltro != null && _categoriaFiltro!.isNotEmpty) {
      if (g.categoria != _categoriaFiltro) return false;
    }

    if (_dataInicio != null) {
      final ini = _inicioDoDia(_dataInicio!);
      if (g.data.isBefore(ini)) return false;
    }

    if (_dataFim != null) {
      final fim = _fimDoDia(_dataFim!);
      if (g.data.isAfter(fim)) return false;
    }

    return true;
  }

  List<MapEntry<int, Gasto>> _filtradosOrdenadosDesc() {
    final list = <MapEntry<int, Gasto>>[];
    for (var i = 0; i < listaDeGastos.length; i++) {
      final g = listaDeGastos[i];
      if (_passaFiltro(g)) list.add(MapEntry(i, g));
    }
    list.sort((a, b) => b.value.data.compareTo(a.value.data));
    return list;
  }

  Map<String, double> _resumoDaLista(Iterable<Gasto> gastos) {
    double entradas = 0.0;
    double gastosTotal = 0.0;

    for (final g in gastos) {
      final tipo = g.tipo.toString().trim().toLowerCase();
      if (tipo == 'entrada') {
        entradas += g.valor;
      } else {
        gastosTotal += g.valor;
      }
    }

    return {
      'entradas': entradas,
      'gastos': gastosTotal,
      'saldo': entradas - gastosTotal,
    };
  }

  Future<DateTime?> _selecionarData(
    DateTime? inicial, {
    required String titulo,
  }) async {
    final hoje = DateTime.now();
    final escolhida = await showDatePicker(
      context: context,
      initialDate: inicial ?? hoje,
      firstDate: DateTime(2000),
      lastDate: DateTime(hoje.year + 5, 12, 31),
      helpText: titulo,
    );
    return escolhida;
  }

  void _limparFiltros() {
    setState(() {
      _dataInicio = null;
      _dataFim = null;
      _tipoFiltro = 'todos';
      _categoriaFiltro = null;
    });
  }

  void _abrirFiltro() {
    DateTime? dataInicioTmp = _dataInicio;
    DateTime? dataFimTmp = _dataFim;
    String tipoTmp = _tipoFiltro;
    String? categoriaTmp = _categoriaFiltro;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            final categoriasOpcoes = <String>['Todas', ...categorias];

            bool dataInvalida = false;
            if (dataInicioTmp != null && dataFimTmp != null) {
              dataInvalida = dataInicioTmp!.isAfter(dataFimTmp!);
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Filtros',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: _FiltroCampo(
                          titulo: 'Data inicial',
                          valor: dataInicioTmp == null
                              ? '—'
                              : fmtData.format(dataInicioTmp!),
                          icone: Icons.calendar_today,
                          onTap: () async {
                            final d = await _selecionarData(
                              dataInicioTmp,
                              titulo: 'Selecionar data inicial',
                            );
                            if (d == null) return;
                            setLocal(() => dataInicioTmp = d);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _FiltroCampo(
                          titulo: 'Data final',
                          valor: dataFimTmp == null
                              ? '—'
                              : fmtData.format(dataFimTmp!),
                          icone: Icons.calendar_today,
                          onTap: () async {
                            final d = await _selecionarData(
                              dataFimTmp,
                              titulo: 'Selecionar data final',
                            );
                            if (d == null) return;
                            setLocal(() => dataFimTmp = d);
                          },
                        ),
                      ),
                    ],
                  ),

                  if (dataInvalida) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'A data final não pode ser menor que a inicial.',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],

                  const SizedBox(height: 12),

                  DropdownButtonFormField<String>(
                    value: tipoTmp,
                    decoration: _decoracaoFiltro('Tipo'),
                    dropdownColor: Colors.white,
                    items: const [
                      DropdownMenuItem(value: 'todos', child: Text('Todos')),
                      DropdownMenuItem(
                        value: 'entrada',
                        child: Text('Entradas'),
                      ),
                      DropdownMenuItem(value: 'gasto', child: Text('Saídas')),
                    ],
                    onChanged: (v) => setLocal(() => tipoTmp = v ?? 'todos'),
                  ),

                  const SizedBox(height: 12),

                  DropdownButtonFormField<String>(
                    value: (categoriaTmp == null || categoriaTmp!.isEmpty)
                        ? 'Todas'
                        : categoriaTmp!,
                    decoration: _decoracaoFiltro('Categoria'),
                    dropdownColor: Colors.white,
                    items: categoriasOpcoes
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      setLocal(() {
                        if (v == null || v == 'Todas') {
                          categoriaTmp = null;
                        } else {
                          categoriaTmp = v;
                        }
                      });
                    },
                  ),

                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            setLocal(() {
                              dataInicioTmp = null;
                              dataFimTmp = null;
                              tipoTmp = 'todos';
                              categoriaTmp = null;
                            });
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.green,
                            side: const BorderSide(
                              color: Colors.green,
                              width: 2,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text('Limpar'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: dataInvalida
                              ? null
                              : () {
                                  setState(() {
                                    _dataInicio = dataInicioTmp;
                                    _dataFim = dataFimTmp;
                                    _tipoFiltro = tipoTmp;
                                    _categoriaFiltro = categoriaTmp;
                                  });
                                  Navigator.pop(context);
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text('Aplicar'),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ======= EDIÇÃO/EXCLUSÃO =======
  Future<void> _editarLancamento(int indexOriginal) async {
    final atual = listaDeGastos[indexOriginal];

    final editado = await Navigator.of(context).push<Gasto?>(
      MaterialPageRoute(
        builder: (_) => _EditarLancamentoPage(existente: atual),
      ),
    );

    if (editado == null) return;
    if (!mounted) return;

    setState(() {
      listaDeGastos[indexOriginal] = editado;
    });
    await salvarGastos();
  }

  Future<void> _confirmarExcluir(int indexOriginal) async {
    final confirmar = await showDialog<bool>(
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

    if (confirmar == true) {
      widget.onExcluir(indexOriginal);
      if (!mounted) return;
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (listaDeGastos.isEmpty) {
      return const Center(
        child: Text(
          'Nenhum lançamento cadastrado.',
          style: TextStyle(color: Colors.black54),
        ),
      );
    }

    final itens = _filtradosOrdenadosDesc();
    final resumo = _resumoDaLista(itens.map((e) => e.value));

    final entradas = resumo['entradas'] ?? 0.0;
    final gastos = resumo['gastos'] ?? 0.0;
    final saldo = resumo['saldo'] ?? 0.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Histórico')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            SafeArea(
              bottom: false,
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
                              valor: fmtMoeda.format(entradas),
                              corValor: Colors.green,
                            ),
                          ),
                          Expanded(
                            child: _ResumoBox(
                              titulo: 'Saídas',
                              valor: fmtMoeda.format(gastos),
                              corValor: Colors.red,
                            ),
                          ),
                          Expanded(
                            child: _ResumoBox(
                              titulo: 'Saldo',
                              valor: fmtMoeda.format(saldo),
                              corValor: saldo >= 0 ? Colors.green : Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _abrirFiltro,
                      icon: const Icon(Icons.filter_list),
                      label: Text(
                        _temFiltroAtivo() ? 'Filtrar (ativo)' : 'Filtrar',
                      ),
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
                  if (_temFiltroAtivo()) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _limparFiltros,
                        child: const Text(
                          'Limpar filtros',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            Expanded(
              child: itens.isEmpty
                  ? const Center(
                      child: Text('Nenhum lançamento com esses filtros.'),
                    )
                  : ListView.builder(
                      itemCount: itens.length,
                      itemBuilder: (context, i) {
                        final indexOriginal = itens[i].key;
                        final g = itens[i].value;

                        final tipo = g.tipo.toString().trim().toLowerCase();
                        final isEntrada = tipo == 'entrada';
                        final cor = isEntrada ? Colors.green : Colors.red;
                        final tipoTxt = isEntrada ? 'Entrada' : 'Gasto';

                        final atualMes = DateTime(g.data.year, g.data.month);
                        final DateTime? mesAnterior = i == 0
                            ? null
                            : DateTime(
                                itens[i - 1].value.data.year,
                                itens[i - 1].value.data.month,
                              );

                        final precisaCabecalho =
                            mesAnterior == null || atualMes != mesAnterior;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (precisaCabecalho) ...[
                              Padding(
                                padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
                                child: Text(
                                  _mesAnoLabel(g.data).toUpperCase(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ],
                            ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              onTap: () => _editarLancamento(indexOriginal),
                              title: Text(
                                g.descricao,
                                style: const TextStyle(color: Colors.black),
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                '${g.categoria} • ${fmtData.format(g.data)} • $tipoTxt',
                                style: const TextStyle(color: Colors.black54),
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    fmtMoeda.format(g.valor),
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
                                    onPressed: () =>
                                        _editarLancamento(indexOriginal),
                                  ),
                                  IconButton(
                                    tooltip: 'Excluir',
                                    icon: const Icon(
                                      Icons.delete,
                                      color: Colors.red,
                                    ),
                                    onPressed: () =>
                                        _confirmarExcluir(indexOriginal),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 1),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  bool _temFiltroAtivo() {
    return _dataInicio != null ||
        _dataFim != null ||
        _tipoFiltro != 'todos' ||
        _categoriaFiltro != null;
  }
}

InputDecoration _decoracaoFiltro(String label) {
  return InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: Colors.black87),
    filled: true,
    fillColor: Colors.white,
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
  );
}

class _FiltroCampo extends StatelessWidget {
  final String titulo;
  final String valor;
  final IconData icone;
  final VoidCallback onTap;

  const _FiltroCampo({
    required this.titulo,
    required this.valor,
    required this.icone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: InputDecorator(
        decoration: _decoracaoFiltro(titulo),
        child: Row(
          children: [
            Expanded(
              child: Text(
                valor,
                style: const TextStyle(
                  color: Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(icone, color: Colors.grey),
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

class _EditarLancamentoPage extends StatefulWidget {
  final Gasto existente;

  const _EditarLancamentoPage({required this.existente});

  @override
  State<_EditarLancamentoPage> createState() => _EditarLancamentoPageState();
}

class _EditarLancamentoPageState extends State<_EditarLancamentoPage> {
  final _formKey = GlobalKey<FormState>();

  final _fmtData = DateFormat('dd/MM/yyyy');
  final _moedaFormatter = _MoedaPtBrInputFormatter();

  late final TextEditingController _descCtrl;
  late final TextEditingController _valorCtrl;
  late final TextEditingController _dataCtrl;

  String? _categoria;
  bool _entrada = false;
  DateTime? _data;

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

  @override
  void initState() {
    super.initState();

    final e = widget.existente;

    _descCtrl = TextEditingController(text: e.descricao);

    final fmtMoeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    _valorCtrl = TextEditingController(text: fmtMoeda.format(e.valor));

    _data = e.data;
    _dataCtrl = TextEditingController(text: _fmtData.format(e.data));

    _categoria = e.categoria;
    final tipo = e.tipo.toString().trim().toLowerCase();
    _entrada = tipo == 'entrada';
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _valorCtrl.dispose();
    _dataCtrl.dispose();
    super.dispose();
  }

  Future<void> _selecionarData() async {
    final hoje = DateTime.now();
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _data ?? hoje,
      firstDate: DateTime(2000),
      lastDate: DateTime(hoje.year + 5, 12, 31),
      helpText: 'Selecionar data',
    );

    if (escolhida == null) return;

    setState(() {
      _data = escolhida;
      _dataCtrl.text = _fmtData.format(escolhida);
    });
  }

  void _salvar() {
    final ok = _formKey.currentState?.validate() ?? false;
    if (!ok) return;

    final valor = _parseValorMoeda(_valorCtrl.text);
    if (valor == null || valor <= 0) return;
    if (_data == null || _categoria == null) return;

    final editado = Gasto(
      categoria: _categoria!,
      descricao: _descCtrl.text.trim(),
      valor: valor,
      data: _data!,
      tipo: _entrada ? 'entrada' : 'gasto',
    );

    FocusScope.of(context).unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context, editado);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(title: const Text('Editar lançamento')),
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
                              onChanged: (v) => setState(() => _entrada = v),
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
                    DropdownButtonFormField<String>(
                      value: _categoria,
                      decoration: _decoracao('Categoria'),
                      dropdownColor: Colors.white,
                      style: const TextStyle(color: Colors.black),
                      items: categorias
                          .map(
                            (c) => DropdownMenuItem(value: c, child: Text(c)),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _categoria = v),
                      validator: (v) => v == null ? 'Obrigatório' : null,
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
                              if (valor == null || valor <= 0)
                                return 'Obrigatório';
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
                        label: const Text('Salvar alterações'),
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
