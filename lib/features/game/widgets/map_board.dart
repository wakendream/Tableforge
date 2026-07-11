import 'package:brass_birmingham/brass_birmingham.dart';
import 'package:flutter/material.dart';
import 'package:game_core/game_core.dart';

class MapBoard extends StatelessWidget {
  const MapBoard({required this.mapZone, super.key});

  final Zone mapZone;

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
                  for (final link in BoardQueries.links(mapZone))
                    _MapLink(
                      from: mapZone.entityById(link.fromCityId)!,
                      to: mapZone.entityById(link.toCityId)!,
                      size: constraints.biggest,
                    ),
                  for (final city in mapZone.entities)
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

  final ZoneEntity city;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final position = BoardQueries.cityPosition(city);
    return Positioned(
      left: position.x * size.width - 48,
      top: position.y * size.height - 20,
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
            BoardQueries.cityName(city),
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

  final ZoneEntity from;
  final ZoneEntity to;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final fromPosition = BoardQueries.cityPosition(from);
    final toPosition = BoardQueries.cityPosition(to);
    return CustomPaint(
      size: size,
      painter: _MapLinkPainter(
        from: Offset(fromPosition.x * size.width, fromPosition.y * size.height),
        to: Offset(toPosition.x * size.width, toPosition.y * size.height),
        color: Theme.of(context).colorScheme.tertiary,
      ),
    );
  }
}

class _MapLinkPainter extends CustomPainter {
  const _MapLinkPainter({
    required this.from,
    required this.to,
    required this.color,
  });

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
