import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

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
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _inicializarDados();
  }

  Future<void> _inicializarDados() async {
    await carregarGastos();
    if (!mounted) return;
    setState(() {
      _carregando = false;
    });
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
          // o gasto já vem com data correta
          adicionarGasto(gasto);
        },
      ),
      Historico(
        onExcluir: excluirGasto,
      ),
      const Comparacao(),
    ];

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: TemaApp.temaClaro,

      // Locale PT-BR (DatePicker, textos, botões)
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [
        Locale('pt', 'BR'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      home: Scaffold(
        body: _carregando
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : IndexedStack(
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
