import 'package:flutter/material.dart';
import 'package:game_core/game_core.dart';

class MapBoard extends StatelessWidget {
  const MapBoard({required this.board, super.key});

  final BoardState board;

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      minScale: 0.8,
      maxScale: 2.5,
      child: AspectRatio(
        aspectRatio: 3 / 4,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFF4EFE2),
            borderRadius: BorderRadius.circular(8),
            border:
                Border.all(color: Theme.of(context).colorScheme.outlineVariant),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  for (final link in board.links)
                    _MapLink(
                      from: board.cityById(link.fromCityId),
                      to: board.cityById(link.toCityId),
                      size: constraints.biggest,
                    ),
                  for (final city in board.cities)
                    _CityMarker(city: city, size: constraints.biggest),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CityMarker extends StatelessWidget {
  const _CityMarker({required this.city, required this.size});

  final City city;
  final Size size;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: city.position.x * size.width - 48,
      top: city.position.y * size.height - 20,
      width: 96,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            city.name,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ],
      ),
    );
  }
}

class _MapLink extends StatelessWidget {
  const _MapLink({required this.from, required this.to, required this.size});

  final City from;
  final City to;
  final Size size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: size,
      painter: _MapLinkPainter(
        from:
            Offset(from.position.x * size.width, from.position.y * size.height),
        to: Offset(to.position.x * size.width, to.position.y * size.height),
        color: Theme.of(context).colorScheme.tertiary,
      ),
    );
  }
}

class _MapLinkPainter extends CustomPainter {
  const _MapLinkPainter(
      {required this.from, required this.to, required this.color});

  final Offset from;
  final Offset to;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.7)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    canvas.drawLine(from, to, paint);
  }

  @override
  bool shouldRepaint(covariant _MapLinkPainter oldDelegate) {
    return oldDelegate.from != from ||
        oldDelegate.to != to ||
        oldDelegate.color != color;
  }
}
