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
	[[41,15.,32.,180.],[42,15.,26.2,0.],[1,-7.,24.,90.],[12,35.,27.,0.],[30,23.4,32.,0.],[39,-6.,16.,0.]],
	[[35,-5.,23.,0.],[36,18.1,34.,0.],[33,2.,35.,0.],[38,12.,21.,0.],[4,9.,35.,180.],[0,9.,29.,0.],[40,-6.,15.,0.]],
	[[43,-7.,28.,90.],[8,-7.,20.,90.],[3,13.,32.,180.],[15,26.,29.,-55.],[14,13.,22.,0.],[4,13.,23.,0.],[37,1.,32.,0.]],
	[[47,24.,41.,180.],[48,24.,33.6,0.],[44,12.8,41.,180.],[45,35.2,41.,0.],[46,1.,35.,0.],[35,35.2,34.,0.],[43,-7.,35.,90.],[42,1.,29.4,0.]],
	[[41,12.,34.,90.],[47,28.,34.,-90.],[48,20.,34.,90.],[45,12.,42.2,0.],[43,-7.,34.,90.],[36,32.,45.5,0.]],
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


# Dimensions are right wall, rear wall, upper clearance and clipped corner.
const HOMES=["晴窗小筑","折庭雅居","洄游大宅"]
const SHAPES=[Vector4(132,74,25,0),Vector4(151,86,28,8),Vector4(181,100,32,0)]
const LICENSE=[0,680,1680]
const OLD_HOME=[0,1,1,1,2,1,1]

static func address(s,i,h):
	return "%d/%d/%d"%[int(s.vista),i,h]

static func key(s):
	return address(s,int(s.finish),int(s.home))

static func shape(s):
	# A hand-placed legacy layout keeps its exact walls until explicitly reset.
	if key(s) in s.old_shells:
		var i=int(s.finish)
		if i==4: return Vector4(162.,86.64,31.3824,0.)
		return Vector4(140.+EXTRA[i].x+CORNER[i],78.,25.,CORNER[i])
	return SHAPES[int(s.home)]

static func migrate(s):
	s.merge({"movable_views":[],"old_shells":[]})
	if not s.has("home"):
		s.home=OLD_HOME[int(s.finish)]
		s.home_level=2 if 4 in s.finishes or not s.river.owned.is_empty() else (1 if s.finishes.size()>1 else 0)
		s.style_levels={}
		for i in s.finishes: s.style_levels[str(i)]=s.home_level
		for old in s.layouts.keys():
			var parts=old.split("/")
			if parts.size()>2: continue
			var i=int(parts[1]) if parts.size()==2 else int(s.finish)
			var dest="%d/%d/%d"%[int(parts[0]),i,OLD_HOME[i]]
			if not s.layouts.has(dest):
				s.layouts[dest]=s.layouts[old]
				s.old_shells.append(dest)
			s.layouts.erase(old)
			if old in s.movable_views:
				s.movable_views.erase(old)
				s.movable_views.append(dest)
	s.home=int(s.home)
	s.home_level=int(s.home_level)
	for i in s.finishes: supply(s,i,int(s.style_levels[str(i)]))

# Four clear corridors: front tanks, cross aisle at z=17, the stair and
# nursery route on the right, and the rear quarantine door at x=4.
static func suite(i,h):
	var rows=BUNDLES[i].duplicate(true)
	for row in rows:
		# Keep the sideboard on the garden wall. Move the salon out of
		# the spawn aisle and towards the centre as the room grows.
		if row[1]>0.: row[1]+=h*3.
		row[2]+=5.+h*3.
		# Pull the tea setting back against the silk panel as one group.
		if h==2 and i==4 and row[0] in [47,48,44,45,35]: row[2]+=5.35
	# Each plan has its own dining axis and garden. Keep the full inventory
	# available to the editor even when a piece is stored by default.
	var dining=[[62.,35.,0.],[71.,36.,0.],[76.,42.,0.]][h]
	var turn=[0.,-5.,5.,-4.,3.,0.,-4.][i]
	rows.append([54,dining[0],dining[1],turn])
	var garden=[[85.,33.,90.],[95.,34.,90.],[108.6,31.,90.]][h]
	rows.append([53,garden[0],garden[1],garden[2]])
	rows.append([55,[58.,68.,81.][h],[67.,79.,94.][h],180.])
	var anchor=[23.,26.,29.][h]
	var rear=[63.,74.,88.][h]
	var detail=[44,52,35,8,52,52,46][i]
	var along=detail in [44,35,8,46]
	rows.append([detail,anchor+(13.2 if i==3 else 12. if i==0 else 10.2) if along else anchor,rear-1.6 if along else rear-8.2,180. if along else 0.])
	rows.append([[56,51,57,56,51,51,57][i],anchor,rear,180.])
	if h>=1:
		# A sofa facing the courtyard, backed by the display cabinet.
		var cx=68. if h==1 else 81.
		var cz=70. if h==1 else 83.
		rows.append([51,cx,cz,180.])
		rows.append([52,cx,cz-9.,0.])
		rows.append([35 if i in [1,2,4] else 44,cx+(-13.65 if h==1 else 13.65),cz-1.2,-12.])
		rows.append([57,112. if h==1 else 136.,75. if h==1 else 91.,180.])
	if h==2:
		rows.append([56,114.,94.,180.])
		rows.append([53,55.,73.,-90.])
		rows.append([55,159.,92.,180.])
		rows.append([46,123.,23.,0.])
		rows.append([52,136.,83.,0.])
		# Face the end pane. Nothing crosses the perimeter promenade.
		rows.append([[57,41,57,47,57,41,57][i],148.,16.,0.])
		rows.append([[42,52,0,48,52,42,52][i],148.,23.8,0.])
		rows.append([[33,45,35,43,37,44,35][i],161.,17.,-26.])
	return rows

static func supply(s,i,h):
	for id in missing(s,i,h): s.furnishings.append(id)

static func missing(s,i,h):
	var needed=[]
	var used={}
	for item in suite(i,h):
		var id=item[0]
		used[id]=used.get(id,0)+1
		if s.furnishings.count(id)<used[id]: needed.append(id)
	return needed

static func quote(s,i,h,catalog):
	var shell=maxi(0,LICENSE[h]-LICENSE[int(s.home_level)])
	var paid=int(s.style_levels.get(str(i),-1))
	var labor=0
	var goods=0
	if h>paid:
		labor=(WORK[i] if paid<0 else 0)+([0,245,580][h]-[0,245,580][maxi(0,paid)])
		for id in missing(s,i,h): goods+=catalog[id][1]
	return [shell,labor,goods,shell+labor+goods]

static func purchase(s,i,h,catalog):
	var price=quote(s,i,h,catalog)[3]
	if s.coins<price: return false
	s.coins-=price
	s.home=h
	s.home_level=maxi(h,s.home_level)
	s.finish=i
	if not i in s.finishes: s.finishes.append(i)
	s.style_levels[str(i)]=maxi(h,int(s.style_levels.get(str(i),-1)))
	supply(s,i,h)
	return true

static func template(s):
	var i=int(s.finish)
	var data={"B":TABLES[i].duplicate()}
	var cursor={}
	for tier in RESERVES[i]:
		data[preferred(i,tier)[0]]=stand(i,tier)
	for item in suite(i,int(s.home)):
		var index=s.furnishings.find(item[0],cursor.get(item[0],0))
		cursor[item[0]]=index+1
		data["F"+str(index)]=item.slice(1)
	var chair=[[96.,61.,0.],[110.,48.,0.],[117.,69.,0.]][int(s.home)]
	data.Seat=chair.duplicate()
	data.Coffee=[chair[0]-6.2,chair[1],0.]
	data.Light=[chair[0],chair[1]+6.,0.]
	data.Rug=[chair[0]-3.,chair[1],0.]
	data.Frame=[[14.,15.,14.,16.,24.,20.,19.][i],0.,180.,3.4]
	return data
