#!/usr/bin/env python3
"""Write the four native, editable skyline placements; map and camera stay separate."""
from pathlib import Path
from PIL import Image
from paint_chongqing_skyline import TOWERS

SCENE_ROOT=Path(__file__).resolve().parents[1]/"scenes/chapter_09_chongqing/parts"
ART="res://assets/art/props/chongqing_skyline/"
SKYLINE={
 # x is the sprite's center; y is its foot. Distance is structural (layer
 # motion, occlusion, haze) rather than a runtime noise generator.
 "jiaochangkou_upper":("day",{
    "Far":[(-22,153,"minquan_housing"),(60,148,"yuzhong_banded_hotel"),(113,140,"ridge_pencil_residence"),(186,156,"yuzhong_warehouse_block"),
           (250,151,"yuzhong_banded_hotel"),(292,144,"yuzhong_office_terraces"),(352,158,"minquan_housing"),
           (412,148,"yuzhong_banded_hotel"),(490,154,"yuzhong_warehouse_block"),(553,154,"ridge_pencil_residence"),(611,148,"yuzhong_banded_hotel"),
           (694,148,"minquan_housing"),(739,140,"yuzhong_office_terraces"),(818,145,"ridge_pencil_residence"),
           (885,157,"yuzhong_warehouse_block"),(948,142,"ridge_pencil_residence"),(1006,159,"minquan_housing"),(1072,144,"yuzhong_banded_hotel")],
    "Mid":[(14,170,"yuzhong_office_terraces"),(90,169,"minquan_housing"),(135,176,"yuzhong_warehouse_block"),
           (227,173,"ridge_pencil_residence"),(266,184,"minquan_housing"),(333,169,"yuzhong_banded_hotel"),
           (396,182,"yuzhong_office_terraces"),(464,224,"wfc_crystal"),(519,192,"yuzhong_warehouse_block"),
           (591,184,"yuzhong_office_terraces"),(659,207,"yingli_crown"),(724,178,"ridge_pencil_residence"),
           (802,177,"minquan_housing"),(849,154,"yuzhong_banded_hotel"),(924,182,"yuzhong_office_terraces"),
           (1002,179,"yuzhong_banded_hotel"),(1064,177,"minquan_housing")],
    "Near":[(-18,191,"yuzhong_warehouse_block"),(175,200,"yuzhong_banded_hotel"),(300,192,"yuzhong_warehouse_block"),
            (380,207,"minquan_housing"),(484,215,"yuzhong_banded_hotel"),
            (562,209,"minquan_housing"),(621,211,"yuzhong_warehouse_block"),(764,192,"yuzhong_banded_hotel"),
            (882,186,"yuzhong_warehouse_block"),(980,205,"minquan_housing"),(1094,201,"yuzhong_banded_hotel")],
 }),
 "shibati_lower":("day",{
    "Far":[(-20,154,"yuzhong_warehouse_block"),(36,151,"minquan_housing"),(114,156,"ridge_pencil_residence"),(151,154,"yuzhong_banded_hotel"),
           (210,155,"yuzhong_office_terraces"),(289,152,"minquan_housing"),(354,147,"yuzhong_banded_hotel"),
           (462,135,"ridge_pencil_residence"),(514,139,"yuzhong_office_terraces"),(577,149,"minquan_housing"),
           (652,151,"yuzhong_banded_hotel"),(739,153,"yuzhong_warehouse_block"),(811,169,"minquan_housing"),
           (873,166,"yuzhong_banded_hotel"),(938,163,"minquan_housing"),(1022,168,"yuzhong_office_terraces")],
    "Mid":[(17,175,"minquan_housing"),(85,178,"yuzhong_warehouse_block"),(174,178,"yuzhong_banded_hotel"),
           (267,179,"yuzhong_office_terraces"),(371,211,"wfc_crystal"),(421,170,"yuzhong_banded_hotel"),
           (576,177,"yuzhong_warehouse_block"),(618,169,"ridge_pencil_residence"),(668,172,"yuzhong_office_terraces"),
           (760,175,"minquan_housing"),(844,181,"ridge_pencil_residence"),(973,193,"yuzhong_warehouse_block")],
    "Near":[(-22,196,"minquan_housing"),(111,205,"yuzhong_warehouse_block"),(180,199,"minquan_housing"),
            (307,210,"yuzhong_banded_hotel"),(454,210,"yuzhong_warehouse_block"),(542,208,"minquan_housing"),
            (703,216,"yuzhong_warehouse_block"),(815,216,"minquan_housing"),(1098,225,"yuzhong_warehouse_block")],
 }),
 "hongyadong_upper":("dusk",{
    "Far":[(-30,178,"yuzhong_warehouse_block"),(25,161,"ridge_pencil_residence"),(73,147,"yuzhong_banded_hotel"),(145,151,"minquan_housing"),
           (205,164,"yuzhong_office_terraces"),(266,165,"ridge_pencil_residence"),(322,160,"yuzhong_banded_hotel"),
           (374,165,"yuzhong_warehouse_block"),(438,155,"minquan_housing"),(472,155,"yuzhong_banded_hotel"),
           (534,130,"yuzhong_office_terraces"),(617,151,"yuzhong_banded_hotel"),(659,148,"ridge_pencil_residence"),
           (727,150,"yuzhong_office_terraces"),(796,153,"ridge_pencil_residence"),(891,170,"minquan_housing"),(928,155,"yuzhong_banded_hotel")],
    "Mid":[(43,190,"yuzhong_office_terraces"),(125,231,"wfc_crystal"),(176,184,"minquan_housing"),(250,181,"yuzhong_banded_hotel"),
           (341,184,"yuzhong_office_terraces"),(400,180,"yuzhong_warehouse_block"),(469,179,"yuzhong_banded_hotel"),
           (560,207,"yingli_crown"),(615,187,"minquan_housing"),(671,187,"yuzhong_banded_hotel"),
           (742,191,"yuzhong_office_terraces"),(819,182,"yuzhong_banded_hotel"),(887,195,"minquan_housing"),
           (956,184,"yuzhong_office_terraces")],
    "Near":[(-28,200,"minquan_housing"),(44,207,"yuzhong_warehouse_block"),(207,200,"yuzhong_banded_hotel"),
            (305,204,"yuzhong_warehouse_block"),(389,205,"minquan_housing"),(491,207,"yuzhong_warehouse_block"),
            (626,214,"yuzhong_warehouse_block"),(704,211,"minquan_housing"),(840,200,"yuzhong_warehouse_block"),
            (921,200,"yuzhong_banded_hotel"),(1013,197,"minquan_housing")],
 }),
 "hongyadong_river":("dusk",{
    "Far":[(-4,187,"yuzhong_warehouse_block"),(51,181,"yuzhong_banded_hotel"),(122,176,"minquan_housing"),
           (207,156,"yuzhong_office_terraces"),(273,157,"yuzhong_banded_hotel"),(318,160,"ridge_pencil_residence"),
           (375,157,"minquan_housing"),(444,164,"yuzhong_warehouse_block"),(499,161,"yuzhong_banded_hotel"),(568,161,"yuzhong_office_terraces"),
           (670,170,"yuzhong_warehouse_block"),(741,173,"jiangbei_low_riverfront"),(793,177,"jiangbei_cluster_residence"),
           (879,179,"jiangbei_waterfront_office"),(953,178,"jiangbei_cluster_residence"),(1033,172,"jiangbei_low_riverfront")],
    "Mid":[(19,190,"yuzhong_banded_hotel"),(105,194,"yuzhong_office_terraces"),(196,211,"wfc_crystal"),(268,185,"yuzhong_banded_hotel"),
           (339,184,"yuzhong_office_terraces"),(426,212,"yingli_crown"),(524,187,"yuzhong_warehouse_block"),
           (612,190,"yuzhong_office_terraces"),(687,203,"minquan_housing"),
           (805,178,"jiangbei_low_riverfront"),(867,192,"jiangbei_waterfront_office"),
           (928,187,"northbank_finance"),(987,190,"jiangbei_cluster_residence"),(1087,196,"northbank_finance")],
    "Near":[(49,214,"minquan_housing"),(150,203,"yuzhong_warehouse_block"),(292,204,"minquan_housing"),
            (375,211,"yuzhong_warehouse_block"),(584,205,"yuzhong_banded_hotel"),(695,212,"yuzhong_warehouse_block"),
            (858,203,"jiangbei_low_riverfront"),(949,206,"jiangbei_cluster_residence"),(1025,212,"jiangbei_waterfront_office")],
 }),
}

MODULATE={
    "day":{"Far":"Color(0.63, 0.76, 0.78, 0.64)","Mid":"Color(0.79, 0.88, 0.89, 0.92)","Near":"Color(0.93, 0.95, 0.94, 1)"},
    "dusk":{"Far":"Color(0.67, 0.74, 0.91, 0.64)","Mid":"Color(0.83, 0.88, 1, 0.97)","Near":"Color(0.93, 0.94, 1, 1)"},
}


def distance_asset(mood, ref):
    # Native pixel footprints, not fractional engine scale. A distant residential
    # floor should use less than one fifth of the street-level shop-floor pitch.
    home=SCENE_ROOT.parents[2]/"assets/art/props/chongqing_skyline"/mood
    src=Image.open(home/(ref+".png")).convert("RGBA")
    size=tuple(max(1,(v*11+8)//16) for v in src.size)
    out=src.resize(size,Image.Resampling.BOX)
    out.putalpha(out.getchannel("A").point(lambda a:255 if a>=128 else 0))
    target=home/("far_"+ref+".png")
    if not target.exists() or Image.open(target).convert("RGBA").tobytes()!=out.tobytes():
        out.save(target,optimize=True)
    return size


def build(area,mood,layout):
    use=sorted({ref for layer in layout.values() for _,_,ref in layer})
    data=['[gd_scene format=3]','',
          '[ext_resource type="Script" path="res://scripts/chapter_09_chongqing/skyline_parallax.gd" id="Parallax"]']
    far={ref:distance_asset(mood,ref) for _,_,ref in layout["Far"]}
    for ref in use:
        data.append(f'[ext_resource type="Texture2D" path="{ART}{mood}/{ref}.png" id="{ref}"]')
    for ref in sorted(far):
        data.append(f'[ext_resource type="Texture2D" path="{ART}{mood}/far_{ref}.png" id="far_{ref}"]')
    data.extend(('', '[node name="SkylineAssets" type="Node2D"]',
                 'texture_filter = 1','script = ExtResource("Parallax")',''))
    for band,placements in layout.items():
        data.extend((f'[node name="{band}" type="Node2D" parent="."]',
                     f'modulate = {MODULATE[mood][band]}',''))
        for n,(x,y,ref) in enumerate(placements,1):
            t=TOWERS[ref]
            w,h=far[ref] if band=="Far" else (t.width,t.height)
            tex=("far_" if band=="Far" else "")+ref
            name=ref.title().replace("_","")
            # floor() is explicit. Centering at half-odd dimensions would
            # blur the parallax silhouette or move the feet 1 px on phones.
            data.extend((f'[node name="{name}{n:02d}" type="Sprite2D" parent="{band}"]',
                         f'position = Vector2({x-w//2}, {y-h+2})',
                         'centered = false',f'texture = ExtResource("{tex}")',''))
    (SCENE_ROOT/(area+"_skyline.tscn")).write_text("\n".join(data))


if __name__=="__main__":
    for area,(mood,layout) in SKYLINE.items():
        build(area,mood,layout)
