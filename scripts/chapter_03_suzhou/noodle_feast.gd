extends Control
## Single 640x360 composition built from editable layers. Only poses and props
## animate; the player may advance anytime without changing the order result.
var elapsed := 0.0

func _ready() -> void:
	$Tao.texture = $Tao.texture.duplicate()
	pose_at(0.0)

func _process(delta: float) -> void:
	elapsed = minf(elapsed+delta,3.8)
	pose_at(elapsed)
	if elapsed>=3.8:
		set_process(false)

func pose_at(seconds: float) -> void:
	var phase := int(seconds*5)%3
	var slurp := (seconds>=.38 and seconds<.94) or (seconds>=1.48 and seconds<2.08)
	var smile := not slurp and (seconds>=2.12 or seconds<.40)
	var atlas := $Tao.texture as AtlasTexture
	atlas.region.position.x = (384.0 if slurp else (128.0 if smile else 0.0))
	$Tao.position.y = 34.0 + (6.0 if slurp else 0.0)
	$Chopsticks.position.y = 168.0 + ((3.0*phase) if slurp else 14.0)
	$Noodles.visible=slurp
	$Noodles.position.y=172.0+float(phase*4)
	$TaoBowl.visible=seconds<2.28
	$Steam.visible=$TaoBowl.visible and phase!=2
	$Steam.position.y=184.0-float(phase*3)
	$EmptyOne.visible=seconds>=1.04
	$EmptyTwo.visible=seconds>=2.25
