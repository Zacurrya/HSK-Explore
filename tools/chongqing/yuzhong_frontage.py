"""Editor-only placements. People, canopies and curb furniture are individual props."""
TEX = '[ext_resource type="Texture2D" path="res://assets/art/props/chongqing_streets/yuzhong.png" id="Frontage"]'
CAST = '''[ext_resource type="Texture2D" path="res://assets/art/characters/crowds/residents.png" id="Crowd"]
[ext_resource type="PackedScene" path="res://scenes/shared/interaction_bubble.tscn" id="Prompt"]'''

# Preserve the named residents and the original visitor exceptions if a
# street room is regenerated. Tuples are (credited identity, atlas row).
LOCAL = {
    'jiaochangkou_upper': {
        'Courier': ('Deng Feng',1),
        'BookBrowser': ('Tao Xi',26),
        'FruitSeller': ('Xiao Bo',8),
        'TaxiQueue': ('Wu Ze',28),
    },
    'yuzhong_roads': {
        'Mechanic': ('Zhang Wei',2),
        'CrossingLocal': ('Tang Qi',28),
        'TeaStall': ('Wang Chun',10),
        'Baker': ('Han Jin',9),
        'Buyer': ('Xu An',34),
        'WatchRepair': ('Mo Hai',21),
        'BellShop': ('Guo Liu',33),
        'Shopping': ('Zhu Xia',38),
        'ShopFriend': ('Qi Fei',23),
        'Delivery': ('Wu Jian',1),
        'RiversideCouple': ('Pan Lei',25),
    },
    'jiefangbei': {
        'Barista': ('Peng Qi',16),
        'Rendezvous': ('Chen Si',37),
        'Flowers': ('Guo Fei',17),
        'Family': ('Liu Yun',41),
        'Child': ('Li Yu',35),
        'Salesman': ('Lin Yue',24),
        'Customer': ('Yuan Shu',23),
    },
}


def cast_refs(key):
    if key not in LOCAL:
        return CAST
    return CAST+'\n[ext_resource type="Texture2D" path="res://assets/art/characters/crowds/local_residents.png" id="LocalCast"]'


# One original 96x96 frame per prop, centred on the foot. Keep cars in the
# unwalkable curb lanes, entirely outside the marked crossing gaps.
FURNITURE = {
    'jiaochangkou_upper': [],  # Shares the human-scale Yuzhong street kit.
    'shibati_lower': [
        ('DistantFig',1,41,219),('Fig',0,318,215),('Fig',1,434,217),('Fig',0,498,217),
        ('UpperMarket',11,184,220),('Spices',9,286,349),
        ('Fig',1,53,366),('Fig',0,79,338),('Fig',0,108,376),('Fig',1,194,411),
        ('Fig',0,293,459),('Fig',1,220,497),('Fig',0,356,498),('Fig',0,428,542),
        ('TeaCart',10,646,347),('LaneLight',6,477,351),('LaneLight',6,802,351),
        ('Evergreen',0,890,356),('Evergreen',1,838,316),('Evergreen',1,970,350),
        ('Evergreen',0,1131,422),('Evergreen',0,1057,322),('Evergreen',1,1123,287),
        ('MarketGarden',4,418,433),('MarketGarden',4,501,432),('MarketGarden',4,655,432),
        ('BridgeLanterns',8,107,135),('BridgeLanterns',8,203,135),('BridgeLanterns',8,299,135),
        ('TeaLanterns',8,510,285),('TeaLanterns',8,606,285),('TeaLanterns',8,702,285),
        ('Ginger',17,558,501),('Lamp',6,863,496),
        ('Basket',11,890,499),('OrangeTree',0,1127,518),
        ('LowerLanterns',8,934,418),('LowerLanterns',8,1030,418),('LowerLanterns',8,1126,418)],
    'hongyadong_upper': [
        ('Fig',2,24,215),('Fig',3,205,213),('Fig',2,364,213),('Fig',3,738,215),
        ('FoodStall',9,578,215),('Lantern',7,146,217),('Lantern',7,473,217),('Lantern',7,834,217),
        ('CangbaiGarden',5,93,320),('CangbaiGarden',5,338,321),('CangbaiGarden',5,433,321),
        ('CangbaiGarden',5,609,321),('CangbaiGarden',5,910,321),
        ('Commuter',15,541,310),('Taxi',14,932,287,True),('Taxi',14,73,286,True),
        ('Decorations',8,412,137),('Decorations',8,508,137),('Decorations',8,604,137),('Decorations',8,700,137),
        *[('CangbaiLights',20+i%2,x,479) for i,x in enumerate([40,108,170,240,297,361,408,535,577,690,752,835,870,939])]],
    'hongyadong_river': [
        ('Fig',2,5,220),('Fig',3,172,219),('Fig',2,454,215),('Fig',3,1058,219),
        ('Glow',7,322,221),('Glow',7,860,220),
        ('RiversideCart',9,261,220),('RiversideCart',11,913,220),
        ('Taxi',14,401,331),('RiversideTraffic',15,987,330),('NightCab',14,820,298,True),
        ('Trough',5,301,341),('Trough',5,389,341),('Trough',5,752,341),('Trough',5,840,341),
        *[('Strings',8,62+i*96,154) for i in range(10)],
        *[('Pendant',19,x,123) for x in [63,143,300,474,555,711,944]],
        *[('JiabinLights',20+i%2,x,491) for i,x in enumerate([49,106,176,237,312,463,503,555,595,723,753,845,921,1005,1071])]],
    'jiefangbei': [
        *[('GardenSeedlings',5,x,307) for x in (231,291,347,720,780,837)],
        ('Tree',2,19,218),('Tree',3,297,213),('Tree',2,709,212),('Tree',3,996,217),
        ('Stall',11,112,216),('Stall',9,886,214),('Flowers',5,378,226),
        ('Pepper',9,741,363),('Dessert',10,324,363),('LowerBed',5,238,362),('LowerBed',5,827,364),
        ('Lamp',7,178,216),('Lamp',7,630,218),('Lamp',7,973,221),('Lamp',7,666,363),('Lamp',7,404,363),
        ('Glimmer',8,59,144),('Glimmer',8,155,144),('Glimmer',8,251,144),
        ('Glimmer',8,772,144),('Glimmer',8,868,144),('Glimmer',8,964,144),
        *[('FlowerBeds',5,x,461) for x in (35,111,195,275,770,850,930,1008)]],
    'cq_liziba_viewpoint': [('Fig',0,17,217),('RiversideBlooms',4,166,217),('RiversideBlooms',4,389,217),('RiversideBlooms',4,294,217)],
    'cq_liziba_lift': [('StationBench',16,167,219),('StationFlowers',4,384,219)],
    'cq_liziba_stairs': [('StationBench',16,231,221),('StationFlowers',4,396,220)],
    'cq_liziba_concourse': [('StationBench',16,98,222),('StationBench',16,174,222),('StationFlowers',4,466,222)],
    'cq_liziba_platform': [('WaitingSeats',16,244,231),('WaitingSeats',16,320,231)],
    'cq_liziba_arrival': [('WaitingSeats',16,352,220),('StationFlowers',4,78,219)]
}

# NPC position is the feet, not the interaction point (which lies to the side).
# Use the project's original resident atlas. Orange = errand, blue = practice.
RESIDENTS = {
    'jiefangbei': [('Barista',170,224,5,1),('Rendezvous',466,323,13,3,'clock_story','white'),
                   ('Flowers',566,321,22,1), ('Family',801,376,10,1,'supper_guest','white'),
                   ('Child',836,379,14,1), ('Sightseer',978,369,18,2),('Visitor',224,382,20,0),
                   ('Salesman',923,233,15,1), ('Customer',266,248,19,2)],
    'jiaochangkou_upper': [('Courier',167,229,8,0,'take_list','orange'),
                           ('BookBrowser',612,229,16,2),('FruitSeller',991,230,15,1),
                           ('TaxiQueue',480,431,23,2)],
    'shibati_lower': [('Customer',235,230,4,1),('Guide',551,366,19,0,'confirm_levels','blue'),
                      ('Sister',1018,492,19,0,'side_alley','white'),('MarketBuyer',617,518,7,1)],
    'hongyadong_upper': [('CoupleLeft',419,337,13,3),('CoupleRight',452,337,6,1),
                         ('Photographer',559,388,29,0,'BalconyView','white'),
                         ('Guide',626,225,18,1)],
    'hongyadong_river': [('Vendor',207,229,30,3),('LateSupper',532,229,12,2),
                        ('Visitor',460,354,5,0),('Photographer',804,355,29,1),
                        ('Artist',1069,353,27,0,'bridge_sketch','white')]
}


def decorate(key):
    text = ''
    for i,(name,index,x,y,*flip) in enumerate(FURNITURE[key]):
        text += f'''[node name="{name}{i}" type="Sprite2D" parent="Environment"]
position = Vector2({x}, {y-48})
texture = ExtResource("Frontage")
region_enabled = true
region_rect = Rect2({index%6*96}, {index//6*96}, 96, 96)
'''
        if flip: text += 'flip_h = true\n'
        text += '\n'
    return text


def people(key):
    text = ''
    for name,x,y,row,side,*talk in RESIDENTS[key]:
        resident,row=LOCAL.get(key,{}).get(name,('',row))
        credit=f'\nmetadata/local_resident = "{resident}"' if resident else ''
        texture="LocalCast" if resident else "Crowd"
        text += f'''[node name="{name}" type="Node2D" parent="NPCs"]
position = Vector2({x}, {y}){credit}

[node name="Shadow" type="Polygon2D" parent="NPCs/{name}"]
polygon = PackedVector2Array(-11,-2,-7,-4,6,-4,11,-1,9,2,-8,2)
color = Color(0.13,0.16,0.20,0.32)

[node name="Sprite" type="Sprite2D" parent="NPCs/{name}"]
position = Vector2(0,-27)
scale = Vector2(0.5625,0.5625)
texture = ExtResource("{texture}")
region_enabled = true
region_rect = Rect2({side*64}, {row*96}, 64, 96)

'''
        if talk:
            action,kind=talk
            text+=f'''[node name="InteractionBubble" parent="NPCs/{name}" instance=ExtResource("Prompt")]
position = Vector2(0, -61)
kind = "{kind}"
dialogue_id = "chongqing.street.{action}"
interaction_offset = Vector2(0,61)
room_keys = PackedStringArray("cq_{key}")
metadata/manual_prompt = true

'''
    return text
