extends SceneTree
func _init():
	var dst=ProjectSettings.globalize_path("res://../windows/Hollowmere.ico")
	var svg=FileAccess.get_file_as_string("res://crest.svg")
	var sizes=[16,24,32,48,64,128,256]
	var f=FileAccess.open(dst,FileAccess.WRITE)
	f.store_16(0)
	f.store_16(1)
	f.store_16(sizes.size())
	var offset=6+16*sizes.size()
	var blobs=[]
	for side in sizes:
		var pic=Image.new()
		assert(pic.load_svg_from_string(svg,float(side)/256.)==OK)
		var data=pic.save_png_to_buffer()
		if side==128: pic.save_png(dst.get_base_dir()+"/crest.png")
		blobs.append(data)
		f.store_8(side%256)
		f.store_8(side%256)
		f.store_16(0)
		f.store_16(1)
		f.store_16(32)
		f.store_32(data.size())
		f.store_32(offset)
		offset+=data.size()
	for bytes in blobs: f.store_buffer(bytes)
	f.close()
	print("ICON ",dst," ",offset)
	quit()

