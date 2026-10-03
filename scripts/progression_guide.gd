extends RefCounted

static func relevant(s,side: int=0) -> Array:
	var result: Array=[]
	for b in s.entities:
		if b.owner==side and b.hp>0 and b.building and b.construction>=1 and s.buildings[b.kind].get("advance_relevant",false) and s.players[side].era<s.buildings[b.kind].get("retire_era",14) and b.kind not in result: result.append(b.kind)
	return result

static func goal(s,side: int=0) -> Dictionary:
	var p: Dictionary=s.players[side]
	var own: Array=s.entities.filter(func(e): return e.owner==side and e.hp>0)
	if p.eliminated: return {"title":"Sua civilização caiu","detail":"Use o menu para iniciar outra partida.","kind":"","page":"main"}
	if s.world_id=="earth":
		var workers: int=own.filter(func(e): return e.kind=="worker").size()
		if workers<2 and not s.has_task(side,"unit","worker"):
			return {"title":"Crie seu segundo trabalhador","detail":"Colete comida e entregue na cabana. Custo: 45 comida.","kind":"town","page":"main"}
		if not p.advance.is_empty(): return {"title":"Evolução em andamento","detail":"%ds restantes. Sua economia continua funcionando."%ceili(p.advance.remaining),"kind":"town","page":"queue"}
		if p.era<s.end_era:
			var types: Array=relevant(s,side)
			var next: Dictionary=s.eras[p.era+1]
			if types.size()<2:
				var choices: Array=s.available_buildings(side).filter(func(k): return s.buildings[k].get("advance_relevant",false) and k not in types and k not in s.Catalog.STRUCTURES)
				return {"title":"Prepare a próxima era · %d/2 construções"%types.size(),"detail":"Construa dois tipos diferentes de edifícios relevantes.","kind":choices[0] if not choices.is_empty() else "barracks","page":"build"}
			return {"title":"Avance para "+next.name,"detail":"Selecione a cidade. Confira os recursos e inicie o avanço.","kind":"town","page":"research"}
		if s.end_era<13: return {"title":"Era final desta partida","detail":"Desenvolva suas defesas e explore o mapa.","kind":"town","page":"research"}
		for item in [["cart","workshop"],["internet","electronics"],["satellite","launch_center"]]:
			if not s.milestone(side,item[0]): return {"title":s.Catalog.RECIPES[item[0]].name,"detail":"Prepare os insumos e conclua a produção indicada.","kind":item[1],"page":"production"}
		for id in ["space_robotics","space_navigation"]:
			if id not in p.techs: return {"title":s.technologies[id].name,"detail":"Pesquisa necessária para lançar sua primeira expedição.","kind":s.technologies[id].building,"page":"research"}
		return {"title":"Envie uma expedição à órbita","detail":"Até 10 trabalhadores. Leve a carga da primeira base e 40 propelente para a viagem.","kind":"launch_center","page":"journey"}
	if s.world_id=="orbit":
		if not s.milestone(side,"lunar_analysis"): return {"title":"Explore e estude a Lua","detail":"Prepare alimento, água e combustível. Envie trabalhadores à Lua e analise amostras.","kind":"habitat","page":"journey"}
		if not s.milestone(side,"lunar_return"): return {"title":"Traga as amostras da Lua","detail":"Retorne à órbita com pelo menos 40 regolito e 20 gelo na carga.","kind":"habitat","page":"journey"}
		if not s.milestone(side,"orbit2"): return {"title":"Melhore a estação · fase 2","detail":"Analise os materiais trazidos da Lua e conclua a pesquisa no habitat.","kind":"habitat","page":"production"}
		return {"title":"Escolha seu planeta","detail":"Envie 5 trabalhadores para Marte ou um dos seis novos destinos.","kind":"habitat","page":"journey"}
	if s.world_id=="moon":
		if not s.milestone(side,"lunar_analysis"): return {"title":"Analise as amostras lunares","detail":"Colete 40 regolito e 20 gelo. Pesquise no habitat.","kind":"habitat","page":"production"}
		return {"title":"Retorne com amostras à órbita","detail":"Leve 40 regolito e 20 gelo; reserve 40 propelente para o voo.","kind":"habitat","page":"journey"}
	for item in [["colony2","habitat"],["local_alloy","smelter"],["colony3","habitat"],["local_electronics","electronics"],["colony4","shipyard"]]:
		if not s.milestone(side,item[0]): return {"title":s.Catalog.RECIPES[item[0]].name,"detail":"Construa a instalação indicada e produza os insumos neste planeta.","kind":item[1],"page":"production"}
	return {"title":"Frota colonial disponível","detail":"Produza naves, explore outros planetas ou defenda suas bases.","kind":"shipyard","page":"production"}

static func checklist(s,side: int=0) -> Array:
	var rows: Array=[]
	var p: Dictionary=s.players[side]
	if s.world_id=="earth" and s.entities.filter(func(e): return e.owner==side and e.kind=="worker" and e.hp>0).size()<2 and not s.has_task(side,"unit","worker"):
		return [["Comida entregue na cabana: %d / 45"%p.resources.comida,p.resources.comida>=45],["Selecione a cabana e clique Criar trabalhador",false]]
	if s.world_id=="earth" and p.era<s.end_era:
		var next: Dictionary=s.eras[p.era+1]
		var types: Array=relevant(s,side)
		rows.append(["Cidade concluída",s.entities.any(func(e): return e.owner==side and e.kind=="town" and e.hp>0 and e.construction>=1)])
		rows.append(["Dois tipos relevantes: %d/2 · %s"%[types.size(),", ".join(types.map(func(k): return s.buildings[k].name))],types.size()>=2])
		for resource in s.scaled_cost(next.cost,s.modes[s.mode].advance_cost):
			var need: float=s.scaled_cost(next.cost,s.modes[s.mode].advance_cost)[resource]
			rows.append(["%s: %d / %d"%[resource.capitalize(),p.resources[resource],need],p.resources[resource]>=need])
		rows.append(["Tempo do avanço: %ds"%ceili(next.time*s.modes[s.mode].research_time/s.bonus(side,"research_speed")),true])
	else:
		var g:=goal(s,side)
		for id in s.Catalog.RECIPES:
			var r: Dictionary=s.Catalog.RECIPES[id]
			if r.name!=g.title: continue
			for key in r["in"]: rows.append(["%s: %d / %d"%[s.Catalog.PRODUCTS.get(key,s.Catalog.MATERIALS.get(key,{}).get("name",key.capitalize())),p.resources[key],r["in"][key]],p.resources[key]>=r["in"][key]])
			if r.has("needs"): rows.append(["Concluir "+s.Catalog.RECIPES.get(r.needs,{}).get("name",r.needs),s.milestone(side,r.needs)])
		for id in s.technologies:
			var t: Dictionary=s.technologies[id]
			if t.name!=g.title: continue
			for key in t.cost: rows.append(["%s: %d / %d"%[s.Catalog.PRODUCTS.get(key,key.capitalize()),p.resources[key],t.cost[key]],p.resources[key]>=t.cost[key]])
	return rows
