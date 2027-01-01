extends RefCounted

# All inventory indices are append-only. Layouts reference these stable ids and
# tank tiers, never copies of a live tank or of the player's balance.
const NAMES=["晴川初晓","香缇花园","林间序曲","琥珀暮色","云栖星河","深蓝回响","翡翠夜曲"]
const WORK=[0,360,540,720,920,1050,1180]
const CORNER=[0.,6.,10.,8.,0.,0.,13.]
const EXTRA=[Vector3.ZERO,Vector3(8,3,8),Vector3(12,6,13),Vector3(16,1,6),Vector3(86,24,40),Vector3(28,12,24),Vector3(22,7,19)]
# Catalog id, floor centre, yaw. Room-specific structural pieces are separate.
const BUNDLES=[
	[[5,-7.,22.,90.],[0,12.,27.,180.],[29,-6.,16.,0.],[31,17.,28.,0.]],
	[[41,15.,32.,180.],[42,15.,25.,0.],[1,-7.,24.,90.],[12,35.,27.,0.],[30,24.,32.,0.],[39,-6.,16.,0.]],
	[[35,-5.,23.,0.],[36,26.,36.,0.],[33,17.,36.,0.],[38,12.,21.,0.],[4,9.,35.,180.],[0,9.,29.,0.],[40,-6.,15.,0.]],
	[[43,-7.,28.,90.],[8,-7.,20.,90.],[3,13.,32.,180.],[15,26.,29.,-55.],[14,13.,22.,0.],[4,13.,23.,0.],[37,1.,32.,0.]],
	[[47,24.,41.,180.],[48,24.,32.,0.],[44,12.,41.,180.],[45,36.,41.,0.],[46,0.,26.,0.],[35,40.,24.,0.],[43,-7.,35.,90.],[42,4.,32.,0.]],
	[[41,5.,34.,90.],[47,35.,34.,-90.],[48,20.,34.,0.],[45,5.,44.,0.],[43,-7.,34.,90.],[36,36.,46.,0.]],
	[[49,19.,30.,0.],[50,14.,24.,0.],[50,19.,24.,0.],[50,24.,24.,0.],[43,-7.8,33.,90.],[41,35.,35.,-90.],[46,35.,44.,0.],[33,-6.,23.,0.]]
]
const OLD_TABLES=[[14.,0.,0.],[15.,4.,0.],[13.,3.,-11.],[16.,5.,14.],[15.,4.,-9.],[20.,2.,0.],[13.,5.,16.]]
const OLD_WINGS=[[34.,0.,0.],[38.,3.,90.],[37.,3.,-18.],[39.,1.,0.],[37.,4.,0.],[41.,4.,0.],[36.,2.,-16.]]
# Keep the entire entrance aisle clear. The main bench has three 10-unit bays.
const TABLES=[[14.,0.,0.],[15.,.8,0.],[14.,.6,0.],[16.,1.,0.],[15.,.7,0.],[18.,1.,0.],[14.,.5,0.]]
const WINGS=[[35.,0.,0.],[37.,.8,0.],[36.,.6,0.],[38.,1.,0.],[37.,.7,0.],[41.,1.,0.],[36.,.5,0.]]
const RESERVES=[[4],[3,4],[3,5],[4,5],[3,4,5,6],[3,5,6],[3,4,6]]
const BAYS=[54.,73.,99.]
static func preferred(style,tier):
	if tier<3:
		return ["B",(tier+[1,0,2,1,2,0,1][style])%3]
	return ["X" if tier==3 else "D"+str(tier),0]

static func stand(style,tier):
	return WINGS[style].duplicate() if tier==3 else [BAYS[tier-4],TABLES[style][1]+.86,0.]
const SEATS=[[29.,24.,0.],[38.,29.,0.],[39.,28.,0.],[43.,26.,0.],[52.,33.,0.],[54.,41.,0.],[51.,26.,0.]]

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
	for id in missing(s,i): s.furnishings.append(id)

static func missing(s,i):
	var needed=[]
	var used={}
	for item in BUNDLES[i]:
		var id=item[0]
		used[id]=used.get(id,0)+1
		if s.furnishings.count(id)<used[id]: needed.append(id)
	return needed

static func extra_cost(s,i,catalog):
	var amount=0
	if i not in s.finishes:
		for id in missing(s,i): amount+=catalog[id][1]
	return amount

static func template(s):
	var i=int(s.finish)
	var data={"B":TABLES[i].duplicate()}
	var cursor={}
	for tier in RESERVES[i]:
		data[preferred(i,tier)[0]]=stand(i,tier)
	for item in BUNDLES[i]:
		var index=s.furnishings.find(item[0],cursor.get(item[0],0))
		cursor[item[0]]=index+1
		data["F"+str(index)]=item.slice(1)
	var chair=SEATS[i]
	data.Seat=chair.duplicate()
	data.Coffee=[chair[0]-6.2,chair[1],0.]
	data.Light=[chair[0],chair[1]+6.,0.]
	data.Rug=[chair[0]-3.,chair[1],0.]
	data.Frame=[[14.,15.,14.,16.,24.,20.,19.][i],0.,180.,3.4]
	return data
