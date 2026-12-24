from lib import *
from logos import logo
import random
APPN='Duskword'
DT='Thursday, December 24'
def x_(l='Close',bg='rgba(255,255,255,.18)',fg='#fff'): return at(330,62,0,ib('close',l,bg,fg,42))
# ===== 1 In character
def aw(w,W,H,sz,x,y,full=True,ex=False,dsz=15):
    p,ps,df,e,bg,fg,s=WD[w]
    b=at(x,y,0,act(w,sz))
    if full: b+=D(f'position:absolute;left:16px;right:14px;bottom:14px;{IN}color:{fg};font-size:{dsz}px;line-height:1.25;font-weight:600',df,D('margin-top:10px;font-weight:500',e) if ex else '')
    return wbox(W,H,bg,D(f'color:{fg}',b))
def l1_first():
    def band(w,h,sz,x,y): return D(f'position:relative;height:{h}px;background:{WD[w][4]};color:{WD[w][5]};overflow:hidden',at(x,y,0,act(w,sz)))
    return phone(band('teeter',208,82,34,102)+band('ebullient',150,58,26,78)+band('lofty',150,54,26,74)+D(f'position:relative;height:336px;background:#2A0838;color:#fff;padding:30px 26px;box-sizing:border-box;{IN}',D(f'{AB}{fv(100,800)}font-size:33px;line-height:1.08;letter-spacing:-.02em','One new word<br>every day'),D('font-size:17px;line-height:1.4;margin-top:12px;color:#EBDCF2','On your Lock Screen and Home Screen. Free, with no ads and no account.'),D('position:absolute;left:26px;right:26px;bottom:42px',btn('Pick my level','#FF8A5B','#2A0838'))),'#FF5B1F','#2A0838').replace('height:5px;border-radius:3px;background:#2A0838','height:5px;border-radius:3px;background:#fff')
def l1_word(w='teeter',sz=88,x=24,y=300,t='9:41',playing=False,date=DT,seen=False):
    p,ps,df,e,bg,fg,s=WD[w]
    return phone(at(26,64,338,D('display:flex;justify-content:space-between;align-items:center',D(f'{IN}font-size:16px;font-weight:700',date),D('display:flex;gap:8px',ib('hist','Past words',fg,bg,42),ib('gear','Settings',fg,bg,42))))+at(x,y,0,act(w,sz))+D(f'position:absolute;left:26px;right:26px;bottom:44px;{IN}',D('display:flex;align-items:center;gap:12px;margin-bottom:16px',f'<button type="button" style="{IN}height:46px;padding:0 18px 0 14px;border:0;border-radius:23px;background:{fg};color:{bg};font-size:17px;font-weight:700;display:flex;align-items:center;gap:8px">{ic("vol",22)}{p}</button>',D('font-size:16px;font-weight:600',ps)),D('font-size:30px;line-height:1.16;font-weight:700;letter-spacing:-.015em',df),D('font-size:18px;line-height:1.4;font-weight:500;margin-top:14px',e)),bg,fg,t)
W1='linear-gradient(170deg,#FFB199,#FF7DB4 45%,#8A5BFF)'
def l1_lock(w='teeter',date=DT,time='9:41'): return lockscr('linear-gradient(165deg,#5B1BB8,#C22E7E 55%,#FF6A3D)',lockw(w,WD[w][2]),date,time)
def l1_home(a='teeter',b='teeter',t='9:41'):
    med={'teeter':(72,22,40),'ebullient':(56,20,38),'meander':(58,20,34),'crescendo':(48,18,26),'quell':(72,20,22)}[a]
    sm={'lofty':(44,16,50),'teeter':(36,16,36),'ephemeral':(26,14,24),'terse':(24,16,22)}[b]
    return home(W1,aw(a,338,158,*med,dsz=17),aw(b,158,158,*sm),APPN,t=t)
def l1_paid():
    rows=[('7 AM',70,300,40,'#FF7DB4'),('11 AM',85,500,54,'#FF8A5B'),('3 PM',105,700,66,'#FFC414'),('7 PM',134,900,67,'#C6F135')]
    b=x_('Close','rgba(255,255,255,.16)')
    b+=at(26,76,280,D(f'{IN}font-size:17px;font-weight:600;line-height:1.35;color:#F3E6FA','Your word a day is free.<br>Plus gives you'))
    y=140
    for t,wd,wg,sz,c in rows:
        b+=at(26,y,0,D(f'{AB}{fv(wd,wg)}font-size:{sz}px;line-height:1;letter-spacing:-.03em;color:{c}','more'))+at(308,y+sz*.42,60,D(f'{IN}font-size:14px;font-weight:600;text-align:right;color:{c}',t));y+=sz+6
    b+=at(26,442,338,D(f'{IN}font-size:18px;line-height:1.42;font-weight:500;color:#fff',*[D('display:flex;gap:10px;margin-bottom:7px',ic('check',22,'#C6F135',2.6),D('',s)) for s in('4 new words through the day','8 topics, from work to food','Every past word, kept')]))
    pr=lambda a,s,on:D(f'flex:1;height:78px;box-sizing:border-box;border-radius:20px;padding:12px 16px;{IN}'+('background:#C6F135;color:#17062A' if on else 'background:transparent;color:#fff;box-shadow:inset 0 0 0 2px #A98BC0'),D(f'{AB}{fv(95,800)}font-size:25px;line-height:1.1',a),D('font-size:15px;font-weight:600;margin-top:4px',s))
    b+=at(26,554,338,D('display:flex;gap:10px',pr('$14.99','a year',True),pr('$24.99','once, for good',False)))+at(26,648,338,btn('Give me more','#fff','#2A0838'))+at(26,718,338,D(f'{IN}font-size:13.500px;line-height:1.4;text-align:center;color:#E6D5EF','$14.99 charged today, then yearly until you cancel.'),D('height:12px'),D(f'{IN}text-align:center;font-size:15px;font-weight:700','Keep my free word'),D('height:14px'),links('#E6D5EF'))
    return phone(b,'#2A0838')
# ===== 2 Afterglow
SO="font-family:'Sora',sans-serif;"
def glow(a,b,c,d): return f'radial-gradient(120% 70% at 15% 8%,{a} 0%,transparent 62%),radial-gradient(110% 60% at 95% 34%,{b} 0%,transparent 64%),radial-gradient(130% 60% at 20% 78%,{c} 0%,transparent 66%),{d}'
G={'lum':glow('#F2662B','#E0218A','#5B2BFF','#4A1296'),'sea':glow('#00B8A9','#1565FF','#7A2BE0','#0D2F9A'),'ros':glow('#FF4F81','#F0742E','#A0207F','#7A1466'),'grn':glow('#7FD13B','#009E7F','#0B5C8A','#04263A')}
def gw(W,H,g,w,df,sz): return wbox(W,H,G[g],D(f'position:absolute;left:18px;right:14px;bottom:16px;{SO}color:#fff',D(f'font-size:{sz}px;font-weight:300;letter-spacing:-.045em;line-height:1.1',w),D('font-size:14px;line-height:1.35;font-weight:500;margin-top:6px',df)))
def l2():
    glass='background:rgba(255,255,255,.16);box-shadow:inset 0 0 0 1px rgba(255,255,255,.3);'
    first=phone(at(28,330,334,D(f'{SO}font-size:62px;line-height:1.02;font-weight:200;letter-spacing:-.05em','A word<br>to carry<br>today'),D(f'{SO}font-size:17px;line-height:1.5;margin-top:22px','One new word a day, lit in its own color. Free, no ads, no account.'))+at(28,726,334,btn('Choose a level','#fff','#3A0A5A',font=SO)),G['lum'])
    word=phone(at(28,64,334,D('display:flex;justify-content:space-between;align-items:center',D(f'{SO}font-size:15px;font-weight:600',DT),D('display:flex;gap:8px',ib('hist','Past words','rgba(255,255,255,.18)','#fff',42),ib('gear','Settings','rgba(255,255,255,.18)','#fff',42))))+at(28,330,350,D(f'{SO}font-size:69px;font-weight:200;letter-spacing:-.065em;line-height:1','luminous'),D(f'{SO}font-size:18px;margin-top:16px;font-weight:500;display:flex;gap:10px;align-items:center',ic('vol',22),'LOO-min-us','<span>· adjective</span>'))+at(20,560,350,D(f'{SO}{glass}border-radius:30px;padding:24px;box-sizing:border-box',D('font-size:24px;line-height:1.3;font-weight:600;letter-spacing:-.02em','Giving off soft, steady light.'),D('font-size:16.500px;line-height:1.5;margin-top:12px','The harbor was luminous under the moon.'))),G['lum'])
    lock=lockscr(G['sea'],lockw('luminous','Giving off soft, steady light.'))
    hm=home(G['ros'],gw(338,158,'lum','luminous','Giving off soft, steady light.',44),gw(158,158,'lum','luminous','Giving off soft, steady light.',29),APPN)
    pts=[(60,470,'7 AM','dawn','#FFE39A'),(128,352,'11 AM','zenith','#FFFFFF'),(236,330,'3 PM','languid','#FFD0B0'),(300,444,'7 PM','dusk','#FFB3DC')]
    arc=S(390,360,'<path d="M-20 170 Q195 -30 410 170" fill="none" stroke="#fff" stroke-opacity=".55" stroke-width="1.500"/>',st='position:absolute;left:0;top:250px')
    ps=[(48,0,'7 AM','nascent'),(144,0,'11 AM','incisive'),(246,0,'3 PM','languid'),(342,0,'7 PM','halcyon')]
    dots=''
    for x,yy,t,w in ps:
        tt=(x+20)/430; X=x; Y=(1-tt)**2*170+2*tt*(1-tt)*-30+tt*tt*170
        dots+=at(X-9,196+Y+9,0,D('width:18px;height:18px;border-radius:50%;background:#fff;box-shadow:0 0 0 8px rgba(255,255,255,.25)'))
        dots+=at(X-50,196+Y+40,100,D(f'{SO}text-align:center;font-size:17px;font-weight:600',w),D(f'{SO}text-align:center;font-size:13px;margin-top:3px',t))
    paid=phone(x_()+at(28,86,290,D(f'{SO}font-size:38px;line-height:1.1;font-weight:300;letter-spacing:-.045em','New words from<br>dawn to dusk'))+arc.replace('top:250px','top:196px')+dots+at(28,424,334,D(f'{SO}font-size:16.500px;line-height:1.45;text-align:center','Meet 4 words a day, 3 of them from<br>topics you pick, and keep every one',D('font-weight:700;margin-top:8px','And a new topic of 30 words<br>every month. Next: Money, in January')))+at(20,548,350,D(f'{glass}border-radius:30px;padding:8px;box-sizing:border-box;{SO}',*[D('display:flex;justify-content:space-between;align-items:baseline;border-radius:23px;padding:12px 20px;font-size:17px;'+c,f'<span>{n}</span>',f'<span><b style="font-size:25px;letter-spacing:-.025em">{p}</b> <span style="font-size:14.5px;font-weight:400">{per}</span></span>') for n,p,per,c in(('Monthly','$4.99','a month','background:#fff;color:#3A0A5A;font-weight:700'),('Yearly','$14.99','a year','font-weight:600'))]))+at(28,690,334,btn('Get Plus','#1A0B4A','#fff',font=SO,h=54))+at(28,752,334,D(f'{SO}font-size:12.500px;line-height:1.35;font-weight:500;text-align:center','$4.99 charged today. Renews every month at $4.99 until you cancel, any time, in Settings.'),D('height:7px'),links('#fff',SO)),G['lum'])
    return [first,lock,hm,word,paid]
# ===== 3 Departures
BC="font-family:'Barlow Condensed',sans-serif;"
def flap(ch,w,h,bg='#FF2F7D',lo='#DB1360',fg='#fff'):
    return D(f'position:relative;width:{w}px;height:{h}px;border-radius:{max(3,w*.13):.0f}px;overflow:hidden;background:linear-gradient({bg} 0 50%,{lo} 50%);color:{fg};{BC}font-weight:700;font-size:{h*.86:.0f}px;line-height:{h}px;text-align:center',ch,D('position:absolute;left:0;right:0;top:calc(50% - 1px);height:2px;background:#2B0638'))
def flaps(s,w,h,g=4,**k): return D(f'display:flex;gap:{g}px',*[flap(c,w,h,**k) if c!=' ' else D(f'width:{w}px;height:{h}px;border-radius:4px;background:rgba(255,255,255,.09)') for c in s])
YE=dict(bg='#FFD21F',lo='#F2BC00',fg='#2B0638')
def l3():
    bg='#3D0A4F'
    fw=lambda W,H,w,df,cw,ch:wbox(W,H,bg,at(16,18,0,flaps(w,cw,ch,3)),D(f'position:absolute;left:16px;right:12px;bottom:14px;{BC}font-size:19px;line-height:1.15;font-weight:600;color:#fff',df))
    first=phone(at(24,120,342,D('display:flex;flex-direction:column;gap:10px',flaps('A NEW ',51,78,7),flaps('WORD  ',51,78,7,**YE),flaps('EVERY ',51,78,7),flaps('DAY   ',51,78,7,**YE)))+at(24,520,342,D(f'{IN}font-size:19px;line-height:1.45;font-weight:500','Right on time, on your Lock Screen and Home Screen. Free, with no ads and no account.'))+at(24,724,342,btn('Choose a level','#FFD21F','#2B0638',r=10)),bg)
    word=phone(at(24,64,342,D('display:flex;justify-content:space-between;align-items:center',D(f'{BC}font-size:22px;font-weight:600','Thu 24 Dec'),D('display:flex;gap:8px',ib('hist','Past words','#5C2470','#fff',42),ib('gear','Settings','#5C2470','#fff',42))))+at(24,176,342,flaps('CANDID',52,112,6))+at(24,310,342,D('display:flex;gap:6px',flaps('ADJ',30,42,3,**YE),D(f'{BC}font-size:26px;font-weight:600;line-height:42px;margin-left:8px;display:flex;gap:10px;align-items:center',ic('vol',24),'KAN-did')))+at(24,430,342,D(f'{BC}font-size:42px;line-height:1.08;font-weight:600','Honest and direct, with nothing hidden.'),D(f'{IN}font-size:18px;line-height:1.45;margin-top:18px;color:#F3D9FF','Thank you for a candid answer.'))+at(24,690,342,D(f'border-top:2px solid #6B3380;padding-top:16px;display:flex;justify-content:space-between;align-items:center;{BC}font-size:22px;font-weight:600','<span>Next word</span>',flaps('00:00',22,34,3,**YE))),bg)
    lock=lockscr('linear-gradient(170deg,#7A1FA0,#3D0A4F 60%,#FF2F7D 130%)',lockw('CANDID','Honest and direct.',ws='letter-spacing:.06em'))
    hm=home('linear-gradient(160deg,#FF8AB6,#B04BE0 60%,#5B2BD6)',fw(338,158,'CANDID','Honest and direct, with nothing hidden.',46,74),fw(158,158,'CANDID','Honest and direct.',18.5,42),APPN)
    rows=[('07:00','CANDID','Your level','Free'),('11:00','NEXUS','Work','Plus'),('15:00','TANGY','Food','Plus'),('19:00','DUSKY','Nature','Plus')]
    b=x_()+at(24,82,290,D(f'{BC}font-size:46px;line-height:1;font-weight:700','Three more<br>arrivals a day'))
    for i,(t,w,tp,st) in enumerate(rows):
        b+=at(24,210+i*72,342,D('border-top:1.500px solid #6B3380;padding-top:14px;display:flex;align-items:center;gap:12px',D(f'{BC}font-size:21px;font-weight:600;width:48px',t),flaps(w,21,38,2,**(YE if st=='Plus' else {})),D(f'{BC}font-size:19px;font-weight:600;margin-left:auto;text-align:right;line-height:1.05',tp)))
    b+=at(24,506,342,D(f'{IN}font-size:16.500px;line-height:1.45','All 8 topics, 4 words a day, and every past word kept on the board.'))
    tk=lambda a,s,on:D(f'flex:1;height:84px;box-sizing:border-box;border-radius:10px;padding:12px 16px;{BC}'+('background:#FF2F7D' if on else 'box-shadow:inset 0 0 0 2px #A55CC0'),D('font-size:32px;font-weight:700;line-height:1',a),D('font-size:19px;font-weight:600;margin-top:4px',s))
    b+=at(24,574,342,D('display:flex;gap:10px',tk('$14.99','a year',True).replace('#FF2F7D','#D9105C'),tk('$24.99','one time',False)))+at(24,676,342,btn('Board Plus','#FFD21F','#2B0638',r=10))+at(24,746,342,D(f'{IN}font-size:13px;text-align:center;color:#F3D9FF','Yearly renews until you cancel.'),D('height:14px'),links('#F3D9FF'))
    return [first,lock,hm,word,phone(b,bg)]
# ===== 4 Letter prints
BG4="font-family:'Bricolage Grotesque',sans-serif;"
PAL=[('#1B2BE8','#FFB3D1','#FFC21A'),('#FF5A36','#FFE0EA','#1B2BE8'),('#00805E','#FFC21A','#FFD9E6'),('#FFB3D1','#C4103A','#1B2BE8'),('#FFC21A','#1B2BE8','#FF5A36'),('#5A1248','#FF5A36','#FFB3D1')]
def tile(ch,x,y,s,j=0):
    k=ord(ch.lower())-97;a,b,c=PAL[(k*5+j)%6];t=k%13;r=(k//13)*90;h=s/2
    sh=[f'<circle cx="{h}" cy="{h}" r="{h}" fill="{b}"/><path d="M{h} 0a{h} {h} 0 0 1 0 {s}z" fill="{c}"/>',
     f'<path d="M0 0a{s} {s} 0 0 1 {s} {s}H0z" fill="{b}"/><circle cx="{h*.62}" cy="{s-h*.62}" r="{h*.34}" fill="{c}"/>',
     f'<path d="M0 {s}L{h} 0L{s} {s}z" fill="{b}"/><path d="M{h/2} {h}L{h} 0L{h*1.5} {h}z" fill="{c}"/>',
     f'<path d="M0 0h{h}a{h} {h} 0 0 1 0 {s}h-{h}z" fill="{b}"/><rect width="{h/2}" height="{s}" fill="{c}"/>',
     ''.join(f'<rect y="{i*s/5:.1f}" width="{s}" height="{s/5+.3:.1f}" fill="{b if i%2 else c}"/>' for i in (1,3))+f'<circle cx="{h}" cy="{h}" r="{h*.5}" fill="{c}"/>',
     f'<path d="M0 0h{s}L0 {s}z" fill="{b}"/><path d="M{s} {s}H{h}L{s} {h}z" fill="{c}"/>',
     f'<path d="M0 {h}a{h} {h} 0 0 1 {s} 0z" fill="{b}"/><path d="M0 {s}a{h} {h} 0 0 1 {s} 0z" fill="{c}"/>',
     f'<path d="M{h} 0L{s} {h}L{h} {s}L0 {h}z" fill="{b}"/><circle cx="{h}" cy="{h}" r="{h*.36}" fill="{c}"/>',
     f'<rect x="{s*.3:.1f}" width="{s*.4:.1f}" height="{s}" fill="{b}"/><circle cx="{h}" cy="{s*.24:.1f}" r="{s*.2:.1f}" fill="{c}"/>',
     f'<path d="M{s} 0a{s} {s} 0 0 1-{s} {s}V0z" fill="{b}"/><path d="M{s} {h}a{h} {h} 0 0 1-{h} {h}h{h}z" fill="{c}"/>',
     f'<path d="M0 0L{h} {h}L0 {s}z" fill="{b}"/><path d="M{s} 0L{h} {h}L{s} {s}z" fill="{c}"/>',
     f'<circle cx="{h}" cy="{h}" r="{h}" fill="{b}"/><circle cx="{h}" cy="{h}" r="{h*.62}" fill="{a}"/><circle cx="{h}" cy="{h}" r="{h*.26}" fill="{c}"/>',
     f'<path d="M0 0a{h} {h} 0 0 0 {s} 0z" fill="{b}"/><path d="M0 {s}a{h} {h} 0 0 1 {s} 0z" fill="{c}"/>'][t]
    return f'<g transform="translate({x:.1f} {y:.1f})"><rect width="{s+.4}" height="{s+.4}" fill="{a}"/><g transform="rotate({r} {h} {h})">{sh}</g></g>'
def prnt(w,W,H,cols,j=0):
    s=W/cols;rows=math.ceil(H/s);return S(W,H,''.join(tile(w[(r*cols+c+r*2)%len(w)],c*s,r*s,s,j) for r in range(rows) for c in range(cols)))
def l4():
    ink='#170B45'
    pw=lambda W,H,w,df,cols,ph,sz:wbox(W,H,'#fff',prnt(w,W,ph,cols),D(f'position:absolute;left:16px;right:12px;top:{ph+9}px;{BG4}color:{ink}',D(f'font-size:{sz}px;font-weight:800;letter-spacing:-.03em;line-height:1.05',w),D('font-size:14px;line-height:1.22;font-weight:500;margin-top:3px',df)))
    first=phone(at(0,56,390,prnt('wordaday',390,390,5))+at(26,498,338,D(f'{BG4}font-size:45px;line-height:1;font-weight:800;letter-spacing:-.04em','Every word<br>is a print'),D(f'{IN}font-size:17px;line-height:1.42;margin-top:14px','One new word a day, with art made from its own letters. Free, no ads, no account.'))+at(26,742,338,btn('Choose a level','#1B2BE8','#fff',r=16)),'#fff',ink)
    word=phone(at(0,56,390,prnt('serendipity',390,390,4))+at(284,68,0,D('display:flex;gap:8px',ib('hist','Past words','#fff',ink,42),ib('gear','Settings','#fff',ink,42)))+at(26,494,338,D(f'{BG4}font-size:58px;font-weight:800;letter-spacing:-.05em;line-height:1','serendipity'),D(f'{IN}font-size:16px;font-weight:600;margin-top:12px;display:flex;gap:8px;align-items:center',ic('vol',22,'#1B2BE8'),'sair-un-DIP-uh-tee · noun'),D(f'{BG4}font-size:26px;line-height:1.2;font-weight:600;letter-spacing:-.02em;margin-top:20px','Finding something good without looking for it.'),D(f'{IN}font-size:17px;line-height:1.42;margin-top:12px','They met by pure serendipity, in the wrong queue.')),'#fff',ink)
    lock=lockscr('linear-gradient(170deg,#1B2BE8,#5A1248 90%)',lockw('serendipity','Finding something good by luck.'))
    hm=home('linear-gradient(170deg,#8FA0FF,#FFB3D1)',pw(338,158,'serendipity','Finding something good by luck.',6,86,28),pw(158,158,'serendipity','Good luck, unplanned.',4,79,23),APPN,c=ink)
    names=['candid','quell','aplomb','nexus','tangy','zenith','lucid','terse','verve','lofty','brisk','joust','wryly','fjord','gusto','kudos','xylem','pithy','hubris','dusky']
    q=''.join(at((i%5)*78,56+(i//5)*78,0,prnt(n,78,78,2,i)) for i,n in enumerate(names))
    paid=phone(q+at(334,68,0,ib('close','Close','#fff',ink,42))+at(0,329,390,D(f'background:#fff;height:515px;padding:22px 26px;box-sizing:border-box;{IN}color:{ink}',D(f'{BG4}font-size:37px;line-height:1.02;font-weight:800;letter-spacing:-.04em','Start a bigger collection'),D('font-size:16.500px;line-height:1.45;margin-top:12px','4 prints a day instead of 1, from 8 topics. Every word you have met stays on your wall.'),D('margin-top:18px;border:2px solid #170B45;border-radius:16px;overflow:hidden',D('display:flex;justify-content:space-between;padding:15px 18px;font-size:17px;font-weight:700;background:#FFC21A','<span>Each year</span><span>$14.99</span>'),D('display:flex;justify-content:space-between;padding:15px 18px;font-size:17px;font-weight:700;border-top:2px solid #170B45','<span>Just once</span><span>$24.99</span>')),D('margin-top:16px',btn('Collect them all','#1B2BE8','#fff',r=16)),D('font-size:13px;text-align:center;margin:12px 0','Yearly renews until you cancel.'),links(ink))),'#fff',ink)
    return [first,lock,hm,word,paid]
# ===== 5 Highlighter
SG="font-family:'Schibsted Grotesk',sans-serif;"
YL='#E4FF2B';PK='#FF9BDA';AQ='#6FF2E3';OR='#FFB45C'
def hl(t,c=YL): return f'<span style="background:linear-gradient(176deg,transparent 7%,{c} 9% 91%,transparent 93%);padding:0 .14em;margin:0 -.06em">{t}</span>'
def l5():
    k='#111114'
    mw=lambda W,H,bg,w,df,sz:wbox(W,H,bg,D(f'position:absolute;left:16px;right:12px;top:15px;{SG}color:{k}',D(f'font-size:{sz}px;font-weight:900;letter-spacing:-.045em;line-height:1',w)),D(f'position:absolute;left:16px;right:12px;bottom:14px;{SG}color:{k};font-size:15.500px;line-height:1.25;font-weight:600',df))
    first=phone(at(26,104,344,D(f'{SG}font-size:66px;line-height:1.1;font-weight:800;letter-spacing:-.05em;color:{k}','Most words slide past.<br>'+hl('One a day')+' should '+hl('stick.',PK)))+at(26,610,338,D(f'{SG}font-size:18px;line-height:1.42;font-weight:500','A new word every day on your Lock Screen and Home Screen. Free, no ads, no account.'))+at(26,732,338,btn('Choose a level',k,'#fff',font=SG,r=14)),'#fff',k)
    word=phone(at(26,64,338,D('display:flex;justify-content:space-between;align-items:center',D(f'{SG}font-size:16px;font-weight:700',DT),D('display:flex;gap:8px',ib('hist','Past words','#EFEFF4',k,42),ib('gear','Settings','#EFEFF4',k,42))))+at(26,168,344,D(f'{SG}font-size:47px;line-height:1.14;font-weight:700;letter-spacing:-.04em;color:#6A6A76',f'She gave a <span style="color:{k};font-weight:900">{hl("lucid")}</span> account of a very messy night.'))+at(0,520,390,D(f'background:{YL};height:324px;padding:26px;box-sizing:border-box;{SG}color:{k}',D('font-size:17px;font-weight:700;display:flex;gap:9px;align-items:center',ic('vol',23),'LOO-sid · adjective'),D('font-size:35px;line-height:1.1;font-weight:800;letter-spacing:-.035em;margin-top:18px','Clear and easy to understand.'),D('font-size:17px;line-height:1.4;font-weight:500;margin-top:16px','Also: thinking clearly, as in a lucid moment.'))),'#fff',k)
    lock=lockscr('linear-gradient(170deg,#D61F8C,#7A2BE8 60%,#2B1A9E)',lockw('lucid','Clear and easy to understand.'))
    hm=home('linear-gradient(170deg,#C9D2FF,#F3C7EC)',mw(338,158,YL,'lucid','Clear and easy to understand.',74),mw(158,158,YL,'lucid','Clear and easy to understand.',50),APPN,c=k)
    para=f'The {hl("candid")} chef had {hl("verve",PK)}, a {hl("piquant",OR)} wit and no time for {hl("jargon",AQ)}. Her {hl("terse",PK)} notes could {hl("quell")} a kitchen, and her {hl("tangy",AQ)} broth was {hl("sublime",OR)}.'
    pr=lambda a,s,c:D(f'flex:1;border-radius:14px;padding:14px 16px;box-sizing:border-box;background:{c};{SG}color:{k}',D('font-size:29px;font-weight:900;letter-spacing:-.04em;line-height:1',a),D('font-size:15px;font-weight:600;margin-top:5px',s))
    paid=phone(at(330,62,0,ib('close','Close','#EFEFF4',k,42))+at(26,118,342,D(f'{SG}font-size:29px;line-height:1.36;font-weight:700;letter-spacing:-.03em;color:{k}',para))+at(26,486,338,D(f'{SG}font-size:21px;font-weight:800;letter-spacing:-.02em;line-height:1.25','Mark up more of the page.'),D(f'{SG}font-size:16px;line-height:1.42;font-weight:500;margin-top:6px','4 words a day, 8 topics, every past word.'))+at(26,574,338,D('display:flex;gap:10px',pr('$14.99','every year',YL),pr('$24.99','one time',PK)))+at(26,668,338,btn('Get Plus',k,'#fff',font=SG,r=14))+at(26,738,338,D(f'{SG}font-size:13px;text-align:center','Yearly renews until you cancel.'),D('height:14px'),links(k,SG)),'#fff',k)
    return [first,lock,hm,word,paid]
LOOKS={1:('In character','Every word acts out its meaning. Teeter teeters, lofty stands tall. Set on one loud, flat color.',lambda:[l1_first(),l1_lock(),l1_home(),l1_word(),l1_paid()],'Growing W','One letter that starts as a whisper and ends at full strength.'),
2:('Afterglow','Deep colored light with thin, calm lettering. Each word gets its own glow.',l2,'Glowing quote','Two quote marks lit from inside. It says words without using a letter.'),
3:('Arrivals board','Each day’s word flips into place like a station board.',l3,'Flip tile','One tile from the board, caught at the fold.'),
4:('Letter prints','Every letter has a shape, so every word makes its own piece of modern art.',l4,'Cut-paper W','A W built from four cut shapes.'),
5:('Highlighter','White page, black type, fluorescent ink. The word is shown at work in a sentence.',l5,'Marked word','A single letter with one stroke of fluorescent ink behind it.')}
