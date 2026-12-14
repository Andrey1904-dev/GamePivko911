"""Blender 5.2 • original PET mould, shared by the warehouse shelves."""
import bpy,math,os
bpy.ops.wm.read_factory_settings(use_empty=True)
profile=[(.01,0),(.04,.003),(.044,.014),(.044,.025),(.041,.032),(.044,.038),(.044,.13)]
for i in range(3):
 z=.14+i*.014
 profile += [(.044,z),(.041,z+.004),(.044,z+.008)]
profile += [(.044,.189),(.04,.198),(.018,.221),(.014,.232),(.016,.233),(.016,.237),(.013,.238),(.013,.25),(.011,.25),(.011,.23)]
v=[]
f=[]
for i,(r,z) in enumerate(profile):
 for j in range(24):
  a=j*math.tau/24
  v.append((r*math.cos(a),r*math.sin(a),z))
  k=i*24+j
  m=i*24+(j+1)%24
  if i:f.append((k-24,m-24,m,k))
mesh=bpy.data.meshes.new("PET")
mesh.from_pydata(v,[],f)
for p in mesh.polygons:p.use_smooth=True
obj=bpy.data.objects.new("PET",mesh)
bpy.context.scene.collection.objects.link(obj)
bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/glb/EmptyPET.glb'),export_format='GLB')
