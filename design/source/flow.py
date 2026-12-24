"""The 25-step workflow, drawn in look 2 (Afterglow). flow_look1.py is the earlier version in look 1."""
from looks import *
LG=2
W2={ # word: pron, pos, meaning, example, glow colours (top left, right, bottom, base)
'luminous':('LOO-min-us','adjective','Giving off soft, steady light.','The harbor was luminous under the moon.',('#F2662B','#E0218A','#5B2BFF','#4A1296')),
'candid':('KAN-did','adjective','Honest and direct, with nothing hidden.','Thank you for a candid answer.',('#00A89B','#1565FF','#5A2BE0','#0D2F9A')),
'susurrus':('soo-SUR-us','noun','A soft whispering or rustling sound.','A susurrus of leaves followed us home.',('#3FA35B','#00806B','#0B5C8A','#04263A')),
'ebullient':('ih-BULL-yent','adjective','Overflowing with cheerful energy.','She walked out of the interview ebullient.',('#E8356C','#E0561F','#B01F86','#7A1466')),
'lofty':('LAWF-tee','adjective','Very high, or very ambitious.','The plan was lofty and the budget was not.',('#2F86EE','#2456F0','#6A35E0','#122487')),
'terse':('turss','adjective','Using few words, sometimes rudely.','His terse reply ended the meeting.',('#FF4438','#C4123F','#5A0A5A','#3A0630')),
'ephemeral':('ih-FEM-er-ul','adjective','Lasting only a short time.','The frost was ephemeral, gone by nine.',('#A44FE6','#D94A8E','#4B2BFF','#3A1896')),
'quell':('kwel','verb','To calm or put a stop to.','One phone call quelled the rumor.',('#0F9DBD','#0A5BD0','#123A9E','#071C5A')),
'meander':('mee-AN-der','verb','To wander along a winding path.','We meandered home by the river.',('#A87F0C','#1E8C5A','#0B6C8A','#053243')),
'nexus':('NEK-sus','noun','A link that ties several things together.','',('#FF8A3D','#D6336C','#3B1BD6','#2A0B6B')),
'piquant':('PEE-kunt','adjective','Pleasantly sharp or spicy.','',('#DB7A10','#E0402A','#9E1F5A','#5A0F3A')),
'verdant':('VUR-dunt','adjective','Green with healthy plants.','',('#6FB52E','#008F70','#0B5C8A','#04263A')),
}
def gl(w): return glow(*W2[w][4])
NIGHT=glow('#7A2394','#B0286F','#3A1FB8','#1D0B4F')   # quiet screens: settings, guides
GL='background:rgba(255,255,255,.14);box-shadow:inset 0 0 0 1px rgba(255,255,255,.28);'
INK='#3A0A5A'
SEA=G['sea']
def tx(t,s=17,w=500,c='#fff',lh=1.45,ex=''): return D(f'{SO}font-size:{s}px;line-height:{lh};font-weight:{w};color:{c};letter-spacing:-.01em;{ex}',t)
def big(t,s=34,w=300,lh=1.12): return D(f'{SO}font-size:{s}px;line-height:{lh};font-weight:{w};letter-spacing:-.045em;color:#fff',t)
def B2(t,main=True,h=56): return btn(t,'#fff',INK,font=SO,h=h) if main else btn(t,'rgba(255,255,255,.14)','#fff',font=SO,h=h,ex='box-shadow:inset 0 0 0 1px rgba(255,255,255,.4)')
def ta(t): return D(f'{SO}text-align:center;font-size:16px;font-weight:600;margin-top:18px;color:#fff',t)
def band(w): a,b,c,d=W2[w][4];return f'linear-gradient(95deg,{a},{b} 52%,{d})'
def rib(p,l): return ib(p,l,'rgba(255,255,255,.18)','#fff',42)
def top(t=''): return at(28,62,334,D('display:flex;align-items:center;gap:12px;height:44px',rib('back','Back'),tx(t,18,600)))
def card(w,W,H,sz,df=None,ds=14): 
    return wbox(W,H,gl(w),D(f'position:absolute;left:18px;right:14px;bottom:16px;{SO}color:#fff',D(f'font-size:{sz}px;font-weight:300;letter-spacing:-.045em;line-height:1.1',w),D(f'font-size:{ds}px;line-height:1.35;font-weight:500;margin-top:6px',df or W2[w][2])))
def first():
    return phone(at(28,330,334,big('A word<br>to carry<br>today',62,200,1.02),tx('One new word a day, lit in its own color. Free, no ads, no account.',ex='margin-top:22px'))+at(28,726,334,B2('Choose a level')),G['lum'])
def level():
    r=''
    for n,sub,w,on in(('Familiar','Words you half know','candid',0),('Sharp','Words worth using more','luminous',1),('Rare','Words few people use','susurrus',0)):
        r+=D(f'position:relative;height:150px;border-radius:28px;background:{gl(w)};box-sizing:border-box;box-shadow:'+('0 0 0 3px #fff' if on else 'inset 0 0 0 1px rgba(255,255,255,.28)'),at(20,18,0,tx(n,20,700,lh=1.15),tx(sub,14.5,500,lh=1.3,ex='margin-top:3px')),at(20,88,0,big(w,40,300,1.1)),at(284,18,0,D(f'width:32px;height:32px;border-radius:50%;background:#fff;color:{INK};display:flex;align-items:center;justify-content:center',ic('check',21,w=3)) if on else D('width:30px;height:30px;border-radius:50%;box-shadow:inset 0 0 0 2px #fff')))
    return phone(top()+at(28,122,334,big('Pick a level for<br>your words'))+at(28,218,334,D('display:flex;flex-direction:column;gap:16px',r))+at(28,744,334,B2('Show my first word')),NIGHT)
def say(w,s=17): return tx(f'<button type="button" aria-label="Hear the word" style="width:44px;height:44px;border:0;padding:0;border-radius:50%;background:rgba(255,255,255,.2);color:#fff;display:flex;align-items:center;justify-content:center;cursor:pointer">{ic("vol",22)}</button><span>{W2[w][0]}</span><span>· {W2[w][1]}</span>',s,500,ex='display:flex;gap:10px;align-items:center;margin-top:16px')
def mean(w): return D(f'{GL}border-radius:30px;padding:24px;box-sizing:border-box',tx(W2[w][2],24,600,lh=1.3,ex='letter-spacing:-.02em'),tx(W2[w][3],16.5,500,lh=1.5,ex='margin-top:12px'))
def head(date): return at(28,64,334,D('display:flex;justify-content:space-between;align-items:center',tx(date,15,600),D('display:flex;gap:8px',rib('hist','Past words'),rib('gear','Settings'))))
def firstword(): return phone(at(28,74,334,tx('Your first word',16,600))+at(28,220,350,big('luminous',69,200,1.1),say('luminous'))+at(20,416,350,mean('luminous'))+at(28,690,334,B2('Put it on my iPhone'),ta('Not now')),gl('luminous'))
def word(w='ebullient',date='Friday, December 25',t='7:03',sz=66): return phone(head(date)+at(28,316,350,big(w,sz,200,1.1),say(w))+at(20,560,350,mean(w)),gl(w),'#fff',t)
def nums(steps): return ''.join(D('display:flex;gap:14px;align-items:flex-start;margin-bottom:14px',D(f'{SO}width:32px;height:32px;border-radius:50%;background:#fff;color:{INK};font-size:16px;font-weight:700;line-height:32px;text-align:center;flex-shrink:0',str(i+1)),tx(s,17,500,lh=1.4,ex='padding-top:4px')) for i,s in enumerate(steps))
def guide(title,steps,vis,cta,alt): return phone(top()+at(28,122,334,big(title,32))+at(28,212,334,vis)+at(28,458,334,nums(steps))+at(28,696,334,B2(cta),ta(alt)),NIGHT)
def mini_lock(): return D(f'position:relative;height:222px;border-radius:26px;overflow:hidden;background:{SEA}',at(0,22,334,D(f'{SYS}text-align:center;font-size:14px;font-weight:600;color:#fff',DT),D(f'{SYS}text-align:center;font-size:66px;line-height:1.05;font-weight:600;letter-spacing:-.03em;color:#fff','9:41')),at(73,124,188,D('border-radius:16px;box-shadow:0 0 0 3px #fff;padding:7px 10px',lockw('luminous',W2['luminous'][2]))))
def mini_home(): return D(f'position:relative;height:222px;border-radius:26px;overflow:hidden;background:{WALL}',at(16,22,0,D('transform:scale(.893);transform-origin:0 0',card('luminous',338,158,46,ds=15))),*[at(16+i*80,186,0,D(f'width:56px;height:56px;border-radius:14px;background:{c}')) for i,c in enumerate(('#1E7BFF','#F2F3F7','#3D4150','#27B36A'))])
WALL='linear-gradient(170deg,#FFC2A1,#F58FB6 48%,#8E9BFF)'
DARKBAR=('bottom:8px;width:134px;height:5px;border-radius:3px;background:#fff','bottom:8px;width:134px;height:5px;border-radius:3px;background:#15131d')
def lockedit():
    sheet=D(f'position:absolute;left:0;right:0;bottom:0;height:430px;border-radius:34px 34px 0 0;background:#F4F4F8;color:#15131d;{SYS}',D('width:38px;height:5px;border-radius:3px;background:#B9B9C4;margin:9px auto 0'),D('display:flex;justify-content:space-between;align-items:center;padding:12px 22px 0;font-size:18px;font-weight:700','<span style="width:30px"></span>',APPN,ic('close',24,'#55555f')),D('text-align:center;font-size:15px;color:#55555f;margin-top:16px','Today’s word and its meaning'),D('margin:26px auto 0;width:204px;height:104px;border-radius:22px;background:#123A9E;display:flex;align-items:center;justify-content:center',D('width:180px',lockw('luminous',W2['luminous'][2]))),D('text-align:center;font-size:15px;font-weight:600;margin-top:14px','Word and meaning'))
    return phone(at(0,78,390,D(f'{SYS}text-align:center;font-size:19px;font-weight:600',DT),D(f'{SYS}text-align:center;font-size:98px;line-height:1.05;font-weight:600;letter-spacing:-.03em','9:41'))+at(33,226,324,D(f'height:84px;border-radius:18px;box-shadow:inset 0 0 0 1.500px rgba(255,255,255,.75);{SYS}display:flex;align-items:center;justify-content:center;gap:8px;font-size:16px;font-weight:600',ic('plus',20),'Add Widgets'))+sheet,SEA).replace(*DARKBAR)
def homeadd():
    body=D(f'position:absolute;left:0;right:0;bottom:0;top:62px;border-radius:34px 34px 0 0;background:#F4F4F8;color:#15131d;{SYS}',D('display:flex;justify-content:flex-end;padding:18px 20px 0',ic('close',26,'#55555f')),D('display:flex;flex-direction:column;align-items:center;gap:8px;margin-top:2px',logo(LG,52),D('font-size:26px;font-weight:700;letter-spacing:-.02em',APPN),D('font-size:16px;color:#55555f','A new word every day')),D('margin:44px 26px 0',card('luminous',338,158,46,ds=15)),D('display:flex;gap:8px;justify-content:center;margin-top:28px',*[D(f'width:8px;height:8px;border-radius:4px;background:{c}') for c in('#C4C4CE','#15131d','#C4C4CE')]),D('text-align:center;font-size:15px;color:#55555f;margin-top:14px','Small, medium or large'),D('position:absolute;left:26px;right:26px;bottom:42px',btn(ic('plus',20,w=2.6)+'Add Widget','#1673FF','#fff',font=SYS,h=54,r=27)))
    return phone(body,'#4A4A78').replace(*DARKBAR)
def lock(w='luminous',date=DT,time='9:41'): return lockscr(SEA,lockw(w,W2[w][2]),date,time)
def homes(): return home(WALL,card('luminous',338,158,46,ds=15),card('luminous',158,158,29),APPN,c='#2A0B4B')
def past(plus=False):
    rows=[('ebullient','Today'),('luminous','Thu 24'),('lofty','Wed 23'),('terse','Tue 22'),('ephemeral','Mon 21'),('quell','Sun 20'),('meander','Sat 19')]
    if plus: rows=[('verdant','Today, 7 PM'),('piquant','Today, 3 PM'),('nexus','Today, 11 AM'),('ebullient','Today, 7 AM')]+rows[1:]
    h=66 if plus else 70
    r=''.join(D(f'height:{h}px;background:{band(w)};display:flex;align-items:center;justify-content:space-between;padding:0 28px;box-sizing:border-box',big(w,31,300,1.2),tx(d,14.5,600)) for w,d in rows)
    end='' if plus else at(28,644,334,tx('Your last 7 days stay free.',17,700),tx('Plus keeps every word you have met.',15.5),D('margin-top:16px',B2('See Plus',h=54)))
    return phone(top('Past words')+at(0,124,390,r)+end,NIGHT,t='9:41' if plus else '7:04')
def row(l,v='',lk=False,first=False): return D('display:flex;align-items:center;justify-content:space-between;min-height:54px;padding:0 16px 0 18px;'+('' if first else 'border-top:1px solid rgba(255,255,255,.2)'),tx(l,16.5,500),D(f'display:flex;align-items:center;gap:8px;{SO}font-size:14.500px;font-weight:{600 if lk else 500};color:{"#FFD59E" if lk else "#fff"}',v,ic('lock' if lk else 'chev',17)))
def settings(plus=False):
    def sec(t,*r): return D('margin-bottom:20px',tx(t,14.5,600,ex='margin:0 0 9px 18px'),D(f'{GL}border-radius:24px;overflow:hidden',*r))
    return phone(top('Settings')+at(20,122,350,sec('My words',row('Level','Sharp',first=True),row('Topics','3 on' if plus else 'Plus',not plus),row('Words a day','4' if plus else '1, or 4 with Plus',not plus)),sec('Widgets',row('Add to Lock Screen',first=True),row('Add to Home Screen'),row('Widget not showing?')),sec(APPN,row('Plus','On, renews Jan 25' if plus else 'See what it adds',first=True),row('Restore purchase'),row('About the words'))),NIGHT)
TP=[('Work',('#FF8A3D','#D6336C','#3B1BD6','#2A0B6B'),1),('People',('#D99A1E','#D9542E','#A0207F','#5A0F4A'),0),('Feelings',('#FF6FA8','#C22E9E','#6A2BE0','#4A1296'),0),('Debate',W2['terse'][4],0),('Food',W2['piquant'][4],1),('Nature',W2['verdant'][4],1),('Arts',W2['ephemeral'][4],0),('Exams',W2['lofty'][4],0)]
def topics(on=False):
    g=''.join(D(f'position:relative;height:94px;border-radius:24px;background:{glow(*b)};box-shadow:'+('0 0 0 3px #fff' if on and s else 'inset 0 0 0 1px rgba(255,255,255,.28)'),at(18,0,0,D(f'{SO}font-size:23px;line-height:94px;font-weight:400;letter-spacing:-.04em;color:#fff',n)),D('position:absolute;right:14px;top:14px;color:#fff',(ic('check',22,w=3) if s else '') if on else ic('lock',18))) for n,b,s in TP)
    foot=tx('Your level word still comes every morning. The other 3 come from these topics.',15.5)+D('margin-top:16px',B2('Done')) if on else tx('Tap a topic to see 3 of its words first.',15.5)+D('margin-top:16px',B2('See Plus'))
    return phone(top('Topics')+at(28,122,334,big('Pick your topics' if on else 'Choose what your<br>words are about',31))+at(28,214 if not on else 186,334,D('display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:14px',g))+at(28,664,334,foot),NIGHT)
def topicpeek():
    ws=[('piquant','Pleasantly sharp or spicy.'),('succulent','Juicy, tender and good to eat.'),('al dente','Cooked but still firm to bite.')]
    return phone(top()+at(28,130,334,big('Food',72,200,1.1))+at(20,250,350,D(f'{GL}border-radius:30px;padding:6px 22px;box-sizing:border-box',*[D('padding:17px 0 18px;'+('border-top:1px solid rgba(255,255,255,.28)' if i else ''),big(w,32,300,1.15),tx(d,16,500,ex='margin-top:6px')) for i,(w,d) in enumerate(ws)]))+at(28,682,334,tx('120 food words come with Plus.',16,600),D('margin-top:16px',B2('See Plus'))),gl('piquant'))
def paid(): return l2()[4]
def monthly():
    def t(n,b,new=False): return D(f'position:relative;height:94px;border-radius:24px;background:{glow(*b)};box-shadow:inset 0 0 0 1px rgba(255,255,255,.28);display:flex;flex-direction:column;justify-content:center;padding-left:18px;box-sizing:border-box',D(f'{SO}font-size:23px;letter-spacing:-.04em;color:#fff',n),tx('New this month',13,600) if new else '')
    old=[(n,b) for n,b,s in TP][4:]
    g=lambda x:D('display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:14px',x)
    return phone(at(28,112,334,g(''.join(t(n,b) for n,b in old)),D('height:26px'),big('A new topic every month',20,700),D('height:14px'),g(t('Romance',('#F0368C','#C81E5A','#8A1FB0','#5A0A5A'),True)+t('Money',('#C4860A','#C05A14','#9A2A5E','#4A1038'))),D('height:14px'),D(f'{GL}border-radius:24px;padding:4px 20px;box-sizing:border-box',D('padding:9px 0',tx('Coming',14.5,600)),*[D('display:flex;justify-content:space-between;border-top:1px solid rgba(255,255,255,.28);padding:10px 0',tx(n,17,600),tx(m,15.5,500)) for n,m in(('Weather','March'),('Travel','April'),('Law','May'),('Sea','June'))]))+top('Topics')+at(28,738,334,B2('Done')),NIGHT)
def newcard():
    return phone(head('Friday, February 12')+at(28,196,350,big('lofty',88,200,1.1),say('lofty'))+at(28,392,334,tx(W2['lofty'][2],23,600,lh=1.3),tx(W2['lofty'][3],16.5,500,ex='margin-top:10px'))+at(16,590,358,D(f'background:#fff;color:{INK};border-radius:30px;padding:22px;box-sizing:border-box',tx('New this month: Romance',19,700,INK),tx('30 new words. Add it to your topics?',15.5,500,INK,ex='margin-top:8px'),D('display:flex;gap:10px;margin-top:16px',btn('Add it','#5B1FD0','#fff',font=SO,h=50),btn('Not now','#EADFFF',INK,font=SO,h=50)))),gl('lofty'))
def over(sheet):
    s=paid();i=s.rindex('<div style="position:absolute;left:0;right:0;top:0;height:54px');return s[:i]+sheet+s[i:]
def pay():
    return over(D('position:absolute;inset:0;background:rgba(10,0,30,.55);z-index:7')+D(f'position:absolute;left:8px;right:8px;bottom:8px;height:392px;border-radius:44px;background:#F7F7FA;color:#15131d;z-index:8;{SYS};padding:24px;box-sizing:border-box',D('display:flex;justify-content:space-between;align-items:center;font-size:20px;font-weight:700','<span>App Store</span>',ic('close',24,'#55555f')),D('display:flex;gap:14px;align-items:center;margin-top:22px',logo(LG,62),D('',D('font-size:17px;font-weight:700',APPN+' Plus'),D('font-size:15px;color:#55555f;margin-top:3px','Monthly subscription'))),D('background:#fff;border-radius:18px;padding:16px;margin-top:20px',D('font-size:17px;font-weight:600','$4.99 per month'),D('font-size:14px;line-height:1.4;color:#55555f;margin-top:5px','Starting today. Renews until canceled.')),D('margin-top:30px;text-align:center;font-size:17px;font-weight:600','Confirm with Side Button'),D('margin:16px auto 0;width:46px;height:46px;border-radius:14px;border:3px solid #1673FF;box-sizing:border-box;color:#1673FF;display:flex;align-items:center;justify-content:center',ic('check',26,w=3))))
def nocharge():
    return over(D('position:absolute;inset:0;background:rgba(16,2,40,.7);z-index:7')+D(f'position:absolute;left:28px;right:28px;top:300px;border-radius:30px;background:#fff;color:{INK};z-index:8;padding:26px;box-sizing:border-box',big('Nothing was charged',27,400).replace('color:#fff','color:'+INK),tx('The App Store did not complete the payment. Your free word a day carries on.',16,500,INK,1.45,'margin-top:12px'),D('margin-top:20px',btn('Try again','#5B1FD0','#fff',font=SO,h=52)),D(f'{SO}text-align:center;font-size:16px;font-weight:600;margin-top:18px','Not now')))
def fourday():
    r=[D('display:flex;gap:14px;align-items:center',D(f'{SYS}width:52px;font-size:15px;font-weight:700;color:#fff;text-align:right',t),card(w,272,146,40)) for t,w in(('7 AM','ebullient'),('11 AM','nexus'),('3 PM','piquant'),('7 PM','verdant'))]
    return phone(at(18,72,356,D('display:flex;flex-direction:column;gap:20px',*r))+at(18,752,356,D(f'{SYS}text-align:center;font-size:15px;font-weight:600;color:#fff','One widget, seen at four times of day')),'linear-gradient(170deg,#2B2F6B,#3E3A8C 50%,#1A1746)')
def ended():
    return phone(head('Saturday, December 25')+at(28,196,350,big('lofty',88,200,1.1),say('lofty'))+at(28,392,334,tx(W2['lofty'][2],23,600,lh=1.3),tx(W2['lofty'][3],16.5,500,ex='margin-top:10px'))+at(16,560,358,D(f'background:#fff;color:{INK};border-radius:30px;padding:22px;box-sizing:border-box',tx('Plus has ended',19,700,INK),tx('You are back to one free word a day. Your topics and past words are saved if you return.',15.5,500,INK,ex='margin-top:8px'),D('display:flex;gap:10px;margin-top:16px',btn('Got it','#5B1FD0','#fff',font=SO,h=50),btn('See Plus','#EADFFF',INK,font=SO,h=50)))),gl('lofty'))
def about():
    it=lambda i,h,t:D('padding:14px 0 16px;'+('border-top:1px solid rgba(255,255,255,.28)' if i else ''),tx(h,17.5,700),tx(t,15,500,ex='margin-top:4px'))
    its=[('No made-up words','Every word is in Open English WordNet, a public dictionary database.'),('Written plainly','We rewrite each meaning in short, clear English and write every example.'),('Said aloud','Your iPhone’s own voice reads the word, even with no internet.'),('Credits','Open English WordNet (CC BY 4.0), Princeton WordNet, CMU Pronouncing Dictionary.')]
    return phone(top('About the words')+at(28,122,334,big('2,058 real words,<br>each one checked',31))+at(20,212,350,D(f'{GL}border-radius:30px;padding:6px 22px;box-sizing:border-box',*[it(i,h,t) for i,(h,t) in enumerate(its)]))+at(28,744,334,B2('Report a mistake')),NIGHT)
def helpw():
    it=lambda n,h,t:D('display:flex;gap:14px;margin-bottom:22px',D(f'{SO}width:32px;height:32px;border-radius:50%;background:#fff;color:{INK};font-size:16px;font-weight:700;line-height:32px;text-align:center;flex-shrink:0',str(n)),D('',tx(h,18,700,lh=1.35),tx(t,15.5,500,ex='margin-top:4px')))
    return phone(top('Widget not showing?')+at(28,130,334,big('Three quick fixes',33))+at(28,204,334,it(1,'Open Duskword once','A new widget needs the app to have been opened first.')+it(2,'Not in the list of apps?','Restart your iPhone, then look for Duskword again.')+it(3,'Yesterday’s word still there?','Changes can run a few minutes late. Open the app to refresh it now.'))+at(28,672,334,B2('Refresh my widgets'),D('margin-top:12px',B2('Show me how to add one',False))),NIGHT)
S_=[
('Getting started',[
 ('First open',first,'What it does and what it costs, on one screen. No sign-up.'),
 ('Pick a level',level,'Three levels, with a real word from each. Sharp is already picked.'),
 ('First word',firstword,'The word shows right away, before any setup. Tap the speaker to hear it.'),
 ('Lock Screen guide',lambda:guide('Put it on your Lock Screen',['Touch and hold your Lock Screen, then tap Customize','Tap Add Widgets, then Duskword','Tap the word, then Done'],mini_lock(),'I’ve added it','Skip to Home Screen'),'Apple does not let apps add their own widget, so we show the 3 steps.'),
 ('Adding it',lockedit,'This screen belongs to the iPhone. The person taps the word to add it.')]),
('On the iPhone',[
 ('On the Lock Screen',lock,'Word and meaning. Apple shows Lock Screen widgets in one color.'),
 ('Home Screen guide',lambda:guide('Add it to your Home Screen',['Touch and hold an empty spot, tap Edit, then Add Widget','Search for Duskword','Pick a size, then tap Add Widget'],mini_home(),'I’ve added it','Not now'),'Optional. The Lock Screen one works alone.'),
 ('Picking a size',homeadd,'The iPhone’s own widget screen. All three sizes are free.'),
 ('On the Home Screen',homes,'The word sits in its own colored light. Every size shows the same word.'),
 ('The next day',lambda:lock('ebullient','Friday, December 25','7:02'),'A new word arrives after midnight. No internet needed.')]),
('Every day',[
 ('Tap the widget',word,'Opens the full word: how to say it, what it means, one example.'),
 ('Past words',past,'The last 7 days are free. Tap any word to reopen it.'),
 ('Settings',settings,'Paid items show a lock before the tap, never after.'),
 ('Topics',topics,'All 8 topics are visible, and the monthly ones are listed below them. Locked ones can still be opened.'),
 ('Look inside a topic',topicpeek,'Three real words from the topic, before any talk of paying.')]),
('Buying Plus',[
 ('Plus',paid,'Four lights cross the sky, one for each word of the day. Both prices are in plain sight. It comes up by itself once ever, on day two, after the word has been read.'),
 ('Pay with Apple',pay,'Apple’s own payment sheet. We never see a card.'),
 ('If the payment fails',nocharge,'Says plainly that nothing was charged.'),
 ('Pick topics',lambda:topics(True),'After paying, they land back on Topics, now unlocked.'),
 ('Four words a day',fourday,'The same widget changes at 7 AM, 11 AM, 3 PM and 7 PM.')]),
('Later on',[
 ('Every past word',lambda:past(True),'With Plus, nothing drops off the end of the list.'),
 ('Settings with Plus',lambda:settings(True),'Shows what is on and when it renews. Apple’s own page switches between monthly and yearly.'),
 ('If the widget is stuck',helpw,'Fixes for the most common widget complaints.'),
 ('About the words',about,'Where the words come from, the credits, and a way to report a mistake.'),
 ('When Plus ends',ended,'Back to one free word a day. Nothing is deleted.')]),
('New every month',[
 ('The monthly topics',monthly,'What is new this month, and what is coming. One new topic of 30 words a month, with Plus.'),
 ('When one opens',newcard,'People with Plus see this once a month, on the first day they open the app.')])]
def flow(B,cell,board):
    n=0;y=0;H=60*2+52+866+110
    for i,(t,ps) in enumerate(S_):
        W=60*2+len(ps)*412+(len(ps)-1)*56
        cs=[]
        for a,f,sub in ps: n+=1;cs.append(cell(a,f(),sub,n))
        B[f'Flow{i+1}.dc.html']=(f'{n-len(ps)+1} to {n}: {t}',W,H,board(W,H,D('display:flex;gap:56px',*cs)),'flow',y);y+=H+140
