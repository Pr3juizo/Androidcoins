// lib/models/gasto.dart
class Gasto {
  final String categoria;
  final String descricao;
  final double valor;
  final DateTime data;
  final String tipo; // 'entrada' ou 'gasto'

  Gasto({
    required this.categoria,
    required this.descricao,
    required this.valor,
    required this.data,
    required this.tipo,
  });

  Gasto copyWith({
    String? categoria,
    String? descricao,
    double? valor,
    DateTime? data,
    String? tipo,
  }) {
    return Gasto(
      categoria: categoria ?? this.categoria,
      descricao: descricao ?? this.descricao,
      valor: valor ?? this.valor,
      data: data ?? this.data,
      tipo: tipo ?? this.tipo,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'categoria': categoria,
      'descricao': descricao,
      'valor': valor,
      'data': data.toIso8601String(),
      'tipo': tipo,
    };
  }

  factory Gasto.fromMap(Map<String, dynamic> map) {
    return Gasto(
      categoria: map['categoria'] as String,
      descricao: map['descricao'] as String,
      valor: (map['valor'] as num).toDouble(),
      data: DateTime.parse(map['data'] as String),
      tipo: (map['tipo'] as String?) ?? 'gasto', // compatível com dados antigos
    );
  }
}
