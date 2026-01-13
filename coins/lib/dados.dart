import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/gasto.dart';

// Saldo inicial
double saldoInicial = 2000;

// Lista de gastos
List<Gasto> listaDeGastos = [];

// Categorias
List<String> categorias = [
  'Alimentação',
  'Moradia',
  'Lazer',
];

// ==========================
// SALVAR GASTOS
// ==========================
Future<void> salvarGastos() async {
  final prefs = await SharedPreferences.getInstance();
  final jsonString = jsonEncode(listaDeGastos.map((g) => g.toMap()).toList());
  await prefs.setString('gastos', jsonString);
}

// ==========================
// CARREGAR GASTOS
// ==========================
Future<void> carregarGastos() async {
  final prefs = await SharedPreferences.getInstance();
  final dados = prefs.getString('gastos');

  if (dados != null) {
    final List lista = jsonDecode(dados);
    listaDeGastos = lista.map((e) => Gasto.fromMap(e)).toList();
  }
}
