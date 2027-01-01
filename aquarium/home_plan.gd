extends RefCounted

# All inventory indices are append-only. Layouts reference these stable ids and
# tank tiers, never copies of a live tank or of the player's balance.
const NAMES=["晴川初晓","香缇花园","林间序曲","琥珀暮色"]
const WORK=[0,360,540,720]
const CORNER=[0.,6.,10.,8.]
const EXTRA=[Vector3.ZERO,Vector3(8,3,8),Vector3(12,6,13),Vector3(16,1,6)]
# Catalog id, floor centre, yaw. Room-specific structural pieces are separate.
const BUNDLES=[
	[[5,-7.,22.,90.],[0,12.,27.,180.],[29,-6.,16.,0.],[31,17.,28.,0.]],
	[[41,15.,32.,180.],[42,15.,25.,0.],[1,-7.,24.,90.],[12,15.,26.,0.],[30,24.,32.,0.],[39,-6.,16.,0.]],
	[[35,-5.,23.,0.],[36,26.,36.,0.],[33,17.,36.,0.],[38,23.,21.,0.],[4,9.,35.,180.],[0,9.,29.,0.],[40,-6.,15.,0.]],
	[[43,-7.,28.,90.],[8,-7.,20.,90.],[3,13.,32.,180.],[15,26.,29.,-55.],[14,13.,22.,0.],[4,13.,23.,0.],[37,1.,32.,0.]]
]
const TABLES=[[14.,0.,0.],[15.,4.,0.],[13.,3.,-11.],[16.,5.,14.]]
const WINGS=[[34.,0.,0.],[38.,3.,90.],[37.,3.,-18.],[39.,1.,0.]]
const SEATS=[[29.,24.,0.],[38.,29.,0.],[39.,28.,0.],[43.,26.,0.]]

static func key(s):
	return "%d/%d"%[int(s.vista),int(s.finish)]

static func migrate(s):
	s.merge({"movable_views":[]})
	for old in s.layouts.keys():
		if old.contains("/"): continue
		var dest=old+"/"+str(int(s.finish))
		if not s.layouts.has(dest): s.layouts[dest]=s.layouts[old]
		s.layouts.erase(old)
		if old in s.movable_views:
			s.movable_views.erase(old)
			s.movable_views.append(dest)
	for i in s.finishes: supply(s,i)

static func supply(s,i):
	for item in BUNDLES[i]:
		if not s.furnishings.has(item[0]): s.furnishings.append(item[0])

static func extra_cost(s,i,catalog):
	var amount=0
	if i not in s.finishes:
		for item in BUNDLES[i]:
			if item[0] not in s.furnishings: amount+=catalog[item[0]][1]
	return amount

static func template(s):
	var i=int(s.finish)
	var data={"B":TABLES[i].duplicate()}
	if s.order.size()>3: data.X=WINGS[i].duplicate()
	for item in BUNDLES[i]:
		var index=s.furnishings.find(item[0])
		data["F"+str(index)]=item.slice(1)
	# Place the long cabinets on the window side, leaving both doors open.
	var small=s.order.filter(func(k): return k<4)
	for slot in small.size():
		var k=small[slot]
		var place=(slot+[1,0,2,1][i])%3
		data["T"+str(k)]=["B",place] if slot<3 else ["X",0]
	var chair=SEATS[i]
	data.Seat=chair.duplicate()
	data.Coffee=[chair[0]-6.2,chair[1],0.]
	data.Light=[chair[0],chair[1]+6.,0.]
	data.Rug=[chair[0]-3.,chair[1],0.]
	data.Frame=[[14.,15.,14.,16.][i],0.,180.,3.4]
	return data
