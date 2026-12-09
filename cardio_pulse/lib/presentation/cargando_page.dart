import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../application/controllers/cargando_controller.dart';
import 'widgets/skeleton.dart';

class CargandoPage extends GetView<CargandoController> {
  const CargandoPage({super.key});

  @override
  Widget build(BuildContext context) => const PantallaSkeleton(tipo: SkeletonTipo.inicio);
}
