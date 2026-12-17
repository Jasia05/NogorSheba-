import 'package:flutter/widgets.dart';
import '../../offline/widgets/public_tiles.dart';
export '../../offline/services/tile_http.dart' show TileHttp;

class PlannerTiles extends StatelessWidget {
  const PlannerTiles({super.key});
  @override
  Widget build(BuildContext context) => const PublicTiles();
}
