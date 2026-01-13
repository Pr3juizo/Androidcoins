import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/gasto.dart';

class Dados {
  static const String _chaveGastos = 'gastos';
  static double saldoInicial = 2000;

  // Lista de gastos em memória
  static List<Gasto> listaDeGastos = [];

  // Salvar gastos no SharedPreferences
  static Future<void> salvarGastos() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString =
        jsonEncode(listaDeGastos.map((g) => g.toMap()).toList());
    await prefs.setString(_chaveGastos, jsonString);
  }

  // Carregar gastos do SharedPreferences
  static Future<void> carregarGastos() async {
    final prefs = await SharedPreferences.getInstance();
    final dados = prefs.getString(_chaveGastos);
    if (dados != null) {
      final List lista = jsonDecode(dados);
      listaDeGastos = lista.map((e) => Gasto.fromMap(e)).toList();
    }
  }

  // Excluir um gasto
  static Future<void> excluirGasto(int index) async {
    listaDeGastos.removeAt(index);
    await salvarGastos();
  }

  // Total por categoria
  static Map<String, double> totalPorCategoria() {
    final Map<String, double> totais = {};
    for (final gasto in listaDeGastos) {
      totais[gasto.categoria] = (totais[gasto.categoria] ?? 0) + gasto.valor;
    }
    return totais;
  }
}
