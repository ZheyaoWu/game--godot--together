extends RefCounted

# Stable game measurements. Wild fish keep their identity across the trip home.
static func ensure(e,stock):
	if e.has("cm") and e.has("grams"): return
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(str(int(e.id))+"/"+str(e.get("tag",e.get("uid",""))))
	var id=int(e.id)
	var base=preload("res://fish_models.gd").cm(stock[id][0],e.female)
	var ratio=rng.randf_range(.89,1.11)
	if e.has("tag"):
		base={33:62.01,34:73.14}.get(id,base)
		ratio=e.get("stride",1.)
		if e.get("elite",false): ratio*=rng.randf_range(.98,1.06)
	e.cm=snappedf(base*ratio*(1.14 if e.get("elite",false) else 1.),.1)
	var factor={33:.0155,34:.008,30:.011,31:.013,32:.013}.get(id,.012)
	e.grams=maxf(.01,snappedf(factor*pow(e.cm,3)*rng.randf_range(.86,1.16),.01))

static func label(e):
	if not e.has("cm"): return "暂无测量"
	var weight="%.2f kg"%(e.grams/1000.) if e.grams>=1000 else "%.2f g"%e.grams
	return "%.1f cm   /   %s"%[e.cm,weight]
