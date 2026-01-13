import 'package:flutter/material.dart';
import 'pages/tela_inicial.dart';
import 'pages/cadastrar_gasto.dart';
import 'pages/historico.dart';
import 'pages/comparacao.dart';
import 'theme/tema_app.dart';
import 'dados.dart';
import 'models/gasto.dart';

class Aplicativo extends StatefulWidget {
  const Aplicativo({super.key});

  @override
  State<Aplicativo> createState() => _AplicativoState();
}

class _AplicativoState extends State<Aplicativo> {
  int _indiceAtual = 0;

  @override
  void initState() {
    super.initState();
    carregarGastos().then((_) => setState(() {}));
  }

  void adicionarGasto(Gasto gasto) async {
    setState(() {
      listaDeGastos.add(gasto);
    });
    await salvarGastos();
  }

  void excluirGasto(int index) async {
    setState(() {
      listaDeGastos.removeAt(index);
    });
    await salvarGastos();
  }

  @override
  Widget build(BuildContext context) {
    final telas = [
      const TelaInicial(),
      CadastrarGasto(
        onSalvar: (Gasto gasto, DateTime data) {
          adicionarGasto(gasto);
        },
      ),
      Historico(
        onExcluir: excluirGasto,
      ),
      Comparacao(),
    ];

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: TemaApp.temaClaro,
      home: Scaffold(
        body: IndexedStack(
          index: _indiceAtual,
          children: telas,
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _indiceAtual,
          backgroundColor: Colors.green,
          selectedItemColor: Colors.white,
          unselectedItemColor: Colors.white,
          onTap: (index) {
            setState(() {
              _indiceAtual = index;
            });
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home),
              label: 'Início',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.add),
              label: 'Cadastrar',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.list),
              label: 'Histórico',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart),
              label: 'Comparação',
            ),
          ],
        ),
      ),
    );
  }
}
