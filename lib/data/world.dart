// World content: area themes, wall tiers and soldier skins.
import 'dart:ui' show Color;

class AreaTheme {
  const AreaTheme({
    required this.name,
    required this.skyTop,
    required this.skyBottom,
    required this.ground,
    required this.fog,
    required this.accent,
    this.scenery = 'trees',
  });
  final String name;
  final Color skyTop;
  final Color skyBottom;
  final Color ground;
  final Color fog;
  final Color accent;
  final String scenery; // trees, graves, town, mountains, crystals, ruins, swamp, towers
}

const List<AreaTheme> kThemes = [
  AreaTheme(name: 'DEAD ORCHARD', skyTop: Color(0xFF1B1B2F), skyBottom: Color(0xFF3D315B), ground: Color(0xFF2A2B38), fog: Color(0xFF4A4E69), accent: Color(0xFFC6D96B), scenery: 'trees'),
  AreaTheme(name: 'GRAVEYARD HILL', skyTop: Color(0xFF14141F), skyBottom: Color(0xFF2A2D3A), ground: Color(0xFF23252E), fog: Color(0xFF3E4254), accent: Color(0xFF90BE6D), scenery: 'graves'),
  AreaTheme(name: 'HOLLOW TOWN', skyTop: Color(0xFF201A2B), skyBottom: Color(0xFF4A3B5C), ground: Color(0xFF2E2A3A), fog: Color(0xFF54496B), accent: Color(0xFFF4A261), scenery: 'town'),
  AreaTheme(name: 'ASH RIDGE', skyTop: Color(0xFF2B1B17), skyBottom: Color(0xFF5C3A2E), ground: Color(0xFF3A2B26), fog: Color(0xFF6B4A3A), accent: Color(0xFFFF6B35), scenery: 'mountains'),
  AreaTheme(name: 'FROSTFEN', skyTop: Color(0xFF10222E), skyBottom: Color(0xFF2C5A6E), ground: Color(0xFF253139), fog: Color(0xFF3E5C6B), accent: Color(0xFFA9D6E5), scenery: 'crystals'),
  AreaTheme(name: 'ROT MEADOW', skyTop: Color(0xFF1A2416), skyBottom: Color(0xFF3A4A2A), ground: Color(0xFF28311F), fog: Color(0xFF465232), accent: Color(0xFF80B918), scenery: 'swamp'),
  AreaTheme(name: 'SUNKEN RUINS', skyTop: Color(0xFF171A24), skyBottom: Color(0xFF35404F), ground: Color(0xFF262D38), fog: Color(0xFF44505F), accent: Color(0xFF4CC9F0), scenery: 'ruins'),
  AreaTheme(name: 'OBSIDIAN SPIRE', skyTop: Color(0xFF0D0A14), skyBottom: Color(0xFF2A1B3D), ground: Color(0xFF1E1828), fog: Color(0xFF3A2C4E), accent: Color(0xFF7B2CBF), scenery: 'towers'),
];

AreaTheme themeForArea(int area) => kThemes[area % kThemes.length];

class WallTier {
  const WallTier(this.name, this.style, this.a, this.b);
  final String name;
  final int style; // 0 fence, 1 sandbags, 2 masonry, 3 barrier, 4 plates, 5 bunker, 6 energy
  final Color a;
  final Color b;
}

const List<WallTier> kWalls = [
  WallTier('PICKET FENCE', 0, Color(0xFF8B5E34), Color(0xFF6F4518)),
  WallTier('SANDBAG LINE', 1, Color(0xFFB08968), Color(0xFF7F5539)),
  WallTier('STONE WALL', 2, Color(0xFF8D99AE), Color(0xFF5C677D)),
  WallTier('STEEL BARRIER', 3, Color(0xFF6C757D), Color(0xFF343A40)),
  WallTier('ARMOR PLATES', 4, Color(0xFF495057), Color(0xFF212529)),
  WallTier('BUNKER', 5, Color(0xFF3D405B), Color(0xFF1B1E2B)),
  WallTier('ENERGY FIELD', 6, Color(0xFF4CC9F0), Color(0xFF3A0CA3)),
  WallTier('AEGIS WALL', 3, Color(0xFFADB5BD), Color(0xFF495057)),
  WallTier('TITAN PLATES', 4, Color(0xFF6B705C), Color(0xFF3A3D33)),
  WallTier('FORTRESS', 5, Color(0xFF5E548E), Color(0xFF2B2140)),
  WallTier('STAR GATE', 6, Color(0xFFF72585), Color(0xFF7209B7)),
  WallTier('THE LAST WALL', 6, Color(0xFFFFD60A), Color(0xFFB5179E)),
];

WallTier wallForTier(int tier) => kWalls[tier.clamp(0, kWalls.length - 1)];

class Skin {
  const Skin(this.name, this.body, this.trim, this.priceGems, this.priceCoins, {this.aura = false});
  final String name;
  final Color body;
  final Color trim;
  final int priceGems;
  final int priceCoins;
  final bool aura;
}

const List<Skin> kSkins = [
  Skin('GRUNT', Color(0xFF5C7A3D), Color(0xFF3E5128), 0, 0),
  Skin('SCOUT', Color(0xFF3D6B7A), Color(0xFF24444E), 40, 0),
  Skin('RANGER', Color(0xFF7A5C3D), Color(0xFF4E3B24), 0, 600),
  Skin('MEDIC', Color(0xFFB8B8B8), Color(0xFFC1121F), 60, 0),
  Skin('JUGGER', Color(0xFF4A4E69), Color(0xFF22223B), 0, 1400),
  Skin('SPECTER', Color(0xFF6B4FA0), Color(0xFF31245C), 90, 0, aura: true),
  Skin('GOLD GUARD', Color(0xFFC9A227), Color(0xFF7A5C00), 150, 0, aura: true),
];
