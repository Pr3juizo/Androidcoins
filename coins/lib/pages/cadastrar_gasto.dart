import 'package:flutter/material.dart';
import '../dados.dart';
import '../models/gasto.dart';

class CadastrarGasto extends StatefulWidget {
  const CadastrarGasto({super.key, required Null Function(Gasto gasto, DateTime data) onSalvar});

  @override
  State<CadastrarGasto> createState() => _CadastrarGastoState();
}

class _CadastrarGastoState extends State<CadastrarGasto> {
  final valorCtrl = TextEditingController();
  final descricaoCtrl = TextEditingController();
  final novaCategoriaCtrl = TextEditingController();

  String? categoriaSelecionada;
  bool mostrarCampoNovaCategoria = false;

  @override
  void initState() {
    super.initState();
    if (categorias.isNotEmpty) {
      categoriaSelecionada = categorias.first;
    } else {
      mostrarCampoNovaCategoria = true;
    }
  }

  void salvar() {
    final valor = double.tryParse(valorCtrl.text);
    if (valor == null || categoriaSelecionada == null || descricaoCtrl.text.isEmpty) return;

    listaDeGastos.add(
      Gasto(
        valor: valor,
        categoria: categoriaSelecionada!,
        descricao: descricaoCtrl.text,
        data: DateTime.now(), // Corrigido de null para data atual
      ),
    );

    salvarGastos();

    valorCtrl.clear();
    descricaoCtrl.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Gasto salvo com sucesso')),
    );
  }

  void adicionarCategoria() {
    if (novaCategoriaCtrl.text.isEmpty) return;

    setState(() {
      categorias.add(novaCategoriaCtrl.text);
      categoriaSelecionada = novaCategoriaCtrl.text;
      mostrarCampoNovaCategoria = false;
    });

    novaCategoriaCtrl.clear();
  }

  void confirmarExclusaoCategoria(String categoria) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.green,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          'Excluir categoria',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Deseja realmente excluir "$categoria"?',
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancelar',
              style: TextStyle(color: Colors.white),
            ),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                categorias.remove(categoria);
                if (categorias.isEmpty) {
                  categoriaSelecionada = null;
                  mostrarCampoNovaCategoria = true;
                } else if (categoriaSelecionada == categoria) {
                  categoriaSelecionada = categorias.first;
                }
              });
              Navigator.pop(context);
            },
            child: const Text(
              'Excluir',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void abrirGerenciarCategorias() {
    showModalBottomSheet(
      context: context,
      builder: (_) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Gerenciar categorias',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ...categorias.map((c) => ListTile(
                    title: Text(c),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => confirmarExclusaoCategoria(c),
                    ),
                  )),
              TextField(
                controller: novaCategoriaCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nova categoria',
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  adicionarCategoria();
                  Navigator.pop(context);
                },
                child: const Text('Adicionar categoria'),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cadastrar Gasto')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // VALOR
            TextField(
              controller: valorCtrl,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.green),
              decoration: const InputDecoration(labelText: 'Valor'),
            ),

            const SizedBox(height: 12),

            // CATEGORIA
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: categoriaSelecionada,
                    style: const TextStyle(color: Colors.green),
                    iconEnabledColor: Colors.green,
                    dropdownColor: Colors.white,
                    decoration: const InputDecoration(labelText: 'Categoria'),
                    items: categorias
                        .map(
                          (c) => DropdownMenuItem(
                            value: c,
                            child: Text(
                              c,
                              style: const TextStyle(color: Colors.green),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (valor) {
                      setState(() {
                        categoriaSelecionada = valor;
                      });
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.green),
                  onPressed: abrirGerenciarCategorias,
                ),
              ],
            ),

            const SizedBox(height: 12),

            // DESCRIÇÃO
            TextField(
              controller: descricaoCtrl,
              style: const TextStyle(color: Colors.green),
              decoration: const InputDecoration(labelText: 'Descrição'),
            ),

            const SizedBox(height: 24),

            ElevatedButton.icon(
              onPressed: salvar,
              icon: const Icon(Icons.save),
              label: const Text('Salvar gasto'),
            ),
          ],
        ),
      ),
    );
  }
}
