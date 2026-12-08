import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/api/api_client.dart';
import 'core/api/constructx_api.dart';
import 'core/services/almacen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_MX');
  final cliente = ApiClient()..despertar();
  final deps = Dependencias(api: ConstructxApi(cliente), almacen: await Almacen.abrir());
  runApp(ConstructxApp(deps: deps));
}
