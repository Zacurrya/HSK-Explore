"""Authored architectural depth and sightlines. Offline only; each placement is an editable scene node."""
import base64
import re
import struct

DIR = 'res://assets/art/props/chongqing_streets/'
ART = {'Flats':'hillside_flats','Court':'shibati_courtyard','Gallery':'hongya_gallery', 'Podium':'minquan_retail'}
# (native scene insertion point, node, texture, x, bottom, flip, tint)
DAY = '0.82, 0.85, 0.86, 1'
COOL = '0.75, 0.80, 0.86, 1'
DUSK = '0.78, 0.77, 0.87, 1'
MAP = {
    'jiaochangkou_upper': [
        ('MetroFromLiziba','HomesAboveStation','Flats',36,138,False,COOL),
        ('MetroFromLiziba','HomesAboveMarket','Flats',624,154,True,DAY)],
    'yuzhong_roads': [
        ('Apartment1','JiefangbeiCrossPassageHousing','Flats',955,85,True,DAY),
        ('Apartment1','CourtBehindStationCanopy','Flats',1406,87,False,COOL)],
    'jiefangbei': [('LiberationMonument','MinquanRetailPodium','Podium',297,210,False,'0.85, 0.83, 0.93, 1')],
    'shibati_lower': [
        ('DistantFig0','CourtyardOnFirstLanding','Court',12,215,False,'0.88, 0.87, 0.82, 1'),
        ('PaintedHillside','HomesAboveUpperStairs','Flats',407,220,False,DAY),
        ('DistantFig0','LowerMarketWorkshops','Court',862,479,True,'0.76, 0.78, 0.76, 1')],
    'hongyadong_upper': [
        ('Fig0','CangbaiTimberGallery','Gallery',-32,215,False,DUSK),
        ('EditableStreetDepth','CangbaiRearApartments','Flats',408,159,True,'0.58, 0.61, 0.74, 1')],
    'hongyadong_river': [
        ('Fig0','JiabinTimberArcade','Gallery',454,216,True,'0.78, 0.77, 0.94, 1')],
}
# Deliberate sightlines: do not line planted trees across a historic stone stair edge;
# lamps and strings belong over a shop/stall, not in front of faces, gables or traffic.
OMIT = {
    'shibati_lower': {'Fig1','Fig2','Fig3','Fig7','Fig9','Fig10','Fig12','Evergreen18','Evergreen20','Evergreen22',
        'UpperMarket4','MarketGarden24','BridgeLanterns26','BridgeLanterns27','BridgeLanterns28',
        'LowerLanterns36','LowerLanterns37','LowerLanterns38'},
    'hongyadong_upper': {'Fig0','Fig1','Lantern5','CangbaiGarden10','CangbaiGarden11'},
    'hongyadong_river': {'Pendant31','Strings20','Strings21','Strings22','Trough13','Trough11','Pendant25','Pendant26','Pendant27','Pendant28','Pendant29','Pendant30'},
    'liziba_viewpoint': {'RiversideBlooms1','RiversideBlooms2','RiversideBlooms3'},
}
HEIGHT = {'Flats':183,'Court':148,'Gallery':167,'Podium':162}

def insert(text, target, nodes):
    token = '[node name="'+target+'"'
    assert token in text, target
    return text.replace(token, nodes+token, 1)

def add_ref(text, kind, name, path):
    res = f'[ext_resource type="{kind}" path="{path}" id="Depth{name}"]\n'
    return text.replace('[ext_resource ',res+'[ext_resource ',1)

def tile(name, cells, dx, dy):
    data=b'\0\0'+b''.join(struct.pack('<hhhhhh',x,y,0,u,v,0) for x,y,u,v in cells)
    return (f'[node name="{name}" type="TileMapLayer" parent="Environment"]\nposition = Vector2({dx}, {dy})\n'
            'tile_set = ExtResource("DepthDeck")\ntexture_filter = 1\ncollision_enabled = false\n'
            f'tile_map_data = PackedByteArray("{base64.b64encode(data).decode()}")\n\n')

def compose(key, text):
    key = key.removeprefix('cq_')
    if key not in MAP and key not in OMIT:
        return text
    rows=MAP.get(key, [])
    for kind in sorted({r[2] for r in rows}):
        text=add_ref(text,'Texture2D',kind,DIR+ART[kind]+'.png')
    for before, name, kind, x, bottom, flipped, tint in rows:
        node=(f'[node name="{name}" type="Sprite2D" parent="Environment"]\n'
            f'position = Vector2({x}, {bottom-HEIGHT[kind]})\ncentered = false\n'
            f'texture = ExtResource("Depth{kind}")\nself_modulate = Color({tint})\n')
        if flipped: node+='flip_h = true\n'
        text=insert(text,before,node+'\n')
    if key=='liziba_viewpoint':
        # A real physical lookout edge, with a break BEFORE the stairs and lift.
        text=add_ref(text,'TileSet','Deck','res://assets/tilesets/chaotianmen.tres')
        pavers=[(x,y,(2,0,1,3,2,1,0)[(x+3*y)%7],1) for y in range(5) for x in range(20)]
        text=insert(text,'ViewpointInlay',tile('LookoutGraniteApron',pavers,0,206))
        rail=[(x,0,0 if x in (0,5,12) else 1,3) for x in range(13)]
        text=insert(text,'Fig0',tile('JialingLookoutRail',rail,0,177))
    if key=='shibati_lower':
        text=add_ref(text,'TileSet','Deck','res://assets/tilesets/chaotianmen.tres')
        # Exposed faces END at each actual stair opening rather than spanning the stairs.
        upper=[(x,0,(2,0,1,3,0)[x%5],2) for x in range(10)]
        middle=[(x,0,(1,3,0,2,1)[x%5],2) for x in range(10)]
        text=insert(text,'EditableStreetDepth',tile('FaceBelowUpperTerrace',upper,16,282)+tile('FaceBelowTeaTerrace',middle,384,427))
    if key=='yuzhong_roads':
        # Low market islands sit between two pavements; don't grow building walls
        # across the rear walking lane. Expose a corrugated cap inside each footprint.
        for before, x, width in [('Noodle_base25',800,192),('Tea_base26',992,192),('Books_base27',1472,192)]:
            cap=(f'[node name="MarketEave{x}" type="Sprite2D" parent="Environment"]\n'
                f'position = Vector2({x}, 481)\ncentered = false\ntexture = ExtResource("Fronts")\n'
                f'region_enabled = true\nregion_rect = Rect2(928, 472, {width}, 17)\n\n')
            text=insert(text,before,cap)
    for name in OMIT.get(key, set()):
        text=re.sub(r'^\[node name="'+name+r'"[^\n]+\]\n(?:(?!\[node)[^\n]*\n)*','',text,flags=re.M)
    return text
