"""Author the original Horizontes roster. No game files from Empire Earth are used."""
import json
from pathlib import Path
from copy import deepcopy

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT.parent / 'horizontes-0.4' / 'data'
def read(name): return json.loads((BASE / f'{name}.json').read_text(encoding='utf-8-sig'))
def write(name, value): (ROOT/'data'/f'{name}.json').write_text(json.dumps(value,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')

epoch_names = ['Pré-História','Idade da Pedra','Idade do Cobre','Idade do Bronze','Antiguidade Tardia','Idade Média','Renascimento','Era Imperial','Era Industrial','Era das Grandes Guerras I','Era das Grandes Guerras II','Era Contemporânea','Era Digital','Era Nanotecnológica']
themes = ['Fogo e sobrevivência','Aldeias e defesa','Agricultura e metalurgia','Cidades e exércitos','Fortificações e grandes reinos','Cavalaria e cerco','Pólvora e navegação','Mosquetes e expansão','Indústria e artilharia','Blindados e aviação','Guerra mecanizada','Jatos, mísseis e helicópteros','Robótica e energia','Máquinas autônomas e nanotecnologia']
food_costs = [0,140,220,320,440,590,760,980,1260,1600,2020,2520,3100,3800]
eras=[]
for i,name in enumerate(epoch_names):
    price={} if i==0 else {'comida':food_costs[i], 'madeira':70+i*35} if i<3 else {'comida':food_costs[i],'ouro':round(food_costs[i]*.43)}
    if i>=8: price['ferro']=round(food_costs[i]*.23)
    eras.append({'id':i,'name':name,'theme':themes[i], 'cost':price,'time':0 if i==0 else 16+i*6,'basic_techs':[], 'starting_multiplier':1,'building_strength':[1,1.12,1.3,1.5,1.7,2,2.35,2.8,3.4,4.3,5.2,6.6,8.2,10][i], 'visual_phase':0 if i<2 else 1 if i<4 else 2 if i<6 else 3 if i<9 else 4 if i<11 else 5 if i<12 else 6})

old=read('units'); units={}; lines={}
def line(key,label,building,template,entries,retire=14,model=None,extra=None):
    ids=[]
    for ident,name,era in entries:
        item=deepcopy(old[template]); item.update(name=name,era=era,line=key,retire_era=retire,upgrade_to='',civilization='shared',building=building,model=model or template)
        item['hp']=round(item['hp']*(.82+era*.14))
        item['damage']=round(item['damage']*(.85+era*.15))
        item['production_time']=round(item['production_time']*(1+era*.025),1)
        item['cost']={r:round(v*(.9+era*.13)) for r,v in item['cost'].items()}
        item['tags']=list(dict.fromkeys(item['tags']+['line_'+key]))
        if item['range']>50: item['range']=round(item['range']*(.92+era*.025))
        if extra: item.update(deepcopy(extra))
        units[ident]=item; ids.append(ident)
    for a,b in zip(ids,ids[1:]): units[a]['upgrade_to']=b
    lines[key]={'name':label,'building':building,'units':ids,'retire_era':retire,'upgrade_multiplier':4.2,'improvement_budget':8}

units['worker']=deepcopy(old['worker']); units['worker'].update(retire_era=14,model='worker',building='town',line='workers'); units['worker']['tags'].append('line_workers')
line('melee','Infantaria de choque','barracks','swordsman', [('clubman','Guerreiro de clava',0),('stone_warrior','Guerreiro de pedra',1),('axeman','Guerreiro de machado',2),('swordsman','Espadachim de bronze',3),('sword_guard','Guarda de espada',4),('man_at_arms','Homem de armas',5)],7)
line('spears','Infantaria de haste','barracks','spearman',[('spearman','Lanceiro',1),('copper_spear','Lanceiro de cobre',2),('bronze_spear','Lanceiro de bronze',3),('heavy_spear','Guarda de lança',4),('pikeman','Piqueiro',5),('halberdier','Alabardeiro',6)],9)
line('bows','Atiradores antigos','archery','archer',[('slinger','Fundibulário',0),('archer','Arqueiro',1),('composite_archer','Arqueiro de arco composto',2),('longbow','Arqueiro veterano',3),('warbow','Arqueiro de guerra',4),('crossbow','Besteiro',5),('arbalest','Besteiro de arbalesta',6)],7)
line('cavalry','Cavalaria de choque','stable','rider',[('rider','Cavaleiro tribal',2),('charioteer','Cavaleiro de lança',3),('heavy_rider','Cavaleiro pesado',4),('knight','Cavaleiro de armadura',5),('lancer','Lanceiro montado',6),('cuirassier','Couraceiro',7),('hussar','Hussardo',8)],9)
line('mounted_ranged','Cavalaria de tiro','stable','rider',[('horse_archer','Arqueiro montado',3),('mounted_bow','Arqueiro montado veterano',4),('mounted_crossbow','Besteiro montado',5),('dragoon','Dragão',6),('carabineer','Carabineiro',7),('mounted_rifle','Fuzileiro montado',8)],9,extra={'range':125,'attack':'piercing','damage':16,'tags':['cavalry','ranged_infantry','line_mounted_ranged'],'target_multipliers':{}})
line('rams','Aríetes','workshop','ram',[('ram','Aríete',2),('heavy_ram','Aríete reforçado',4)],7)
line('catapults','Cerco mecânico','workshop','trebuchet',[('catapult','Catapulta',3),('onager','Onagro',4),('trebuchet','Trabuco',5)],8)
line('firearms','Infantaria de fogo','barracks','rifleman',[('arquebus','Arcabuzeiro',6),('musketeer','Mosqueteiro',7),('rifleman','Fuzileiro',8),('bolt_rifle','Infantaria de trincheira',9),('automatic_rifle','Infantaria automática',10),('modern_infantry','Infantaria contemporânea',11),('energy_infantry','Infantaria de energia',12),('nano_infantry','Infantaria assistida',13)])
line('artillery','Artilharia','workshop','field_gun',[('bombard','Bombarda',6),('cannon','Canhão de campanha',7),('field_gun','Artilharia industrial',8),('heavy_field_gun','Canhão pesado',9),('howitzer','Obuseiro',10),('mobile_howitzer','Obuseiro autopropulsado',11),('smart_artillery','Artilharia guiada',12),('energy_artillery','Artilharia eletromagnética',13)])
line('anti_tank','Antiblindados','barracks','anti_tank',[('anti_tank','Fuzil antitanque',9),('bazooka','Equipe de foguetes',10),('missile_team','Equipe de mísseis',11),('rail_team','Equipe eletromagnética',12),('nano_lancer','Equipe de ruptura',13)])
line('anti_air','Defesa antiaérea','factory','anti_air',[('anti_air','Artilharia antiaérea',9),('flak','Bateria antiaérea',10),('missile_aa','Defesa de mísseis',11),('laser_aa','Defesa a laser',12),('pulse_aa','Defesa de pulsos',13)])
line('armor','Blindados','factory','tank',[('tank','Tanque inicial',9),('medium_tank','Tanque de batalha',10),('main_tank','Tanque contemporâneo',11),('coil_tank','Tanque eletromagnético',12),('grav_tank','Blindado de suspensão',13)])
line('recon','Reconhecimento mecanizado','factory','scout_car',[('scout_car','Carro de reconhecimento',9),('armored_car','Carro blindado',10),('recon_car','Veículo de reconhecimento',11),('drone_rover','Veículo autônomo',12),('recon_hover','Explorador de suspensão',13)])
line('mechs','Robótica de combate','cyber_factory','main_tank',[('assault_mech','Autômato de assalto',12),('nano_mech','Autômato adaptativo',13)],model='mech',extra={'tags':['machine','tank','line_mechs'],'population':3})
line('siege_mechs','Robótica de artilharia','cyber_factory','howitzer',[('siege_mech','Autômato de artilharia',12),('nano_siege','Autômato de longo alcance',13)],model='mech',extra={'tags':['machine','artillery','siege','line_siege_mechs'],'population':3})
line('support_mechs','Robótica de apoio','cyber_lab','modern_infantry',[('support_mech','Autômato de manutenção',12),('nano_support','Autômato restaurador',13)],model='mech',extra={'tags':['machine','support','line_support_mechs'],'damage':0,'abilities':['heal','shield'],'power_max':100,'power_regen':2.0,'population':2})
line('ships','Navios de combate','dock','galley',[('galley','Galé',1),('war_galley','Galé de guerra',2),('trireme','Navio de remos',3),('dromon','Galé reforçada',4),('warship','Navio medieval',5),('caravel','Caravela de guerra',6),('galleon','Galeão',7),('frigate','Fragata a vela',8),('destroyer','Contratorpedeiro',9),('modern_destroyer','Contratorpedeiro oceânico',10),('missile_destroyer','Escolta de mísseis',11),('stealth_destroyer','Escolta furtiva',12),('energy_frigate','Fragata de energia',13)],extra={'sonar':200})
line('heavy_ships','Navios pesados','dock','cruiser',[('ironclad','Encouraçado inicial',8),('battleship','Navio de linha',9),('cruiser','Cruzador',10),('missile_cruiser','Cruzador de mísseis',11),('stealth_cruiser','Cruzador furtivo',12),('arsenal_ship','Navio arsenal',13)])
line('submarines','Submarinos','naval_yard','submarine',[('submarine','Submarino inicial',9),('hunter_sub','Submarino caçador',10),('nuclear_sub','Submarino de longo alcance',11),('stealth_sub','Submarino furtivo',12),('nano_sub','Submarino adaptativo',13)])
line('transports','Transportes navais','dock','transport',[('transport','Transporte de tropas',1),('modern_transport','Transporte motorizado',9),('hover_transport','Transporte rápido',12)])
line('fishing','Pesca','dock','fishing_boat',[('fishing_boat','Barco de pesca',1),('fishing_trawler','Pesqueiro industrial',8)],extra={'damage':0})
line('carriers','Porta-aviões','naval_yard','carrier',[('carrier','Porta-aviões',10),('fleet_carrier','Porta-aviões de esquadra',11),('drone_carrier','Porta-drones',12),('advanced_carrier','Porta-aviões avançado',13)])
line('fighters','Caças','airport','fighter',[('fighter','Caça inicial',9),('prop_fighter','Caça de hélice',10),('jet','Caça a jato',11),('stealth_fighter','Caça furtivo',12),('advanced_fighter','Caça de nova geração',13)])
line('bombers','Bombardeiros','airport','bomber',[('bomber','Bombardeiro inicial',9),('heavy_bomber','Bombardeiro pesado',10),('modern_bomber','Bombardeiro a jato',11),('stealth_bomber','Bombardeiro furtivo',12),('plasma_bomber','Bombardeiro avançado',13)])
line('helicopters','Apoio aéreo','airport','fighter',[('gunship','Helicóptero de ataque',11),('attack_drone','Drone de ataque',12),('nano_drone','Drone adaptativo',13)],model='helicopter',extra={'targets':['land','sea','air'],'attack':'high_explosive','range':150,'tags':['aircraft','helicopter','line_helicopters']})
line('strategic_air','Aviação estratégica','airport','bomber',[('strategic_bomber','Bombardeiro estratégico',10),('strategic_jet','Bombardeiro estratégico a jato',11),('strategic_drone','Plataforma estratégica',12)],extra={'population':4,'damage':190,'aoe':105,'cadence':12,'cost':{'comida':320,'ouro':360,'ferro':280}})
line('healers','Medicina','hospital','worker',[('healer','Curador',2),('physician','Médico',5),('medic','Médico de campanha',9),('advanced_medic','Médico avançado',12)],model='healer',extra={'damage':0,'abilities':['heal'],'power_max':100,'power_regen':3.0,'tags':['support','infantry','line_healers']})
line('priests','Conversão','temple','worker',[('priest','Sacerdote',0),('scholar_priest','Missionário',5),('diplomat','Mediador',9)],model='priest',extra={'damage':0,'abilities':['convert'],'power_max':100,'power_regen':2.0,'tags':['support','infantry','line_priests'],'cost':{'comida':70,'ouro':85}})
line('prophets','Poderes territoriais','temple','worker',[('prophet','Oráculo',1),('sage','Sábio',6),('storm_operator','Operador climático',12)],model='priest',extra={'damage':0,'abilities':['calamity'],'power_max':150,'power_regen':1.5,'tags':['support','infantry','line_prophets'],'cost':{'comida':90,'ouro':130}})
line('commanders','Liderança de combate','town','swordsman',[('commander','Comandante',2),('field_commander','Comandante de campanha',9),('future_commander','Comandante integrado',12)],model='leader',extra={'unique':True,'population':2,'tags':['leader','infantry','line_commanders'],'aura':{'radius':150,'effects':[{'stat':'received_damage','multiplier':.88}]},'cost':{'comida':200,'ouro':200}})
line('strategists','Liderança de apoio','town','worker',[('strategist','Estrategista',2),('field_strategist','Estrategista de campanha',9),('future_strategist','Estrategista integrado',12)],model='leader',extra={'unique':True,'damage':0,'population':2,'abilities':['heal'],'power_max':120,'power_regen':3.0,'tags':['leader','support','line_strategists'],'aura':{'radius':150,'effects':[{'stat':'speed','multiplier':1.08}]},'cost':{'comida':170,'ouro':220}})
for u in units.values():
    if u['domain']=='air': u['mission_seconds']=max(35,u.get('mission_seconds',65)); u['service_seconds']=12
    if u.get('model')=='rifleman': u['model']='firearms'

buildings=read('buildings')
for key,item in buildings.items(): item['production']=[]; item['retire_era']=14; item['description']=''
def building(key,name,template,era,**changes):
    item=deepcopy(buildings[template]); item.update(name=name,era=era,**changes); buildings[key]=item
buildings['stable']['era']=2; buildings['stable']['retire_era']=9
buildings['workshop']['era']=2; buildings['factory']['era']=9; buildings['airport']['era']=9; buildings['dock']['era']=1; buildings['academy']['era']=2
building('archery','Campo de tiro','barracks',0,retire_era=7,cost={'madeira':100,'pedra':25})
building('settlement','Assentamento','town',0,hp=650,cost={'madeira':120},build_time=24,tags=['building','dropoff'],advance_relevant=False,description='Depósito de recursos. Estabeleça trabalhadores permanentes para transformar em cidade.')
building('granary','Celeiro','house',2,hp=500,cost={'madeira':100},tags=['building','dropoff'],description='Recebe colheitas e melhora a agricultura dos campos próximos.')
building('farm','Fazenda','house',2,hp=220,radius=27,cost={'madeira':65},tags=['building','farm'],description='Fonte renovável de comida. Selecione um trabalhador e clique com o botão direito para cultivar.')
building('temple','Templo','academy',0,hp=650,cost={'madeira':110,'pedra':60},production=[],description='Produz especialistas e protege a região contra calamidades.')
building('hospital','Hospital','academy',2,hp=550,cost={'madeira':100,'ouro':70},description='Cura unidades terrestres próximas. Produz médicos.')
building('fortress','Fortaleza','tower',1,hp=1800,radius=44,cost={'madeira':180,'pedra':260},build_time=45,damage=20,range=170,transport_capacity=24,description='Protege uma guarnição. Unidades abrigadas continuam contando na população.')
building('gate','Portão','wall',1,hp=900,radius=18,cost={'madeira':35,'pedra':80},description='Abra ou feche para controlar a passagem. O portão aberto pode ser atravessado por qualquer unidade.')
building('naval_yard','Estaleiro','dock',9,hp=1200,cost={'madeira':220,'pedra':150,'ferro':100},description='Produz submarinos e porta-aviões. Repara embarcações próximas.')
building('cyber_factory','Fábrica robótica','factory',12,hp=1200,cost={'madeira':250,'ouro':170,'ferro':240},description='Produz máquinas autônomas de combate e de artilharia.')
building('cyber_lab','Laboratório avançado','academy',12,hp=950,cost={'madeira':200,'ouro':220,'ferro':180},description='Produz robôs de apoio e pesquisa tecnologias avançadas.')
building('wonder','Monumento','academy',3,hp=2400,radius=48,cost={'madeira':1600,'pedra':1800,'ouro':1500},build_time=160,advance_relevant=False,tags=['building','wonder'],description='Amplia a economia e a visão. Se a vitória por monumento estiver ativada, mantenha-o por 6 minutos.')
for key,info in lines.items(): buildings[info['building']]['production'].extend(info['units'])
buildings['town']['production'].insert(0,'worker')
buildings['barracks']['description']='Infantaria de choque, lanças e armas de fogo. As linhas antigas têm períodos de uso diferentes.'
buildings['town']['description']='Cria trabalhadores, pesquisa economia e avança de era. Casas próximas fortalecem a moral.'
buildings['academy']['description']='Pesquisa visão, defesa, construção e tecnologias estratégicas.'
buildings['house']['description']='Fortalece a moral perto de uma cidade. Não aumenta o limite de população.'
buildings['dock']['description']='Produz barcos e navios de superfície. Repara embarcações próximas.'

techs={}
def tech(key,name,era,place,price,time,effects,requires=None):
    techs[key]={'name':name,'era':era,'building':place,'cost':price,'time':time,'effects':effects,'requires':requires or []}
for tier,epoch in enumerate([1,3,5,7,9,11,13],1):
    tech(f'gather_{tier}',f'Ferramentas de trabalho {tier}',epoch,'town',{'madeira':55+tier*30,'ouro':25+tier*22},14+tier*4,[{'stat':'gather','multiplier':1.12}],[] if tier==1 else [f'gather_{tier-1}'])
    tech(f'carrying_{tier}',f'Transporte de cargas {tier}',epoch,'town',{'madeira':65+tier*22,'ouro':30+tier*17},16+tier*3,[{'stat':'carry','multiplier':1.18}],[] if tier==1 else [f'carrying_{tier-1}'])
for tier,epoch in enumerate([2,4,6,8,10,12],1):
    tech(f'farming_{tier}',f'Técnicas agrícolas {tier}',epoch,'granary',{'madeira':60+tier*35,'ouro':30+tier*20},18+tier*4,[{'stat':'gather','resource':'farm','multiplier':1.2}],[] if tier==1 else [f'farming_{tier-1}'])
    tech(f'architecture_{tier}',f'Engenharia de construção {tier}',epoch,'academy',{'pedra':70+tier*35,'ouro':40+tier*25},20+tier*4,[{'stat':'hp','tag':'building','multiplier':1.12},{'stat':'build_speed','multiplier':1.1}],[] if tier==1 else [f'architecture_{tier-1}'])
    tech(f'vision_{tier}',f'Observação e comunicações {tier}',epoch,'academy',{'madeira':60+tier*25,'ouro':50+tier*20},18+tier*4,[{'stat':'vision','multiplier':1.08}],[] if tier==1 else [f'vision_{tier-1}'])
    tech(f'healing_{tier}',f'Medicina e manutenção {tier}',epoch,'hospital',{'comida':80+tier*30,'ouro':50+tier*22},22+tier*3,[{'stat':'healing','multiplier':1.18}],[] if tier==1 else [f'healing_{tier-1}'])
tech('faith_defense','Coesão social',2,'temple',{'comida':120,'ouro':100},28,[{'stat':'conversion_resistance','multiplier':1.5}])
tech('conversion_buildings','Influência territorial',5,'temple',{'ouro':230,'pedra':150},40,[])
tech('fortifications','Defesa de posição',4,'academy',{'pedra':180,'ouro':100},30,[{'stat':'received_damage','tag':'fortification','multiplier':.88}])
tech('sonar','Detecção submarina',9,'naval_yard',{'ferro':170,'ouro':150},35,[{'stat':'sonar','multiplier':1.3}])
tech('flight_endurance','Autonomia de voo',9,'airport',{'ferro':130,'ouro':160},32,[{'stat':'mission','tag':'aircraft','multiplier':1.25}])
tech('advanced_flight','Sistemas de navegação aérea',11,'airport',{'ferro':240,'ouro':250},45,[{'stat':'mission','tag':'aircraft','multiplier':1.2}],['flight_endurance'])
tech('robot_recovery','Manutenção robótica avançada',12,'cyber_lab',{'ferro':260,'ouro':280},48,[{'stat':'healing','tag':'machine','multiplier':1.4}])
tech('energy_shields','Escudos de contenção',12,'cyber_lab',{'ferro':280,'ouro':310},50,[])
tech('nano_defense','Defesa adaptativa',13,'cyber_lab',{'ferro':350,'ouro':360},55,[{'stat':'received_damage','multiplier':.92}],['energy_shields'])
for era in eras:
    era['basic_techs']=[key for key,t in techs.items() if t['era']<era['id'] and key.startswith(('gather_','carrying_','farming_','architecture_','vision_','healing_'))]

civs=read('civilizations')
def civ(key,name,description,bonuses,palette):
    civs[key]={'name':name,'description':description,'bonuses':bonuses,'palette':palette,'visual_lineage':[]}
def bonus(stat,mult,tag='',resource=''):
    out={'stat':stat,'multiplier':mult}
    if tag: out['tag']=tag
    if resource: out['resource']=resource
    return out
civs['british']['description']='Madeira, infantaria de tiro e marinha resistente; cavalaria e veículos leves mais caros.'
civs['japanese']['description']='Infantaria rápida, produção disciplinada e pesca; cerco mais caro.'
civ('greek','Helênica','Pesquisa eficiente e infantaria de haste resistente.',[bonus('research_speed',1.12),bonus('hp',1.1,'spear')],'mediterranean')
civ('roman','Itálica','Construção ágil e infantaria de choque resistente.',[bonus('build_speed',1.12),bonus('hp',1.1,'melee')],'mediterranean')
civ('egyptian','Nilótica','Agricultura produtiva e construções resistentes.',[bonus('gather',1.12,resource='farm'),bonus('hp',1.1,'building')],'desert')
civ('persian','Persa','Cavalaria veloz e boa extração de ouro.',[bonus('speed',1.1,'cavalry'),bonus('gather',1.1,resource='ouro')],'desert')
civ('chinese','Chinesa','Trabalhadores econômicos e produção militar eficiente.',[bonus('cost',.93,'worker'),bonus('production_speed',1.08,'infantry')],'east_asian')
civ('indian','Indiana','Comida abundante e medicina eficiente.',[bonus('gather',1.1,resource='comida'),bonus('healing',1.15)],'desert')
civ('frankish','Franca','Cavalaria resistente e desenvolvimento agrícola.',[bonus('hp',1.12,'cavalry'),bonus('gather',1.1,resource='farm')],'european')
civ('german','Germânica','Engenharia de blindados e indústria militar.',[bonus('hp',1.1,'tank'),bonus('production_speed',1.1,'artillery')],'european')
civ('ottoman','Otomana','Artilharia poderosa e coleta de pedra.',[bonus('damage',1.1,'artillery'),bonus('gather',1.12,resource='pedra')],'desert')
civ('mesoamerican','Mesoamericana','Infantaria veloz e coleta de alimentos.',[bonus('speed',1.08,'infantry'),bonus('gather',1.12,resource='comida')],'american')
civ('byzantine','Bizantina','Fortificações resistentes e especialistas eficientes.',[bonus('hp',1.12,'fortification'),bonus('production_speed',1.1,'support')],'mediterranean')
civ('spanish','Ibérica','Cavalaria de tiro e navios de longo alcance.',[bonus('damage',1.1,'line_mounted_ranged'),bonus('range',1.08,'ship')],'european')
civ('portuguese','Lusitana','Construção naval econômica e pesquisa ágil.',[bonus('cost',.92,'ship'),bonus('research_speed',1.08)],'european')
civ('dutch','Neerlandesa','Colheitas eficientes e artilharia de boa mobilidade.',[bonus('gather',1.12,resource='farm'),bonus('speed',1.1,'artillery')],'european')
civ('russian','Eslava','Extração de ferro e infantaria resistente.',[bonus('gather',1.12,resource='ferro'),bonus('hp',1.1,'infantry')],'european')
civ('american','Americana','Aviação com maior autonomia e produção mecanizada.',[bonus('mission',1.15,'aircraft'),bonus('production_speed',1.1,'machine')],'american')
civ('korean','Coreana','Defesa de tiro e pesquisa eficiente.',[bonus('range',1.08,'ranged_infantry'),bonus('research_speed',1.1)],'east_asian')
civ('scandinavian','Nórdica','Navios ágeis e infantaria de choque forte.',[bonus('speed',1.1,'ship'),bonus('damage',1.1,'melee')],'european')
civ('mongolian','Mongol','Cavalaria rápida de produzir e arqueiros montados resistentes.',[bonus('production_speed',1.12,'cavalry'),bonus('hp',1.1,'line_mounted_ranged')],'east_asian')
civ('neutral','Sem bônus','Base comum: a diferença vem das decisões durante a partida.',[],'european')
civ('custom','Personalizada','Escolha duas tradições antes da partida.',[],'european')
traditions={'wood':{'name':'Silvicultura','effects':[bonus('gather',1.1,resource='madeira')]},'food':{'name':'Alimentos','effects':[bonus('gather',1.1,resource='comida')]},'stone':{'name':'Pedreiras','effects':[bonus('gather',1.1,resource='pedra')]},'gold':{'name':'Mineração de ouro','effects':[bonus('gather',1.1,resource='ouro')]},'iron':{'name':'Metalurgia','effects':[bonus('gather',1.1,resource='ferro')]},'infantry':{'name':'Infantaria resistente','effects':[bonus('hp',1.08,'infantry')]},'cavalry':{'name':'Cavalaria veloz','effects':[bonus('speed',1.08,'cavalry')]},'ships':{'name':'Construção naval','effects':[bonus('hp',1.08,'ship')]},'research':{'name':'Estudos','effects':[bonus('research_speed',1.1)]},'builders':{'name':'Engenharia','effects':[bonus('build_speed',1.1)]},'healing':{'name':'Medicina','effects':[bonus('healing',1.1)]},'aircraft':{'name':'Aeronáutica','effects':[bonus('mission',1.12,'aircraft')]}}
rules=read('rules'); rules['eras']=epoch_names
rules['ai'].update(workers_target=28,advance_after=230,first_attack_seconds=650)
rules['improvements']={'hp':{'name':'Resistência','step':2,'multiplier':1.12},'damage':{'name':'Ataque','step':2,'multiplier':1.1},'range':{'name':'Alcance','step':2,'multiplier':1.08},'speed':{'name':'Velocidade','step':2,'multiplier':1.08},'received_damage':{'name':'Proteção','step':1,'multiplier':.94},'mission':{'name':'Autonomia','step':2,'multiplier':1.15}}
rules['city']={'settlement_workers':4,'capital_workers':7,'staff_bonus':.025,'capital_morale_bonus':.05}
rules['repair']={'per_second':16,'resource_fraction':.28,'hospital_radius':155,'dock_radius':150,'healing_per_second':3.0}
rules['special']={'heal_range':130,'heal_per_second':6,'convert_range':125,'convert_seconds':18,'calamity_range':300,'calamity_radius':130,'calamity_power':100,'calamity_seconds':8,'calamity_damage_per_second':12,'shield_power':60,'shield_seconds':12,'shield_radius':150}
rules['farm']={'gather_per_second':4.2,'storage_radius':220,'granary_bonus':1.12}
rules['wonder']={'hold_seconds':360,'gather_multiplier':1.12,'vision_multiplier':1.15}
for name,data in [('eras',eras),('units',units),('unit_lines',lines),('buildings',buildings),('technologies',techs),('civilizations',civs),('traditions',traditions),('rules',rules)]: write(name,data)
print(f'Authored {len(eras)} epochs, {len(units)} units, {len(lines)} lines, {len(buildings)} buildings, {len(techs)} technologies, {len(civs)} civilization choices.')
