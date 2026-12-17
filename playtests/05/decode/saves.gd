extends SceneTree
func _initialize():
 for n in [2,3,4]:
  var f=FileAccess.open("../prev/day%d.save" % n,FileAccess.READ)
  var h=JSON.parse_string(f.get_line())
  var d=bytes_to_var(f.get_buffer(f.get_length()-f.get_position()).decompress(int(h.size),FileAccess.COMPRESSION_ZSTD))
  var a=d.folk
  var details={}
  for id in ["doctor","wife","undertaker","barkeep","townsman"]:
   details[id]={"state":a.state.get(id),"here":a.here.has(id)}
  print(JSON.stringify({"day":n,"cast":details}))
 quit()
