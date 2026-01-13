import '';

class Gasto {
  final String categoria;
  final String descricao;
  final double valor;
  final DateTime data;

  Gasto({
    required this.categoria,
    required this.descricao,
    required this.valor,
    required this.data,
  });

  Map<String, dynamic> toMap() {
    return {
      'categoria': categoria,
      'descricao': descricao,
      'valor': valor,
      'data': data.toIso8601String(),
    };
  }

  factory Gasto.fromMap(Map<String, dynamic> map) {
    return Gasto(
      categoria: map['categoria'],
      descricao: map['descricao'],
      valor: map['valor'],
      data: DateTime.parse(map['data']),
    );
  }
}
