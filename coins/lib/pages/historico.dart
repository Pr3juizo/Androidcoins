import 'package:flutter/material.dart';
import '../dados.dart';
import '../models/gasto.dart';

class Historico extends StatelessWidget {
  final Function(int) onExcluir;

  const Historico({super.key, required this.onExcluir});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: listaDeGastos.length,
      itemBuilder: (context, index) {
        final Gasto gasto = listaDeGastos[index]; // tipo Gasto

        return Card(
          margin: const EdgeInsets.all(8),
          child: ListTile(
            title: Text(gasto.categoria),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(gasto.descricao),
                Text('R\$ ${gasto.valor.toStringAsFixed(2)}'),
                Text('Data: ${gasto.data}'),
              ],
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () async {
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Confirmar exclusão'),
                    content: const Text('Deseja realmente excluir este gasto?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancelar'),
                      ),
                      TextButton(
                        onPressed: () async {
                          onExcluir(index);
                          await salvarGastos(); // salva alterações
                          Navigator.pop(context);
                        },
                        child: const Text('Excluir'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
