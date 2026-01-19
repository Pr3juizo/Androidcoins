import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'aplicativo.dart';
import 'dados.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR', null);

  // ZERA COMPLETAMENTE O APP (usar apenas uma vez)
  //await resetarDadosApp();

  runApp(const Aplicativo());
}
