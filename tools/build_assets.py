import bpy as b, os, math, random
from math import sin,cos,pi
root=os.getcwd()
random.seed(31)
def xyz(p):return p[0],-p[2],p[1]
def start():
    global vertices,faces,colors,weights,bones,uv
    b.ops.wm.read_factory_settings(use_empty=True)
    b.context.preferences.filepaths.save_version=0
    vertices=[];faces=[];colors=[];weights={};bones={};uv=[]
def joint(name,p,parent=None):
    global bone
    bone=name;bones[name]=(p,parent)
def ring(c,x,z,rows,n=24):
    base=len(vertices)
    for j,row in enumerate(rows):
        y,w,t,*off=row
        for i in range(n):
            a=2*pi*i/n
            k=len(vertices)
            weights.setdefault(bone,[]).append(k)
            vertices.append(xyz((x+w*cos(a),y,z+t*sin(a)+(off[0] if off else 0))))
            if j:
                l=k+1 if i<n-1 else k-n+1
                faces.append((k-n,k,l,l-n));colors.append(c)
                uv.extend([(i/n,(j-1)/len(rows)),(i/n,j/len(rows)),((i+1)/n,j/len(rows)),((i+1)/n,(j-1)/len(rows))])
    for ids in [list(range(base,base+n)),list(range(len(vertices)-1,len(vertices)-n-1,-1))]:
        faces.append(ids);colors.append(c);uv.extend([(0,0)]*n)
def oval(c,x,y,z,w,h,t,n=16):
    ring(c,x,z,[(y+h*sin(a),w*cos(a),t*cos(a)) for a in [-1.56,-1.2,-.8,-.4,0,.4,.8,1.2,1.56]],n)
def export(name):
    mesh=b.data.meshes.new(name)
    mesh.from_pydata(vertices,[],faces)
    palette=list(dict.fromkeys(colors))
    for c in palette:
        m=b.data.materials.new(c)
        m.use_nodes=True
        bs=m.node_tree.nodes.get('Principled BSDF')
        bs.inputs['Roughness'].default_value=.72
        if c=='leo':
            node=m.node_tree.nodes.new('ShaderNodeTexImage')
            node.image=b.data.images.load(root+'/assets/materials/leo.png')
            node.image.pack()
            m.node_tree.links.new(node.outputs[0],bs.inputs[0])
        else:bs.inputs[0].default_value=[(v/255)**2.2 for v in bytes.fromhex(c)]+[1]
        mesh.materials.append(m)
    layer=mesh.uv_layers.new()
    for i,v in enumerate(uv):layer.data[i].uv=v
    for p,c in zip(mesh.polygons,colors):p.material_index=palette.index(c);p.use_smooth=True
    obj=b.data.objects.new(name,mesh)
    arm=b.data.objects.new('Rig',b.data.armatures.new('Rig'))
    for o in (arm,obj):b.context.collection.objects.link(o)
    b.context.view_layer.objects.active=arm
    b.ops.object.mode_set(mode='EDIT')
    for key,(p,parent) in bones.items():
        eb=arm.data.edit_bones.new(key);eb.head=xyz(p);eb.tail=xyz((p[0],p[1]+.06,p[2]))
        if parent:eb.parent=arm.data.edit_bones[parent]
    b.ops.object.mode_set(mode='OBJECT')
    obj.parent=arm;obj.modifiers.new('Skin','ARMATURE').object=arm
    for key,ids in weights.items():obj.vertex_groups.new(name=key).add(ids,1,'REPLACE')
    for clip,tracks in ([('Grip',{'Digits':.16})] if 'Digits' in bones else [('Walk',{'HipL':.42,'HipR':-.42,'ArmL':-.25,'ArmR':.25}),('Wait',{'Head':.045}),('Order',{'ElbowR':-1.1,'Head':.12}),('Receive',{'ArmR':-.85,'ElbowR':-.65})]):
        for key,v in tracks.items():
            pb=arm.pose.bones[key];pb.rotation_mode='XYZ'
            for f,mul in [(1,0),(7,1),(13,0),(19,-1 if clip in ('Walk','Wait') else 0),(25,0)]:
                pb.rotation_euler.x=v*mul;pb.keyframe_insert('rotation_euler',frame=f)
        act=arm.animation_data.action;act.name=clip;act.use_fake_user=True
        track=arm.animation_data.nla_tracks.new();track.name=clip;track.strips.new(clip,1,act)
        arm.animation_data.action=None
    b.context.scene.frame_set(1)
    if not name.startswith('Guest'):b.ops.wm.save_as_mainfile(filepath=root+'/assets/source_blend/'+name+'.blend')
    b.ops.export_scene.gltf(filepath=root+'/assets/glb/'+name+'.glb',export_animation_mode='NLA_TRACKS')
skin='d59672';dark='382626';lip='a6514c'
for k in range(50):
    if "--portrait" in __import__("sys").argv and k!=0:continue
    if '--denis' in __import__('sys').argv and k!=2:continue
    if '--guests' in __import__('sys').argv and k<3:continue
    who=k if k<3 else 3
    name=['Natasha','Sanya','Denis'][k] if k<3 else 'Guest%02d'%k
    start()
    top=['leo','23344d','777876',['23695e','942c42','325178','c18229','445232','735485','492d35','d1af88','4b595c'][k%9]][who];hair=['e3bf84','453326','5a3e2d',['221718','663722','ac5523','ddd0b6','5f514c','a38142','322821'][k%7]][who]
    skin='d59672' if k<3 else ['c8916e','bd7856','906045','edb592','d59467'][k%5]
    feminine=k in [3,5,7,9,11,13,15,17,19,21,23,25,27,29,31,33,35,37,39,41,43,45,47]
    style=(k//2)%8 if k>=3 else k
    if feminine:style=[0,3,4,6,4,0,3,6][style]
    joint('Body',(0,.9,0))
    ring(top,0,0,[(.77,.21,.15),(.8,.22,.16),(.93,.22,.165),(1.05,.193,.15),(1.14,.18,.15),(1.23,.205,.18,.018),(1.32,.21,.165,.015),(1.38,.22,.127),(1.414,.16,.098),(1.43,.082,.08)])
    oval(skin,0,1.43,0,.082,.126,.083)
    if not who:ring(skin,0,.071,[(1.302,.02,.105),(1.322,.052,.098),(1.37,.102,.069),(1.405,.099,.042),(1.43,.07,.008)])
    else:
        for i in range(13):oval('bdb8ae',0,.86+i*.04,.16,.006,.02,.006)
        if who==2:oval('30333a',0,1.16,-.18,.215,.31,.12)
        elif who==1 or k%4==0:ring('989da4',0,0,[(1.27,.214,.187,.016),(1.31,.214,.18,.016)])
    joint('Head',(0,1.45,0),'Body')
    ring(skin,0,0,[(1.455,.029,.045,.054),(1.47,.06,.073,.035),(1.5,.085,.092,.017),(1.55,.101,.108,.004),(1.59,.102,.107),(1.65,.098,.103),(1.69,.08,.08),(1.71,.025,.04)])
    ring(skin,0,.105,[(1.526,.018,.012),(1.536,.019,.026),(1.548,.012,.024),(1.593,.008,.003)])
    oval(lip,0,1.503,.111,.032,.006,.006)
    oval('cd7667',0,1.495,.11,.026,.005,.005)
    oval(hair,0,1.651,-.024,.112,.084,.119)
    if who==0:
        oval('785941',0,1.678,-.024,.084,.056,.097)
        oval(hair,0,1.572,-.069,.107,.128,.071)
        for i in range(-13,14):
            x=i*.0067
            oval(['be8848','d6a25f','a87743'][i%3],x,1.659-abs(x)*.25,.079-.42*abs(x),.011,.052,.016)
        for i in range(-10,11):
            x=i*.009
            oval(hair if i%4 else 'c6965c',x,1.663-abs(x)*.25,.085-.43*abs(x),.019,.044,.017)
        for i in range(31):
            a=pi*i/30
            oval('ce9941',.091*cos(a),1.405-.081*sin(a),.116+.066*sin(a),.003,.003,.003,8)
        oval(hair,0,1.704,-.068,.078,.073,.071)
    if who==1:
        oval('202430',0,1.67,0,.116,.112,.12)
        ring('303441',0,0,[(1.607,.119,.122),(1.654,.119,.124)])
    if who==3:
        if style in (0,4,6):
            oval(hair,0,1.53,-.075,.127,.225,.083)
        if style in (2,6):
            oval(top,0,1.682,0,.127,.092,.13)
            oval(top,0,1.633,.102,.127,.014,.098)
        if style==3:
            oval(hair,0,1.736,-.052,.083,.073,.08)
        if style==5:
            ring('393031',0,0,[(1.625,.17,.165),(1.639,.17,.165),(1.642,.111,.11),(1.731,.103,.106)])
        if style in (1,7):
            for i in range(13):
                oval(hair,(i-6)*.015,1.685+.018*sin(i),.051,.032,.04,.044)
        if k%3==0:
            ring('c49a53',0,0,[(1.36,.157,.142),(1.399,.143,.126),(1.443,.105,.112)])
    for s in [-1,1]:
        bone="Head"
        if who==3:
            if style in (0,4,6):oval(hair,s*.099,1.54,.02,.031,.18 if style==4 else .138,.077)
            if not feminine and k%6==0:
                oval(hair,s*.022,1.513,.11,.029,.009,.009)
                oval(hair,0,1.461,.054,.068,.035,.057)
            if k%3==2:
                for j in range(24):
                    a=j*pi/12
                    oval('29232a',s*.043+.034*cos(a),1.566+.024*sin(a),.118,.004,.004,.004,8)
                oval('29232a',0,1.571,.119,.012,.003,.004)
        oval(skin,s*.101,1.541,0,.016,.03,.021)
        x=s*.04
        oval('693f32',x,1.571,.099,.027,.011,.008)
        oval('f1d7bc',x,1.569,.101,.024,.008,.007)
        oval('47605c',x,1.57,.108,.008,.008,.003)
        oval('251f21',x,1.57,.111,.004,.005,.002)
        oval('ffffff',x+.002,1.573,.113,.0016,.0016,.001)
        if not who:
            for j in range(12):
                u=j/11
                oval('825337',s*(.018+.046*u),1.588+.008*sin(u*3.4),.107-.017*u,.0047,.0038-.0015*u,.0034,10)
            for j in range(9):
                u=j/8
                oval('4d3025',s*(.018+.046*u),1.57+.007*sin(u*pi),.108-.006*u,.0043,.0013,.002,10)
            for j in range(5):
                oval('ad6d55',s*(.03+j*.007),1.542+.002*sin(j*3),.105-.004*j,.0014,.001,.001,8)
            oval('ce8667',s*.017,1.538,.115,.008,.006,.009)
        else:oval('73503a',x,1.591,.098,.029,.005,.006)
        oval('bd775a',s*.015,1.533,.122,.006,.003,.004)
        oval('97554c',s*.03,1.501,.106,.005,.003,.004)
        if who==1:oval('674535',s*.032,1.484,.082,.041,.032,.025)
        if who==2:oval('62402e',s*.065,1.661,.055,.041,.044,.048)
        if not who:
            for i in range(18):
                oval(hair if i%3 else 'bb915c',s*(.093+random.random()*.018),1.56+random.uniform(-.021,.021),.064-i*.008,.014,.124,.022)
            for i in range(32):
                a=i*pi/16
                oval('e7b84a',s*.115+.023*cos(a),1.492+.03*sin(a),.048,.0036,.0036,.0036,8)
        side='L' if s==1 else 'R'
        joint('Hip'+side,(s*.108,.86,0),'Body')
        pants='28252d' if not who else '30343b'
        ring(pants,s*.105,0,[(.41,.066,.071),(.5,.076,.085),(.72,.103,.119),(.88,.101,.126)])
        joint('Knee'+side,(s*.105,.45,0),'Hip'+side)
        ring(pants,s*.105,0,[(.078,.046,.054),(.16,.047,.061),(.31,.072,.089,-.014),(.45,.069,.078)])
        oval('db7196' if not who else '442f26',s*.105,.06,.042,.066,.06,.141)
        joint('Arm'+side,(s*.21,1.355,0),'Body')
        if who==0:
            # Broader fabric yoke over the original joint pivots, rolled cuff.
            ring(top,s*.223,0,[(1.099,.062,.069),(1.112,.077,.081),(1.144,.076,.085),(1.164,.082,.084),(1.277,.081,.094),(1.343,.078,.099),(1.379,.067,.082),(1.405,.044,.058),(1.41,.016,.028)])
            ring('452d27',s*.224,0,[(1.098,.068,.074),(1.106,.075,.08),(1.118,.077,.081)])
        else:oval(top,s*.237,1.239,0,.075,.174,.084)
        joint('Elbow'+side,(s*.247,1.09,0),'Arm'+side)
        ring(skin if not who else top,s*.253,0,[(.82,.039,.037,.04),(.96,.053,.058,.02),(1.09,.064,.065),(1.13,.052,.054)])
        oval(skin,s*.253,.776,.046,.036,.076,.051)
        oval(skin,s*.236,.779,.091,.018,.049,.016)
        if who==2:
            bone='Body'
            oval('252633',s*.146,1.253,.134,.023,.163,.029)
            oval('41424a',s*.146,1.29,.165,.029,.035,.01)
            bone='Elbow'+side
        for i in range(4):oval(skin,s*.246,.719,.018+i*.02,.014,.048,.011)
        if who==2 and s==1:oval('171922',.28,.78,.08,.013,.082,.04)
    if k>=3:
        if k%4==1:
            bone="Body"
            for j in range(5):oval('e1c484',0,1.13+j*.044,.196,.009,.009,.006)
        if k%4==2:
            bone="Body"
            for s in [-1,1]:oval('212f37',s*.127,1.22,.147,.025,.19,.021)
        for idx in weights['Head']:
            x,y,z=vertices[idx]
            vertices[idx]=(x*(.87+.054*(k%6)+(.10 if z<1.53 and k%2 else 0)),y*(.92+.04*(k%5)),1.44+(z-1.44)*(.92+.032*((k//3)%6)))
        for idx in weights['Body']:
            x,y,z=vertices[idx]
            factor=(.84+.055*((k//2)%6))
            taper=min(1,max(0,(1.4-z)*3))
            if z<.97:taper*=max(.15,(z-.76)/.21)
            vertices[idx]=(x*(1+(factor-1)*taper),y*(1+(factor-1)*1.3*taper),z)
    export(name)
if any(flag in __import__('sys').argv for flag in ['--denis','--guests']):quit()
skin='d59672'
for s,name in [(-1,'Left'),(1,'Right')]:
    start();joint('Wrist',(0,0,0))
    oval(skin,s*.058,0,.019,.028,.049,.062,24)
    oval(skin,s*.063,0,.068,.034,.036,.047,24)
    oval(skin,s*.049,.013,.024,.021,.036,.042,20)
    if s<0:
        oval('252326',s*.066,0,.089,.047,.05,.024)
        oval('555359',s*.063,.044,.086,.029,.009,.031)
        oval('1b1a1b',s*.063,.052,.086,.025,.005,.026)
        for j in range(12):
            a=j*pi/6
            oval('c8ab68',s*.063+.021*cos(a),.055,.086+.021*sin(a),.0014,.001,.0015,8)
        for j in range(12):
            oval('d0bf93',s*.063+j*.0011,.057,.086+j*.00048,.001,.001,.001,8)
            oval('e5d6b4',s*.063-j*.0004,.057,.086-j*.0014,.001,.001,.001,8)
    oval(skin,s*.035,.035,.049,.043,.018,.017)
    oval('edb69c',s*.009,.036,.062,.012,.011,.005)
    joint('Digits',(s*.047,0,-.024),'Wrist')
    for i in range(4):
        y=.029-i*.021
        length=[.034,.037,.033,.026][i]
        oval(skin,s*.053,y,-.023,.017,.012,.023,20)
        oval(skin,s*.033,y,-.035,length,.0115,.015,20)
        oval(skin,s*(.033-length),y,-.045,.019,.0104,.011,20)
        oval('ebad8f',s*(.026-length),y,-.054,.008,.006,.002)
    export(name)
