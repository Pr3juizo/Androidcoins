import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../dados.dart';
import '../models/gasto.dart';

class Comparacao extends StatefulWidget {
  const Comparacao({super.key});

  @override
  State<Comparacao> createState() => _ComparacaoState();
}

class _ComparacaoState extends State<Comparacao> {
  DateTime _mesA = _inicioMes(DateTime.now());
  DateTime _mesB = _inicioMes(
    DateTime(DateTime.now().year, DateTime.now().month - 1),
  );

  static DateTime _inicioMes(DateTime d) => DateTime(d.year, d.month);

  bool _mesAnoIguais(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  bool _isEntrada(Gasto g) =>
      g.tipo.toString().trim().toLowerCase() == 'entrada';

  Color _corValor(double v) {
    if (v > 0) return Colors.green;
    if (v < 0) return Colors.red;
    return Colors.black87;
  }

  Map<String, double> _resumoDoMes(DateTime ref) {
    double entradas = 0;
    double saidas = 0;

    for (final g in listaDeGastos) {
      if (!_mesAnoIguais(g.data, ref)) continue;
      if (_isEntrada(g)) {
        entradas += g.valor;
      } else {
        saidas += g.valor; // SEMPRE positivo
      }
    }

    return {
      'entradas': entradas,
      'saidas': saidas,
      'saldo': entradas - saidas, // ✅ correto
    };
  }

  Map<String, double> _saidasPorCategoria(DateTime ref) {
    final Map<String, double> map = {};
    for (final g in listaDeGastos) {
      if (!_mesAnoIguais(g.data, ref)) continue;
      if (_isEntrada(g)) continue;

      map[g.categoria] = (map[g.categoria] ?? 0) + g.valor;
    }
    return map;
  }

  void _abrirFiltroMes() {
    DateTime tmpA = _mesA;
    DateTime tmpB = _mesB;

    final anos =
        listaDeGastos.isEmpty
              ? [DateTime.now().year]
              : listaDeGastos.map((g) => g.data.year).toSet().toList()
          ..sort();

    const meses = [
      'Janeiro',
      'Fevereiro',
      'Março',
      'Abril',
      'Maio',
      'Junho',
      'Julho',
      'Agosto',
      'Setembro',
      'Outubro',
      'Novembro',
      'Dezembro',
    ];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Escolher períodos',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _blocoPeriodo(
                    'Período A',
                    tmpA,
                    anos,
                    meses,
                    (d) => setLocal(() => tmpA = d),
                  ),
                  const SizedBox(height: 12),
                  _blocoPeriodo(
                    'Período B',
                    tmpB,
                    anos,
                    meses,
                    (d) => setLocal(() => tmpB = d),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setLocal(() {
                            tmpA = _inicioMes(DateTime.now());
                            tmpB = _inicioMes(
                              DateTime(
                                DateTime.now().year,
                                DateTime.now().month - 1,
                              ),
                            );
                          }),
                          child: const Text('Padrão'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _mesA = tmpA;
                              _mesB = tmpB;
                            });
                            Navigator.pop(context);
                          },
                          child: const Text('Aplicar'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _blocoPeriodo(
    String titulo,
    DateTime ref,
    List<int> anos,
    List<String> meses,
    Function(DateTime) onChange,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                value: ref.month,
                items: List.generate(
                  12,
                  (i) => DropdownMenuItem(value: i + 1, child: Text(meses[i])),
                ),
                onChanged: (v) => onChange(DateTime(ref.year, v!)),
                dropdownColor: Colors.white,
                decoration: InputDecoration(
                  labelText: 'Mês',
                  filled: true,
                  fillColor: Colors.white,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Colors.green,
                      width: 1.2,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.green, width: 2),
                  ),
                  labelStyle: const TextStyle(color: Colors.black87),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<int>(
                value: ref.year,
                items: anos
                    .map(
                      (a) =>
                          DropdownMenuItem(value: a, child: Text(a.toString())),
                    )
                    .toList(),
                onChanged: (v) => onChange(DateTime(v!, ref.month)),
                dropdownColor: Colors.white,
                decoration: InputDecoration(
                  labelText: 'Ano',
                  filled: true,
                  fillColor: Colors.white,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Colors.green,
                      width: 1.2,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.green, width: 2),
                  ),
                  labelStyle: const TextStyle(color: Colors.black87),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final fmtMoeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final fmtMes = DateFormat('MMMM/yyyy', 'pt_BR');

    if (listaDeGastos.isEmpty) {
      return const Scaffold(
        body: Center(child: Text('Nenhum lançamento cadastrado')),
      );
    }

    final a = _resumoDoMes(_mesA);
    final b = _resumoDoMes(_mesB);

    final entradasA = a['entradas']!;
    final saidasA = a['saidas']!;
    final saldoA = a['saldo']!;

    final entradasB = b['entradas']!;
    final saidasB = b['saidas']!;
    final saldoB = b['saldo']!;

    final diffEntradas = entradasA - entradasB;
    final diffSaidas = -(saidasA - saidasB); // ✅ correção crítica
    final diffSaldo = saldoA - saldoB.abs(); // ✅ conforme solicitado

    // ✅ Saídas por categoria agora para os dois meses
    final saidasCatA = _saidasPorCategoria(_mesA);
    final saidasCatB = _saidasPorCategoria(_mesB);

    final categorias = <String>{...saidasCatA.keys, ...saidasCatB.keys}.toList()
      ..sort(
        (a, b) => ((saidasCatA[b] ?? 0) + (saidasCatB[b] ?? 0)).compareTo(
          (saidasCatA[a] ?? 0) + (saidasCatB[a] ?? 0),
        ),
      );

    return Scaffold(
      appBar: AppBar(title: const Text('Comparação')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              color: Colors.white, // ✅ fundo branco
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Colors.green, width: 2),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Resumo (${fmtMes.format(_mesA)} x ${fmtMes.format(_mesB)})',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),
                    _linha(
                      'Entradas',
                      entradasA,
                      entradasB,
                      diffEntradas,
                      fmtMoeda,
                    ),
                    _linha('Saídas', -saidasA, -saidasB, diffSaidas, fmtMoeda),
                    _linha('Saldo', saldoA, saldoB, diffSaldo, fmtMoeda),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _abrirFiltroMes,
              icon: const Icon(Icons.date_range),
              label: const Text('Escolher meses'),
            ),
            const SizedBox(height: 12),

            // ✅ Lista por categoria agora mostra A e B
            Expanded(
              child: categorias.isEmpty
                  ? const Center(child: Text('Nenhuma saída no período'))
                  : ListView.builder(
                      itemCount: categorias.length,
                      itemBuilder: (_, i) {
                        final nome = categorias[i];
                        final valorA = saidasCatA[nome] ?? 0;
                        final valorB = saidasCatB[nome] ?? 0;

                        return ListTile(
                          title: Text(nome),
                          trailing: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${fmtMes.format(_mesA)}: ${fmtMoeda.format(-valorA)}',
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${fmtMes.format(_mesB)}: ${fmtMoeda.format(-valorB)}',
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _linha(
    String titulo,
    double a,
    double b,
    double diff,
    NumberFormat fmt,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700)),
          Text(
            '${fmt.format(a)}  →  ${fmt.format(b)}',
            style: const TextStyle(color: Colors.black54),
          ),
          Text(
            'Diferença: ${fmt.format(diff)}',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: _corValor(diff),
            ),
          ),
        ],
      ),
    );
  }
}
