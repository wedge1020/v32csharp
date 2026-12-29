// #tilemap: a map is read as Map[y, x] and nothing else
#tilemap Map "maps/level.tmx"
#tilemap Flat "maps/ground.vmap" 5

class TileMapUseErrors
{
    static void Main()
    {
        Map[0, 0] = 1;
        Map[0, 0]++;
        var m = Map;
        int a = Map[1];
        Map_WIDTH = 3;
        int w = Flat_TILE_WIDTH;    // a .vmap does not say how large a tile is
    }
}
