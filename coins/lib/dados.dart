import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/gasto.dart';

import 'package:flutter/foundation.dart';

final ValueNotifier<int> gastosRefresh = ValueNotifier<int>(0);

void notificarGastosAtualizados() {
  gastosRefresh.value++;
}

// Saldo inicial
double saldoInicial = 0;

// Lista de gastos
List<Gasto> listaDeGastos = [];

// Categorias
List<String> categorias = ['Alimentação', 'Moradia', 'Lazer'];

// ==========================
// SALVAR GASTOS
// ==========================
Future<void> salvarGastos() async {
  final prefs = await SharedPreferences.getInstance();
  final lista = listaDeGastos.map((g) => g.toMap()).toList();
  await prefs.setString('gastos', jsonEncode(lista));
}

// ==========================
// CARREGAR GASTOS
// ==========================
Future<void> carregarGastos() async {
  final prefs = await SharedPreferences.getInstance();
  final dados = prefs.getString('gastos');

  if (dados == null || dados.isEmpty) {
    listaDeGastos = [];
    return;
  }

  try {
    final decoded = jsonDecode(dados);

    if (decoded is List) {
      listaDeGastos = decoded
          .whereType<Map<String, dynamic>>()
          .map((e) => Gasto.fromMap(e))
          .toList();
    } else {
      listaDeGastos = [];
    }
  } catch (_) {
    listaDeGastos = [];
  }
}

Future<void> resetarDadosApp() async {
  listaDeGastos.clear();
  saldoInicial = 0.0;

  await salvarGastos();
  notificarGastosAtualizados();
}
