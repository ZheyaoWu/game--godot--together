extends Panel
const Power=preload("res://electricity.gd")
var host
var shop
var tab=Button.new()
var days=OptionButton.new()
var scope=OptionButton.new()
var summary=Label.new()
var lines=[]
var bars=[]
var trend=Control.new()
var columns=[]
var selected_day=0
var last_day=-1
var last_tick=-1
var groups=[Power.ROOM]
var titles=["房间电器"]

func setup(gallery):
	host=gallery
	shop=gallery.shop
	shop.btn(shop.put(host.ui,tab,908,68,224,40),"用电账单",toggle)
	shop.put(host.ui,self,646,114,486,444)
	add_theme_stylebox_override("panel",shop.style("123732fc","83ad93"))
	shop.put(self,days,18,16,207,37)
	shop.put(self,scope,235,16,232,37)
	for b in [days,scope]: b.add_theme_font_size_override("font_size",16)
	scope.add_item("全屋合计")
	scope.add_item("房间电器")
	for tier in shop.state.order:
		groups.append(str(int(tier)))
		var title="%d 号缸 · %d cm"%[groups.size()-1,shop.gear.LENGTH[int(tier)]]
		titles.append(title)
		scope.add_item(title)
	days.item_selected.connect(choose_day)
	scope.item_selected.connect(func(_i): render())
	shop.caption(shop.put(self,summary,12,58,462,44),"",19,"c5f28d")
	for j in 11:
		var row=[]
		var y=105+j*25
		if j:
			var bar=shop.put(self,ColorRect.new(),17,y+2,1,21)
			bar.color=Color("437c6755")
			bars.append(bar)
		for box in [[16,139],[155,92],[247,111],[358,108]]:
			row.append(shop.caption(shop.put(self,Label.new(),box[0],y,box[1],25),"",15,"fff4d9" if j else "93cebc"))
		lines.append(row)
	shop.put(self,trend,16,261,454,119)
	shop.caption(shop.put(trend,Label.new(),0,0,454,23),"全屋用电趋势   ·   度",14,"93cebc")
	for j in 7:
		var x=3+64*j
		var column=shop.put(trend,ColorRect.new(),x+14,92,32,1)
		var value=shop.caption(shop.put(trend,Label.new(),x,66,60,22),"",13,"fff2ce")
		var day=shop.caption(shop.put(trend,Label.new(),x,94,60,23),"",13,"c0dbca")
		columns.append([column,value,day])
	shop.caption(shop.put(self,Label.new(),10,383,466,49),"日出分账 · 每度估算 %.2f 金币 · 不扣款\n只统计在线时段，保留最近 7 个有记录的游戏日"%Power.PRICE,14,"acd4c3")
	hide()

func toggle():
	visible=not visible
	if visible:
		selected_day=0
		scope.select(0)
		last_day=-1
		tick(true)

func choose_day(i):
	selected_day=days.get_item_id(i) if i else 0
	render()

func tick(force=false):
	var t=host.sky_time.playtime
	if not force and last_tick==floori(t*2.): return
	last_tick=floori(t*2.)
	var today=1+floori(t/1200.)
	var total=0.
	for loads in shop.state.get("meter_live",{}).values(): total+=Power.sum_values(loads)
	tab.text=tr("用电账单")+"    ·    %.1f W"%total
	if not visible: return
	if today!=last_day:
		last_day=today
		days.clear()
		days.add_item("今天 · 第 %d 日"%today,today)
		var history=[]
		for day in shop.state.get("meter",{}):
			if int(day)<today: history.append(int(day))
		history.sort()
		history.reverse()
		for day in history.slice(0,6): days.add_item("第 %d 日"%day,day)
		var index=days.get_item_index(selected_day) if selected_day else 0
		if index<0:
			selected_day=0
			index=0
		days.select(index)
	render()

func render():
	var archive=shop.state.get("meter",{}).get(str(selected_day if selected_day else last_day),{})
	var current=shop.state.get("meter_live",{})
	var rows=[]
	var total=0.
	var peak=.000000001
	if scope.selected==0:
		for j in groups.size():
			var key=groups[j]
			rows.append([titles[j],Power.sum_values(current.get(key,{})),Power.sum_values(archive.get(key,{}))])
	else:
		var key=groups[scope.selected-1]
		var now=current.get(key,{})
		var past=archive.get(key,{})
		var names=past.duplicate()
		if not selected_day: names.merge(now)
		for device in names:
			rows.append([device,now.get(device,0.),past.get(device,0.)])
	for row in rows:
		peak=maxf(peak,row[2])
		total+=row[2]
	summary.text="%.4f 度    ·    预计 %.3f 金币"%[total,total*Power.PRICE]
	set_row(0,["用电项目","均功率 W" if selected_day else "当前 W","用电量 / 度","电费 / 金币"])
	for j in bars.size():
		bars[j].visible=j<rows.size()
		if j>=rows.size():
			set_row(j+1,["","","",""])
			continue
		var row=rows[j]
		bars[j].size.x=452.*row[2]/peak
		set_row(j+1,[row[0],"%.1f"%(row[2]*1000./24. if selected_day else row[1]),"%.5f"%row[2],"%.4f"%(row[2]*Power.PRICE)])

	trend.visible=scope.selected==0
	if trend.visible: draw_history()

func draw_history():
	var totals=[]
	var high=.001
	for j in days.item_count:
		var record=shop.state.get("meter",{}).get(str(days.get_item_id(j)),{})
		var amount=0.
		for row in record.values(): amount+=Power.sum_values(row)
		totals.append(amount)
		high=maxf(amount,high)
	var start=floori((7-totals.size())*.5)
	for j in 7:
		var i=totals.size()-1-(j-start)
		var present=i>=0 and i<totals.size()
		for part in columns[j]: part.visible=present
		if not present: continue
		var bar=columns[j][0]
		bar.size.y=maxf(2.,48.*totals[i]/high)
		bar.position.y=92.-bar.size.y
		bar.color=Color("b4eb7b" if days.selected==i else "609d88")
		columns[j][1].text="%.2f"%totals[i]
		columns[j][1].position.y=bar.position.y-22.
		columns[j][2].text="今天" if i==0 else "第 %d 日"%days.get_item_id(i)

func set_row(index,values):
	for j in 4: lines[index][j].text=values[j]
