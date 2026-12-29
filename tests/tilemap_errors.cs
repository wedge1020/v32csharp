// #tilemap: what is reported
#tilemap Map "maps/level.tmx"
#tilemap Missing "maps/nosuch.tmx"
#tilemap Sky "maps/level.tmx" "sky"
#tilemap Map "maps/level64.tmx"
#tilemap NoWidth "maps/ground.vmap"
#tilemap Wide "maps/ground.vmap" 4
#tilemap Tall "maps/ground.vmap" 5 4
#tilemap Text "maps/bad.vmap" 5
#tilemap Gone "maps/nosuch.VMAP" 5

class TileMapErrors
{
    static void Main() { }
}
