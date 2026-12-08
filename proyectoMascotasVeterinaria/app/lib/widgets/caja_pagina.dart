import 'package:flutter/material.dart';

// El ancho máximo y los márgenes que comparten todas las pantallas.
class CajaPagina extends StatelessWidget {
  final Widget child;

  const CajaPagina({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final chico = MediaQuery.sizeOf(context).width <= 640;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1140),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(chico ? 12 : 28, chico ? 12 : 24, chico ? 12 : 28, 32),
          child: child,
        ),
      ),
    );
  }
}
