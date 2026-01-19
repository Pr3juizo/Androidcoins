// lib/pages/tela_inicial.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../dados.dart';
import '../models/gasto.dart';

class TelaInicial extends StatefulWidget {
  const TelaInicial({super.key});

  @override
  State<TelaInicial> createState() => _TelaInicialState();
}

class _TelaInicialState extends State<TelaInicial> {
  bool _mesAnoIguais(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  bool _mesmoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _isEntrada(Gasto g) =>
      (g.tipo ?? '').toString().trim().toLowerCase() == 'entrada';

  double _totalEntradas() {
    return listaDeGastos.where(_isEntrada).fold(0.0, (s, g) => s + g.valor);
  }

  double _totalGastos() {
    return listaDeGastos
        .where((g) => !_isEntrada(g))
        .fold(0.0, (s, g) => s + g.valor);
  }

  double _saldoMovimentado() {
    return listaDeGastos.fold(0.0, (s, g) {
      if (_isEntrada(g)) return s + g.valor;
      return s - g.valor;
    });
  }

  double _totalDoMes(DateTime ref, String tipo) {
    final isEntradaTipo = tipo.toString().trim().toLowerCase() == 'entrada';
    return listaDeGastos
        .where((g) {
          if (!_mesAnoIguais(g.data, ref)) return false;
          return isEntradaTipo ? _isEntrada(g) : !_isEntrada(g);
        })
        .fold(0.0, (s, g) => s + g.valor);
  }

  double _totalDeHoje(DateTime ref, String tipo) {
    final isEntradaTipo = tipo.toString().trim().toLowerCase() == 'entrada';
    return listaDeGastos
        .where((g) {
          if (!_mesmoDia(g.data, ref)) return false;
          return isEntradaTipo ? _isEntrada(g) : !_isEntrada(g);
        })
        .fold(0.0, (s, g) => s + g.valor);
  }

  Gasto? _ultimoLancamento() {
    if (listaDeGastos.isEmpty) return null;
    final ordenado = [...listaDeGastos]
      ..sort((a, b) => b.data.compareTo(a.data));
    return ordenado.first;
  }

  Map<String, double> _saidasPorCategoriaMes(DateTime ref) {
    final Map<String, double> map = {};
    for (final g in listaDeGastos) {
      if (!_mesAnoIguais(g.data, ref)) continue;
      if (_isEntrada(g)) continue;
      map[g.categoria] = (map[g.categoria] ?? 0) + g.valor; // positivo
    }
    return map;
  }

  Widget _cardPadrao({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(14),
  }) {
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Colors.green, width: 2),
      ),
      child: Padding(padding: padding, child: child),
    );
  }

  @override
  void initState() {
    super.initState();
    gastosRefresh.addListener(_rebuild);
  }

  void _rebuild() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    gastosRefresh.removeListener(_rebuild);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final agora = DateTime.now();

    final entradasTotal = _totalEntradas();
    final gastosTotal = _totalGastos();
    final saldoAtual = saldoInicial + _saldoMovimentado();

    final entradasMes = _totalDoMes(agora, 'entrada');
    final gastosMes = _totalDoMes(agora, 'gasto');

    final entradasHoje = _totalDeHoje(agora, 'entrada');
    final gastosHoje = _totalDeHoje(agora, 'gasto');

    final ultimo = _ultimoLancamento();

    final fmtMoeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final fmtData = DateFormat('dd/MM/yyyy');

    final ultimoIsEntrada = ultimo != null ? _isEntrada(ultimo) : false;
    final corUltimo = ultimo == null
        ? Colors.black87
        : (ultimoIsEntrada ? Colors.green : Colors.red);

    final categoriasMesMap = _saidasPorCategoriaMes(agora);
    final categoriasMes = categoriasMesMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final totalGastosMes = categoriasMes.fold<double>(
      0.0,
      (s, e) => s + e.value,
    );

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.green, Colors.white],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  'Dashboard',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              // SALDO ATUAL — largura total
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: _cardPadrao(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Saldo atual',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          fmtMoeda.format(saldoAtual),
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: saldoAtual >= 0 ? Colors.green : Colors.red,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text('Entradas: ${fmtMoeda.format(entradasTotal)}'),
                        Text('Gastos: ${fmtMoeda.format(gastosTotal)}'),
                      ],
                    ),
                  ),
                ),
              ),

              // ÚLTIMO LANÇAMENTO — largura total, menor altura, cor por tipo
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: _cardPadrao(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: ultimo == null
                        ? const Text('Nenhum lançamento cadastrado ainda.')
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Último lançamento',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${ultimo.descricao} • ${fmtMoeda.format(ultimo.valor)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: corUltimo,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${ultimo.categoria} • ${fmtData.format(ultimo.data)} • ${ultimoIsEntrada ? 'Entrada' : 'Gasto'}',
                                style: const TextStyle(
                                  color: Colors.black54,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),

              // RESTANTE DO DASHBOARD
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _cardPadrao(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Entradas do mês'),
                                  const SizedBox(height: 6),
                                  Text(
                                    fmtMoeda.format(entradasMes),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.green,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _cardPadrao(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Gastos do mês'),
                                  const SizedBox(height: 6),
                                  Text(
                                    fmtMoeda.format(gastosMes),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      Row(
                        children: [
                          Expanded(
                            child: _cardPadrao(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Entradas de hoje'),
                                  const SizedBox(height: 6),
                                  Text(
                                    fmtMoeda.format(entradasHoje),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.green,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _cardPadrao(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Gastos de hoje'),
                                  const SizedBox(height: 6),
                                  Text(
                                    fmtMoeda.format(gastosHoje),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // CATEGORIAS DO MÊS + barra de progresso por percentual
                      _cardPadrao(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Gastos por categoria (mês)',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 10),
                            if (categoriasMes.isEmpty)
                              const Text('Nenhuma saída no mês atual.')
                            else
                              Column(
                                children: categoriasMes.map((e) {
                                  final categoria = e.key;
                                  final valor = e.value; // positivo
                                  final pct = totalGastosMes <= 0
                                      ? 0.0
                                      : (valor / totalGastosMes);
                                  final pctTxt = (pct * 100).toStringAsFixed(0);

                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                categoria,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '$pctTxt%',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                color: Colors.black87,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Text(
                                              fmtMoeda.format(-valor),
                                              style: const TextStyle(
                                                color: Colors.red,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          child: LinearProgressIndicator(
                                            value: pct.clamp(0.0, 1.0),
                                            minHeight: 10,
                                            backgroundColor: Colors.black12,
                                            valueColor:
                                                const AlwaysStoppedAnimation<
                                                  Color
                                                >(Colors.green),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
