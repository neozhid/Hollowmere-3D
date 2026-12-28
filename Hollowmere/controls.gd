extends RefCounted
var defaults={"forward":KEY_W,"back":KEY_S,"left":KEY_A,"right":KEY_D,"run":KEY_SHIFT,"crouch":KEY_CTRL,"jump":KEY_SPACE,"dodge":KEY_Q,"use":KEY_E,"lamp":KEY_R,"pack":KEY_TAB,"map":KEY_M,"slow":KEY_T,"absorb":KEY_C,"journal":KEY_J,"slot1":KEY_1,"slot2":KEY_2,"slot3":KEY_3,"slot4":KEY_4,"slot5":KEY_5,"attack":-1,"guard":-2}
var binds={}
var prefs={"lang":0,"fov":77.,"sense":.0026,"bob":true,"shake":true,"preset":1,"scale":.88,"fog":true,"shadow":true,"light":true,"dust":true,"aa":true,"distance":57.,"music":.57,"sfx":.73,"full":false,"fps":false}
var presets=[[.68,false,false,false,false,false,39.],[.88,true,true,true,true,true,57.],[1.,true,true,true,true,true,79.],[1.1,true,true,true,true,true,105.]]
var path="user://settings08.cfg"
var legacy_path="user://settings.cfg"

func setup(testing=false):
	binds=defaults.duplicate()
	var cfg=ConfigFile.new()
	if not testing and (cfg.load(path)==OK or cfg.load(legacy_path)==OK):
		for k in prefs: prefs[k]=cfg.get_value("options",k,prefs[k])
		for k in defaults: binds[k]=cfg.get_value("keys",k,defaults[k])
		# In 0.7 an untouched layout saved F and R explicitly. Don't steal
		# a rebound R or change a different lamp key.
		if not cfg.has_section_key("options","key_revision") and binds.lamp==KEY_F and cfg.get_value("keys","special",KEY_R)==KEY_R and binds.find_key(KEY_R)==null:
			binds.lamp=KEY_R
	apply_keys()

func persist():
	var cfg=ConfigFile.new()
	for k in prefs: cfg.set_value("options",k,prefs[k])
	cfg.set_value("options","key_revision",9)
	for k in binds: cfg.set_value("keys",k,binds[k])
	cfg.save(path)

func apply_keys():
	for k in binds:
		if not InputMap.has_action(k): InputMap.add_action(k)
		InputMap.action_erase_events(k)
		var ev
		if binds[k]<0:
			ev=InputEventMouseButton.new()
			ev.button_index=-binds[k]
		else:
			ev=InputEventKey.new()
			ev.physical_keycode=binds[k]
		InputMap.action_add_event(k,ev)

func rebind(k,code):
	if not k in defaults or not code or code==KEY_ESCAPE: return
	var old=binds.find_key(code)
	if old!=null: binds[old]=binds[k]
	binds[k]=code
	apply_keys()

func label(k):
	var v=binds[k]
	return OS.get_keycode_string(v) if v>0 else ["","LMB","RMB","MMB","↑","↓","M6","M7","M8","M9"][clampi(-v,1,9)]

func preset(i):
	prefs.preset=i
	if i==4: return
	var ks=["scale","fog","shadow","light","dust","aa","distance"]
	for j in ks.size(): prefs[ks[j]]=presets[i][j]
