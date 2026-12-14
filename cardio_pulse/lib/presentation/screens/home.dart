import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/notifiers/registro_notifier.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/registro_model.dart';
import '../widgets/chip_categoria.dart';
import '../widgets/menu_usuario.dart';
import '../widgets/skeleton.dart';
import '../widgets/tarjeta_dato.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(registroProvider);
    final alias = st.perfil?.alias ?? '';
    final notifier = ref.read(registroProvider.notifier);

    return Theme(
      data: AppTheme.oscuro(),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          backgroundColor: AppColors.carbon,
          endDrawer: const MenuUsuario(),
          body: SafeArea(
            bottom: false,
            child: Column(children: [
              // Logo, fecha y menú
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
                child: Row(children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                        color: AppColors.carbonClaro, borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.favorite, color: AppColors.naranja, size: 22),
                  ),
                  const Spacer(),
                  Text(Fmt.fechaHoy(),
                      style: const TextStyle(fontSize: 13, color: AppColors.textoClaro)),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                        color: AppColors.naranja, borderRadius: BorderRadius.circular(10)),
                    child: Text('${st.registros.length}',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                  ),
                  Builder(
                    builder: (ctx) => IconButton(
                      icon: const Icon(Icons.menu, color: AppColors.textoClaro),
                      onPressed: () => Scaffold.of(ctx).openEndDrawer(),
                    ),
                  ),
                ]),
              ),
              // Saludo
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(alias.isEmpty ? 'Hola' : 'Hola, $alias',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            height: 1.05,
                            color: AppColors.textoClaro)),
                    const SizedBox(height: 6),
                    Text('Estos son tus chequeos de riesgo cardiovascular:',
                        style: TextStyle(
                            fontSize: 14, color: AppColors.textoClaro.withValues(alpha: 0.7))),
                  ]),
                ),
              ),
              // Panel salvia con el resumen y la lista
              Expanded(
                child: Container(
                  margin: const EdgeInsets.only(top: 18),
                  decoration: const BoxDecoration(
                      color: AppColors.salvia,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                    child: RefreshIndicator(
                      color: AppColors.naranja,
                      onRefresh: notifier.cargarHistorial,
                      child: _Contenido(st: st, onAbrir: (r) {
                        notifier.seleccionar(r);
                        Navigator.of(context).pushNamed(Routes.resultado);
                      }),
                    ),
                  ),
                ),
              ),
            ]),
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: AppColors.naranja,
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            onPressed: () => Navigator.of(context).pushNamed(Routes.evaluacion),
            child: const Icon(Icons.add, color: Colors.white, size: 28),
          ),
          bottomNavigationBar: BottomNavigationBar(
            backgroundColor: AppColors.carbon,
            selectedItemColor: AppColors.naranja,
            unselectedItemColor: AppColors.textoClaro.withValues(alpha: 0.6),
            currentIndex: 0,
            onTap: (i) {
              if (i == 1) Navigator.of(context).pushNamed(Routes.graficas);
            },
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Inicio'),
              BottomNavigationBarItem(icon: Icon(Icons.show_chart), label: 'Gráficas'),
            ],
          ),
        ),
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.st, required this.onAbrir});

  final RegistroState st;
  final void Function(RegistroModel r) onAbrir;

  @override
  Widget build(BuildContext context) {
    final r = st.reciente;
    final cargandoInicial = st.cargando && st.registros.isEmpty;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
      children: [
        Row(children: [
          Expanded(
              child: TarjetaDato(
                  icono: Icons.event_note,
                  valor: '${st.registros.length}',
                  etiqueta: 'Chequeos')),
          const SizedBox(width: 10),
          Expanded(
              child: TarjetaDato(
                  icono: Icons.favorite,
                  colorIcono: AppColors.elevado,
                  valor: r == null ? '—' : '${r.porcentaje}%',
                  etiqueta: 'Último riesgo')),
          const SizedBox(width: 10),
          Expanded(
              child: TarjetaDato(
                  icono: Icons.flag,
                  colorIcono: r == null ? Colors.grey : colorCategoria(r.categoria),
                  valor: r == null || r.categoria.isEmpty ? '—' : r.categoria,
                  etiqueta: 'Categoría')),
        ]),
        const SizedBox(height: 22),
        const Text('Historial',
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.carbon)),
        const SizedBox(height: 10),
        if (cargandoInicial) const SkeletonLista(items: 5, sobreSalvia: true),
        if (st.registros.isEmpty && !st.cargando)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Text('Aún no tienes chequeos. Toca + para hacer el primero.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.carbon.withValues(alpha: 0.7))),
            ),
          ),
        for (final e in st.registros) _TarjetaChequeo(registro: e, onTap: () => onAbrir(e)),
        const SizedBox(height: 8),
        Text(
            'Herramienta educativa y preventiva. No sustituye el diagnóstico de un cardiólogo.',
            style: TextStyle(fontSize: 12, color: AppColors.carbon.withValues(alpha: 0.6))),
      ],
    );
  }
}

/// Tarjeta de un chequeo: bloque de color con el % y la fecha, como en la referencia.
class _TarjetaChequeo extends StatelessWidget {
  final RegistroModel registro;
  final VoidCallback onTap;
  const _TarjetaChequeo({required this.registro, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final r = registro;
    final color = colorCategoria(r.categoria);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: AppColors.cremaClaro,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 74,
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Container(
                  width: 78,
                  color: color,
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('${r.porcentaje}%',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(Fmt.fechaCorta(r.fecha),
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ]),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Riesgo ${r.categoria}',
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.carbon)),
                          const SizedBox(height: 2),
                          Text('Toca para ver el detalle',
                              style: TextStyle(
                                  fontSize: 12, color: AppColors.carbon.withValues(alpha: 0.6))),
                        ]),
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.carbon),
                const SizedBox(width: 8),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}


