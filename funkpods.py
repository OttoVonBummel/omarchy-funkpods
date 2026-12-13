#!/usr/bin/env python3
"""FunkPods: local, single-operation adapter. Never claim a device on startup."""
import fcntl,json,os,re,shutil,subprocess as sp,sys,time,math,wave,struct,tempfile
from pathlib import Path
os.umask(0o077)
HOME=Path.home()
STATE=Path(os.getenv("XDG_STATE_HOME") or HOME/'.local/state')
DIR=STATE/'funkpods'
MAC=r'(?:[0-9A-F]{2}:){5}[0-9A-F]{2}'
MODELS=['AirPods 1','AirPods 2','AirPods 3','AirPods 4','AirPods 4 ANC','AirPods Pro','AirPods Pro 2','AirPods Pro 3','AirPods Max','AirPods Max 2','AirPods 5']
def run(*args,timeout=4):
    try:
        p=sp.run(args,timeout=timeout,capture_output=True,text=True,errors='replace',env={**os.environ,'LC_ALL':'C'})
        return p.stdout.strip() if p.returncode==0 else None
    except (OSError,sp.TimeoutExpired):return None
def read(s,fallback):
    try:return json.loads(s)
    except (ValueError,TypeError):return fallback
def load(path):
    try:return read(path.read_text(),{})
    except OSError:return {}
def audio(kind):return read(run('pactl','-f','json','list',kind),[])
def bt(*args):
    result=read(run('omarchy-bluetooth',*args,'--json',timeout=45 if args[0]=='scan' else 14),None)
    if result is not None:return result
    if args[0]=='status':
        info=run('bluetoothctl','show')
        if info:return {'powered':bool(re.search(r'Powered:\s+yes',info)),'available':True}
        return {}
    if args[0]=='scan':return None
    # A broken Trusted query must not hide previously paired devices.
    raw=run('bluetoothctl','devices','Paired')
    if raw is None:return None
    items=[]
    for line in raw.splitlines():
        m=re.search(r'Device ([0-9a-fA-F:]{17}) (.+)',line)
        if not m:continue
        addr,name=m.groups()
        info=run('bluetoothctl','info',addr) or ''
        items.append(dict(address=addr.upper(),name=name,paired=True,connected='Connected: yes' in info,icon='audio-headset' if 'Audio Sink' in info else ''))
    return items
def matches(row,mac):
    return bool(mac and mac.replace(':','_') in row.get('name','').upper().replace(':','_'))
def route(sink):
    if not sink:return False
    name=sink['name']
    if run('pactl','set-default-sink',name) is None:return False
    for s in audio('sink-inputs'):
        app=s.get('properties',{}).get('application.name')
        if app and app!='EasyEffects':run('pactl','move-sink-input',str(s['index']),name)
    return run('pactl','get-default-sink')==name
def idle_due(cfg,busy,now):
    if busy is None or busy or cfg.get('policy',0)!=0:
        cfg.pop('idle',None);return False
    since=cfg.setdefault('idle',now)
    return now-since>=90
def levels(data):
    out=[]
    for key in (['headset'] if data.get('is_headset') else ['left','right','case']):
        part=data.get(key) or {}
        v=part.get('level')
        out.append(dict(level=v if part.get('available') and type(v)==int and 0<=v<=100 else -1,charging=bool(part.get('charging')),ear=bool(part.get('in_ear'))))
    return out
def permitted(data):
    verbs=['ear:one','ear:both','ear:off']
    if data.get('supports_noise_control'):
        verbs+=['noise:anc','noise:transparency']
        if data.get('supports_noise_off'):verbs+=['noise:off']
        if data.get('supports_adaptive'):
            verbs+=['noise:adaptive']
            if data.get('noise_mode')==3:verbs+=['adaptive:'+str(i) for i in range(101)]
    for cap,prefix in [('supports_conversational_awareness','ca'),('supports_one_bud_anc','onebud')]:
        if data.get(cap):verbs.extend([prefix+':on',prefix+':off'])
    return verbs
def demo(i):
    return dict(model_name=MODELS[i],is_headset=i in (8,9),noise_mode=1,supports_noise_control=4<=i<=9,supports_noise_off=i!=7,supports_adaptive=i in (4,6,7,9),supports_one_bud_anc=4<=i<8,supports_conversational_awareness=i in (4,6,7,9),adaptive_noise_level=50,ear_detection_behavior=0,lid_state=0,**{k:dict(available=True,level=n,charging=k=='case',in_ear=k in ['left','right']) for k,n in zip(['left','right','case','headset'],[86,84,62,81])})
def is_pods(dev):
    return bool(re.fullmatch(MAC,dev.get('address',''))) and any('airpods' in str(dev.get(k,'')).lower().replace(' ','') for k in ('name','label','alias'))

def pod_name(text):
    # BlueZ can append a Find My suffix that is absent from AACP telemetry.
    return re.sub(r"\s*[-–—]\s*find\s+my\s*$", "", str(text or ""), flags=re.I).strip().casefold()

def linked_status(data, chosen, devices):
    if not data.get("connected") or data.get("schema_version") != 1:
        return {}
    target=pod_name(data.get("device_name"))
    active=[dev for dev in devices if dev.get("connected")]
    hits=[dev for dev in active if not target or target in
          {pod_name(dev.get(key)) for key in ("alias","name","label")}]
    if len(hits)==1 and hits[0]["address"]==chosen.get("address"):
        return data
    return {}

def operate(c,arg):
    c['found']=[item for item in c.get('found',[]) if re.fullmatch(MAC,item.get('address',''))]

    op,_,val=arg.partition(':')
    if op =='policy' and val in ['0','1','2']:
        c[op]=int(val)
        if op=='policy':c.pop('idle',None)
    if op=='demo' and val.isdigit() and int(val)<len(MODELS):
        d=demo(int(val))
        return dict(demo=True,name=d['model_name'],connected=True,data=d,levels=levels(d),volume=48,ready=True)
    msg=''
    if op=='enable':run('omarchy-bluetooth','on',timeout=15)
    status=bt('status') or {}
    if not status:msg='busFail'
    elif not status.get('available',True):msg='adapterFail'
    paired=bt('list','--paired') if status.get('powered') else []
    if paired is None:msg='listFail'
    paired=paired or []
    for dev in paired:dev['address']=dev['address'].upper()
    def known(dev):
        return is_pods(dev) or dev['address']==c.get('confirmed')
    devices=[dev for dev in paired if known(dev) and dev.get('paired',True)]
    if op=='scan' and status.get('powered'):
        found=bt('scan','--timeout','10','--all')
        if found is None:msg='scanFail'
        candidates={}
        for d in (found or [])+paired:
            addr=d['address'].upper()
            if not re.fullmatch(MAC,addr):continue
            d['address']=addr
            label=d.get('label') or d.get('alias') or d.get('name') or addr
            if not is_pods(d) and not (d.get('icon') in ('audio-headset','audio-headphones') or 'Audio Sink' in d.get('profiles',[])):continue
            candidates[addr]=dict(address=addr,name=label,paired=d.get('paired',False),confirm=not is_pods(d))
        c['found']=sorted(candidates.values(),key=lambda item:item['confirm'])[:30]
    before_pair=run('pactl','get-default-sink') if op=='pair' else None
    if op=='pair' and c.get('managed'):return operate(c,'read') | {'msg':'releaseFirst'}
    if op=='pair' and val in [d['address'] for d in c.get('found',[])]:
        saved=next((dev for dev in paired if dev['address']==val and dev.get('paired')),None)
        result=saved or read(run('omarchy-bluetooth','pair',val,'--json',timeout=70),{})
        if result and result.get('address','').upper()==val:
            c.update(confirmed=val,mac=val,found=[],managed=False,previous=before_pair)
            devices=[result];op='connect'
        else:msg='pairFail'
    if op=='scan' and not msg and not c.get('found'):msg='noneFound'
    if op=='select' and any(d['address']==val for d in devices):
        if c.get('managed') and val!=c.get('mac'):msg='releaseFirst'
        else:c['mac']=val
    chosen=next((d for d in devices if d['address']==c.get('mac')),None)
    if chosen and not chosen.get("connected") and not c.get("managed") and op in ("read","tick"):
        peer=next((dev for dev in devices if dev.get("connected") and pod_name(dev.get("alias") or dev.get("name"))==pod_name(chosen.get("alias") or chosen.get("name"))),None)
        if peer:chosen=peer
    if not chosen:
        chosen=next((i for i in devices if i.get('connected')),next(iter(devices),None))
        c.update(managed=False,armed=0)
    chosen=chosen or {}
    mac=chosen.get('address','')
    if mac:c['mac']=mac
    name=chosen.get('alias') or chosen.get('name') or 'AirPods'
    connected=bool(chosen.get('connected'))
    default=run('pactl','get-default-sink')
    sinks=audio('sinks') if default else []
    sources=[s for s in audio('sources') if not s.get('name','').endswith('.monitor')] if default else []
    sink=next((s for s in sinks if matches(s,mac)),None)
    if mac and not connected and c.get('managed'):
        c.update(managed=False);c.pop('idle',None)
        if c.get('policy')==2:c['policy']=0
    if op in ('arm','watch'):
        streams=read(run('pactl','-f','json','list','sink-inputs'),None)
        active=streams is not None and any(not r.get('corked') and r.get('properties',{}).get('application.name') and r['properties'].get('media.role','') not in ('event','notification','filter') for r in streams)
        if op=='arm':
            c['armed']=time.time()+300 if mac and not connected and streams is not None else 0
            c['silent']=not active
        elif c.get('armed',0)>time.time() and streams is not None and not connected:
            if not active:c['silent']=True
            elif c.get('silent'):op='connect'
    if connected or op in ['connect','release','cancel','select','policy'] or c.get('armed',0)<time.time():c['armed']=0
    if op=='connect' and mac:
        if not connected:
            connected=run('omarchy-bluetooth','connect',mac,timeout=42) is not None
        if connected:
            if default and not any(s['name']==default and matches(s,mac) for s in sinks):c['previous']=default
            c['managed']=True;c.pop('idle',None)
            for _ in range(28):
                sinks=audio('sinks');sink=next((s for s in sinks if matches(s,mac)),None)
                if sink:break
                time.sleep(.25)
            if not route(sink):msg='noRoute'
            else:default=sink['name']
        else:msg='busyPhone'
    if op in ('tick','watch') and connected and c.get('managed'):
        streams=read(run('pactl','-f','json','list','source-outputs'),None)
        busy=None if not sink or streams is None else sink.get('state')=='RUNNING' or bool(streams) or any(matches(s,mac) and s.get('state')=='RUNNING' for s in sources)
        if idle_due(c,busy,time.time()):op='release'
    if op=='release' and connected:
        old=next((s for s in sinks if s['name']==c.get('previous')),None)
        if run('omarchy-bluetooth','disconnect',mac,timeout=22) is not None:
            if sink and sink['name']==default and old:route(old)
            connected=False;c.update(managed=False);c.pop('idle',None)
            if c.get('policy')==2:c['policy']=0
            msg='released'
        else:msg='failed';c.pop('idle',None)
    ctl=shutil.which('librepods-ctl') or shutil.which(str(HOME/'.local/bin/librepods-ctl'))
    d=load(STATE/'librepods/status.json')
    if connected:
        chosen["connected"]=True
        d=linked_status(d,chosen,devices)
        if d.get("model_name"):name=d["model_name"]
    else:d={}
    if op=='ctl':
        if not ctl or not d or val not in permitted(d) or run(ctl,val) is None:msg='failed'
    if 'max' in name.lower() and not d:d={'is_headset':True}
    lv=levels(d)
    if connected and not any(x['level']>=0 for x in lv) and type(chosen.get('battery'))==int:
        lv=[dict(level=chosen['battery'],charging=False,ear=False)]
    cache=c.setdefault('battery',{})
    if mac and any(x['level']>=0 for x in lv):
        if cache.get(mac,{}).get('levels')!=lv or time.time()-cache[mac]['stamp']>60:cache[mac]=dict(levels=lv,stamp=time.time())
    last=cache.get(mac,{})
    known=any(x['level']>=0 for x in lv)
    if not known and last:lv=last['levels']
    low=min([x['level'] for x in lv[:2] if x['level']>=0] or [101])
    if known and connected and low<=15 and not c.get('low'+mac):
        run('notify-send','FunkPods',f'{name} · {low}%');c['low'+mac]=True
    if known and low>20:c['low'+mac]=False
    if connected and c.get('linked')!=mac:run('notify-send','-t','3000','FunkPods',name+' · '+(' / '.join(str(x['level'])+'%' for x in lv if x['level']>=0) or 'Bluetooth'))
    c['linked']=mac if connected else ''
    return dict(**c,devices=[dict(address=i['address'],name=i.get('alias') or i['name']) for i in devices],name=name,selected=bool(mac),connected=connected,ready=bool(sink and connected),bt=bool(status.get('powered')),audio=bool(default),ctl=bool(ctl),data=d,levels=lv,stale=not known,stamp=last.get('stamp',0),msg=msg)
def main():
    DIR.mkdir(parents=True,exist_ok=True)
    with (DIR/'lock').open('w') as lock:
        fcntl.flock(lock,fcntl.LOCK_EX)
        f=DIR/'settings.json';c=load(f)
        c.pop('skin',None);c.pop('tint',None);c.setdefault('policy',0)
        data=operate(c,sys.argv[1] if len(sys.argv)>1 else 'read')
        if c!=load(f) and not data.get('demo'):
            tmp=f.with_suffix('.tmp');tmp.write_text(json.dumps(c));tmp.replace(f)
        print(json.dumps(data))
if __name__=='__main__':main()
