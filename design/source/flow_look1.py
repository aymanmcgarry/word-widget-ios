from looks import *
WD['nexus']=('NEK-sus','noun','A link that ties several things together.','','#FF5B1F','#2A0838','');WD['piquant']=('PEE-kunt','adjective','Pleasantly sharp or spicy.','','#C6F135','#17324D','');WD['verdant']=('VUR-dunt','adjective','Green with healthy plants.','','#00795A','#E9FFD6','')
AU='#2A0838';LM='#C6F135';OR1='#FF8A5B'
def H1(t,s=33,c='#fff'): return D(f'{AB}{fv(100,800)}font-size:{s}px;line-height:1.08;letter-spacing:-.02em;color:{c}',t)
def T(t,s=17,c='#EBDCF2',w=500): return D(f'{IN}font-size:{s}px;line-height:1.42;font-weight:{w};color:{c}',t)
def top(title,back=True,close=False): return at(26,62,338,D('display:flex;align-items:center;gap:12px;height:44px',ib('back','Back','#451F57','#fff',42) if back else '',D(f'{IN}font-size:18px;font-weight:700;color:#fff',title)))
def dim(*c,wall): return phone(''.join(c),wall,'#fff')
def level():
    r=''
    for i,(n,sub,w,sz,h,y) in enumerate([('Familiar','Words you half know','candid',46,0,8),('Sharp','Words worth using more','teeter',46,1,14),('Rare','Words few people use','susurrus',44,0,8)]):
        p,ps,df,e,bg,fg,s=WD[w]
        r+=D(f'position:relative;height:158px;border-radius:26px;background:{bg};color:{fg};overflow:hidden;box-sizing:border-box;'+('box-shadow:0 0 0 4px #2A0838,0 0 0 7px #fff' if h else ''),at(20,18,0,D(f'{IN}font-size:21px;font-weight:700;line-height:1.1',n),D(f'{IN}font-size:15px;font-weight:600;margin-top:3px',sub)),at(20,78+y,0,act(w,sz)),at(286,16,0,D(f'width:34px;height:34px;border-radius:50%;background:{fg};color:{bg};display:flex;align-items:center;justify-content:center',ic('check',22,w=3)) if h else D(f'width:30px;height:30px;border-radius:50%;box-shadow:inset 0 0 0 2.500px {fg}')))
    return phone(top('')+at(26,122,338,H1('How big should your words be?',31))+at(26,206,338,D('display:flex;flex-direction:column;gap:16px',r))+at(26,730,338,btn('Show my first word','#fff',AU)),AU).replace('>'+'9:41<','>9:41<')
def firstword():
    s=l1_word()
    return s.replace('</button></div></div>','</button></div></div>',1)
def firstword2():
    p,ps,df,e,bg,fg,s=WD['teeter']
    return phone(at(26,70,338,D(f'{IN}font-size:16px;font-weight:700','Your first word'))+at(24,220,0,act('teeter',88))+at(26,410,338,D(f'{IN}',D('display:flex;align-items:center;gap:12px;margin-bottom:16px',f'<button type="button" style="{IN}height:46px;padding:0 18px 0 14px;border:0;border-radius:23px;background:{fg};color:{bg};font-size:17px;font-weight:700;display:flex;align-items:center;gap:8px">{ic("vol",22)}{p}</button>',D('font-size:16px;font-weight:600',ps)),D('font-size:28px;line-height:1.16;font-weight:700;letter-spacing:-.015em',df),D('font-size:18px;line-height:1.4;font-weight:500;margin-top:12px',e)))+at(26,684,338,btn('Put it on my iPhone',fg,'#fff'),D(f'{IN}text-align:center;font-size:16px;font-weight:700;margin-top:18px','Not now')),bg,fg)
def guide(title,steps,vis,cta,alt=''):
    r=''.join(D('display:flex;gap:14px;align-items:flex-start;margin-bottom:15px',D(f'{AB}{fv(100,800)}width:32px;height:32px;border-radius:50%;background:{OR1};color:{AU};font-size:17px;line-height:32px;text-align:center;flex-shrink:0',str(i+1)),D(f'{IN}font-size:18px;line-height:1.35;font-weight:600;color:#fff;padding-top:4px',s)) for i,s in enumerate(steps))
    return phone(top('')+at(26,122,338,H1(title,31))+at(26,212,338,vis)+at(26,460,338,r)+at(26,706,338,btn(cta,'#fff',AU),D(f'{IN}text-align:center;font-size:16px;font-weight:700;margin-top:18px;color:#fff',alt)),AU)
LW='linear-gradient(165deg,#5B1BB8,#C22E7E 55%,#FF6A3D)'
def mini_lock(): return D(f'position:relative;height:222px;border-radius:26px;overflow:hidden;background:{LW}',at(0,22,338,D(f'{SYS}text-align:center;font-size:14px;font-weight:600;color:#fff',DT),D(f'{SYS}text-align:center;font-size:66px;line-height:1.05;font-weight:600;letter-spacing:-.03em;color:#fff','9:41')),at(75,124,188,D('border-radius:16px;box-shadow:0 0 0 3px #C6F135;padding:7px 10px',lockw('teeter',WD['teeter'][2]))))
def mini_home(): return D(f'position:relative;height:222px;border-radius:26px;overflow:hidden;background:{W1}',at(18,22,0,D('transform:scale(.893);transform-origin:0 0',aw('teeter',338,158,72,22,40,dsz=17))))
def lockedit():
    sheet=D(f'position:absolute;left:0;right:0;bottom:0;height:430px;border-radius:34px 34px 0 0;background:#F4F4F8;color:#15131d;{SYS}',D('width:38px;height:5px;border-radius:3px;background:#B9B9C4;margin:9px auto 0'),D('display:flex;justify-content:space-between;align-items:center;padding:12px 22px 0;font-size:18px;font-weight:700','<span style="width:30px"></span>',APPN,ic('close',24,'#55555f')),D('text-align:center;font-size:15px;color:#55555f;margin-top:16px','Today’s word and its meaning'),D(f'margin:26px auto 0;width:204px;height:104px;border-radius:22px;background:#3A2250;display:flex;align-items:center;justify-content:center',D('width:180px',lockw('teeter',WD['teeter'][2]))),D('text-align:center;font-size:15px;font-weight:600;margin-top:14px','Word and meaning'),D('display:flex;gap:7px;justify-content:center;margin-top:20px',D('width:8px;height:8px;border-radius:4px;background:#15131d'),D('width:8px;height:8px;border-radius:4px;background:#C4C4CE')))
    return phone(at(0,78,390,D(f'{SYS}text-align:center;font-size:19px;font-weight:600',DT),D(f'{SYS}text-align:center;font-size:98px;line-height:1.05;font-weight:600;letter-spacing:-.03em','9:41'))+at(33,226,324,D(f'height:84px;border-radius:18px;box-shadow:inset 0 0 0 1.500px rgba(255,255,255,.75);{SYS}display:flex;align-items:center;justify-content:center;gap:8px;font-size:16px;font-weight:600',ic('plus',20),'Add Widgets'))+sheet,LW,'#fff').replace('bottom:8px;width:134px;height:5px;border-radius:3px;background:#fff','bottom:8px;width:134px;height:5px;border-radius:3px;background:#15131d')
def homeadd():
    body=D(f'position:absolute;left:0;right:0;bottom:0;top:62px;border-radius:34px 34px 0 0;background:#F4F4F8;color:#15131d;{SYS}',D('display:flex;justify-content:flex-end;padding:18px 20px 0',ic('close',26,'#55555f')),D('display:flex;flex-direction:column;align-items:center;gap:8px;margin-top:2px',logo(1,52),D('font-size:26px;font-weight:700;letter-spacing:-.02em',APPN),D('font-size:16px;color:#55555f','A new word every day')),D('margin:44px 26px 0',aw('teeter',338,158,72,22,40,dsz=17)),D('display:flex;gap:8px;justify-content:center;margin-top:28px',*[D(f'width:8px;height:8px;border-radius:4px;background:{c}') for c in('#C4C4CE','#15131d','#C4C4CE')]),D('text-align:center;font-size:15px;color:#55555f;margin-top:14px','Small, medium or large'),D('position:absolute;left:26px;right:26px;bottom:42px',btn(ic('plus',20,w=2.6)+'Add Widget','#1673FF','#fff',font=SYS,h=54,r=27)))
    return phone(body,'#5A4A6A','#fff').replace('bottom:8px;width:134px;height:5px;border-radius:3px;background:#fff','bottom:8px;width:134px;height:5px;border-radius:3px;background:#15131d')
def past(plus=False):
    rows=[('ebullient','Today',27,16),('teeter','Thu 24',34,10),('lofty','Wed 23',23,30),('terse','Tue 22',34,2),('ephemeral','Mon 21',32,2),('quell','Sun 20',30,4),('meander','Sat 19',31,6)]
    if plus: rows=[('verdant','Today, 7 PM',34,2),('piquant','Today, 3 PM',34,2),('nexus','Today, 11 AM',34,2),('ebullient','Today, 7 AM',27,16),('teeter','Thu 24',34,10),('lofty','Wed 23',23,30),('terse','Tue 22',34,2),('ephemeral','Mon 21',32,2),('quell','Sun 20',30,4),('meander','Sat 19',31,6)]
    h=72 if not plus else 66
    r=''.join(D(f'position:relative;height:{h}px;background:{WD[w][4]};color:{WD[w][5]};overflow:hidden',at(26,(h-34)/2+dy*.55,0,act(w,sz)),D(f'position:absolute;right:26px;top:{h/2-10:.0f}px;{IN}font-size:15px;font-weight:700',d)) for w,d,sz,dy in rows)
    end='' if plus else at(26,656,338,T('Your last 7 days stay free.',18,'#fff',700),T('Plus keeps every word you have met.',16),D('margin-top:16px',btn('See Plus',OR1,AU,h=52)))
    return phone(top('Past words')+at(0,124,390,r)+end,AU)
def row(l,v='',lock=False,p=''): return D(f'display:flex;align-items:center;justify-content:space-between;min-height:56px;border-top:1.500px solid #51305F;{IN}font-size:18px;font-weight:600;color:#fff',f'<span>{l}</span>',D(f'display:flex;align-items:center;gap:8px;font-size:16px;color:{LM if lock else "#DCC6E8"}',v,ic('lock' if lock else 'chev',18)))
def settings(plus=False):
    def sec(t,*r): return D('margin-bottom:26px',D(f'{IN}font-size:15px;font-weight:700;color:{OR1};margin-bottom:8px',t),*r)
    return phone(top('Settings')+at(26,130,338,sec('My words',row('Level','Sharp'),row('Topics','3 on' if plus else 'Plus',not plus),row('Words a day','4' if plus else '1, or 4 with Plus',not plus)),sec('Widgets',row('Add to Lock Screen'),row('Add to Home Screen'),row('Widget not showing?')),sec('Duskword',row('Plus','On, renews Dec 25' if plus else 'See what it adds'),row('Restore purchase'),row('About the words'))),AU)
TP=[('Work','#FF5B1F',AU,True),('People','#FFC414','#10316B',False),('Feelings','#FF7DB4','#56041F',False),('Debate','#C8102E','#FFE14A',False),('Food',LM,'#17324D',True),('Nature','#00795A','#E9FFD6',True),('Arts','#6B22E8','#FFE3D6',False),('Exams','#2438FF','#FFD3EA',False)]
def topics(on=False):
    g=''.join(D(f'position:relative;height:96px;border-radius:20px;background:{b};color:{f};box-sizing:border-box;'+('box-shadow:0 0 0 3px #2A0838,0 0 0 6px #fff;' if on and s else ''),at(16,0,0,D(f'{AB}{fv(100,800)}font-size:23px;line-height:96px;letter-spacing:-.02em',n)),D(f'position:absolute;right:14px;top:14px;color:{f}',ic('check',22,w=3) if on and s else ('' if on else ic('lock',18)))) for n,b,f,s in TP)
    head='Pick your topics' if on else 'Choose what your words are about'
    foot=(T('Your level word still comes every morning. The other 3 come from these topics.',16)+D('margin-top:16px',btn('Done','#fff',AU))) if on else (T('Tap a topic to see 3 of its words first.',16)+D('margin-top:16px',btn('See Plus',OR1,AU)))
    return phone(top('Topics')+at(26,122,338,H1(head,29))+at(26,206,338,D('display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:14px',g))+at(26,664,338,foot),AU)
def topicpeek():
    ws=[('piquant','adjective','Pleasantly sharp or spicy.'),('succulent','adjective','Juicy, tender and good to eat.'),('al dente','adjective','Cooked but still firm to bite.')]
    return phone(at(26,62,338,ib('back','Back','#17324D',LM,42))+at(26,126,338,H1('Food',68,'#17324D'))+at(26,230,338,*[D(f'border-top:2.500px solid #17324D;padding:14px 0 20px;color:#17324D;{IN}',D(f'{AB}{fv(100,800)}font-size:33px;letter-spacing:-.02em;line-height:1.1',w),D('font-size:18px;line-height:1.35;font-weight:600;margin-top:8px',d)) for w,p,d in ws])+at(26,656,338,D(f'{IN}font-size:17px;font-weight:600;line-height:1.4;color:#17324D','120 food words come with Plus.'),D('margin-top:16px',btn('See Plus','#17324D','#fff'))),LM,'#17324D')
def pay():
    s=l1_paid()
    sheet=D('position:absolute;inset:0;background:rgba(0,0,0,.5);z-index:7')+D(f'position:absolute;left:8px;right:8px;bottom:8px;height:392px;border-radius:44px;background:#F7F7FA;color:#15131d;z-index:8;{SYS};padding:24px;box-sizing:border-box',D('display:flex;justify-content:space-between;align-items:center;font-size:20px;font-weight:700','<span>App Store</span>',ic('close',24,'#55555f')),D('display:flex;gap:14px;align-items:center;margin-top:22px',logo(1,62),D('',D('font-size:17px;font-weight:700',APPN+' Plus'),D('font-size:15px;color:#55555f;margin-top:3px','Yearly subscription'))),D('background:#fff;border-radius:18px;padding:16px;margin-top:20px',D('display:flex;justify-content:space-between;font-size:17px;font-weight:600','<span>$14.99 per year</span>'),D('font-size:14px;line-height:1.4;color:#55555f;margin-top:5px','Starting today. Renews until canceled.')),D('margin-top:30px;text-align:center;font-size:17px;font-weight:600','Confirm with Side Button'),D('margin:16px auto 0;width:46px;height:46px;border-radius:14px;border:3px solid #1673FF;box-sizing:border-box;color:#1673FF;display:flex;align-items:center;justify-content:center',ic('check',26,w=3)))
    i=s.rindex('<div style="position:absolute;left:0;right:0;top:0;height:54px'); return s[:i]+sheet+s[i:]
def nocharge():
    s=l1_paid();al=D('position:absolute;inset:0;background:rgba(20,2,30,.72);z-index:7')+D(f'position:absolute;left:26px;right:26px;top:300px;border-radius:30px;background:#fff;color:{AU};z-index:8;padding:26px;box-sizing:border-box;{IN}',H1('Nothing was charged',27,AU),D('font-size:17px;line-height:1.42;font-weight:500;margin-top:12px','The App Store did not complete the payment. Your free word a day carries on.'),D('margin-top:20px',btn('Try again',AU,'#fff',h=52)),D('text-align:center;font-size:16px;font-weight:700;margin-top:18px','Not now'))
    i=s.rindex('<div style="position:absolute;left:0;right:0;top:0;height:54px'); return s[:i]+al+s[i:]
def fourday():
    rs=[('7 AM','teeter','Your level',52,30),('11 AM','candid','Work',50,12),('3 PM','crescendo','Food','',0),('7 PM','meander','Nature',50,30)]
    def wd(t,w,tp,sz,dy,df,bg,fg,art): return D('display:flex;gap:14px;align-items:center',D(f'{SYS}width:52px;font-size:15px;font-weight:700;color:#fff;text-align:right',t),wbox(272,146,bg,D(f'color:{fg}',at(20,dy,0,art),D(f'position:absolute;left:16px;right:14px;bottom:14px;{IN}font-size:15.500px;line-height:1.25;font-weight:600',df))))
    pl=lambda w,sz,a=100:D(f'{AB}{fv(a,850)}font-size:{sz}px;line-height:1;letter-spacing:-.03em',w)
    r=[wd('7 AM','','',0,44,WD['ebullient'][2],WD['ebullient'][4],WD['ebullient'][5],act('ebullient',46)),wd('11 AM','','',0,24,'A link that ties several things together.',WD['nexus'][4],WD['nexus'][5],pl('nexus',62,115)),wd('3 PM','','',0,24,'Pleasantly sharp or spicy.',LM,'#17324D',pl('piquant',54,95)),wd('7 PM','','',0,24,WD['verdant'][2],WD['verdant'][4],WD['verdant'][5],pl('verdant',52,98))]
    return phone(at(18,72,356,D('display:flex;flex-direction:column;gap:20px',*r))+at(18,752,356,D(f'{SYS}text-align:center;font-size:15px;font-weight:600;color:#fff','One widget, seen at four times of day')),'linear-gradient(170deg,#FF9A76,#D1408E 45%,#4B1FA8)')
def ended():
    p,ps,df,e,bg,fg,s=WD['lofty']
    return phone(at(26,64,338,D('display:flex;justify-content:space-between;align-items:center',D(f'{IN}font-size:16px;font-weight:700','Saturday, December 25'),D('display:flex;gap:8px',ib('hist','Past words',fg,bg,42),ib('gear','Settings',fg,bg,42))))+at(26,214,0,act('lofty',78))+at(26,392,338,D(f'{IN}font-size:27px;line-height:1.16;font-weight:700',df),D(f'{IN}font-size:17px;line-height:1.4;font-weight:500;margin-top:10px',e))+at(16,560,358,D(f'background:{fg};color:#fff;border-radius:28px;padding:22px;box-sizing:border-box;{IN}',D('font-size:20px;font-weight:700','Your Plus year has ended'),D('font-size:16.500px;line-height:1.42;margin-top:8px','You are back to one free word a day. Your topics and past words are saved if you return.'),D('display:flex;gap:10px;margin-top:16px',btn('Got it','#fff',fg,h=50),btn('See Plus',bg,fg,h=50)))),bg,fg)
def about():
    it=lambda h,t:D(f'border-top:1.500px solid #51305F;padding:14px 0 18px',T(h,19,'#fff',700),D('height:5px'),T(t,16))
    return phone(top('About the words')+at(26,128,338,H1('2,058 real words, each one checked',29))+at(26,216,338,it('No made-up words','Every word is in Open English WordNet, a public dictionary database.')+it('Written plainly','We rewrite each meaning in short, clear English and write every example ourselves.')+it('Said aloud','Your iPhone’s own voice reads the word, even with no internet.')+it('Credits','Open English WordNet (CC BY 4.0), Princeton WordNet, CMU Pronouncing Dictionary.'))+at(26,704,338,btn('Report a mistake',OR1,AU)),AU)
def helpw():
    it=lambda n,h,t:D('display:flex;gap:14px;margin-bottom:22px',D(f'{AB}{fv(100,800)}width:32px;height:32px;border-radius:50%;background:{OR1};color:{AU};font-size:17px;line-height:32px;text-align:center;flex-shrink:0',str(n)),D('',T(h,19,'#fff',700),D('height:4px'),T(t,16)))
    return phone(top('Widget not showing?')+at(26,132,338,H1('Three quick fixes',29))+at(26,196,338,it(1,'Open Duskword once','A new widget needs the app to have been opened first.')+it(2,'Not in the list of apps?','Restart your iPhone, then look for Duskword again.')+it(3,'Yesterday’s word still there?','Changes can run a few minutes late. Open the app to refresh it now.'))+at(26,650,338,btn('Refresh my widgets','#fff',AU),D('margin-top:12px',btn('Show me how to add one','#451F57','#fff'))),AU)
S_=[
('Getting started',[
 ('First open',l1_first,'What it does and what it costs, on one screen. No sign-up.'),
 ('Pick a level',level,'Three levels, with a real word from each. Sharp is already picked.'),
 ('First word',firstword2,'The word shows right away, before any setup. Tap the pill to hear it.'),
 ('Lock Screen guide',lambda:guide('Put it on your Lock Screen',['Touch and hold your Lock Screen, then tap Customize','Tap Add Widgets, then Duskword','Tap the word, then Done'],mini_lock(),'I’ve added it','Skip to Home Screen'),'Apple does not let apps add their own widget, so we show the 3 steps.'),
 ('Adding it',lockedit,'This screen belongs to the iPhone. The person taps the word to add it.')]),
('On the iPhone',[
 ('On the Lock Screen',l1_lock,'Word and meaning. Apple shows Lock Screen widgets in one color.'),
 ('Home Screen guide',lambda:guide('Add it to your Home Screen',['Touch and hold an empty spot, tap Edit, then Add Widget','Search for Duskword','Pick a size, then tap Add Widget'],mini_home(),'I’ve added it','Not now'),'Optional. The Lock Screen one works alone.'),
 ('Picking a size',homeadd,'The iPhone’s own widget screen. All three sizes are free.'),
 ('On the Home Screen',l1_home,'The word acts out its meaning, in color. Every size shows the same word.'),
 ('The next day',lambda:l1_lock('ebullient','Friday, December 25','7:02'),'A new word arrives after midnight. No internet needed.')]),
('Every day',[
 ('Tap the widget',lambda:l1_word('ebullient',62,28,330,'7:03',date='Friday, December 25'),'Opens the full word: how to say it, what it means, one example.'),
 ('Past words',past,'The last 7 days are free. Tap any word to reopen it.'),
 ('Settings',settings,'Paid items show a lock before the tap, never after.'),
 ('Topics',topics,'All 8 topics are visible. Locked ones can still be opened.'),
 ('Look inside a topic',topicpeek,'Three real words from the topic, before any talk of paying.')]),
('Buying Plus',[
 ('Plus',l1_paid,'The word “more” gets bigger through the day. Both prices are in plain sight.'),
 ('Pay with Apple',pay,'Apple’s own payment sheet. We never see a card.'),
 ('If the payment fails',nocharge,'Says plainly that nothing was charged.'),
 ('Pick topics',lambda:topics(True),'After paying, they land back on Topics, now unlocked.'),
 ('Four words a day',fourday,'The same widget changes at 7 AM, 11 AM, 3 PM and 7 PM.')]),
('Later on',[
 ('Every past word',lambda:past(True),'With Plus, nothing drops off the end of the list.'),
 ('Settings with Plus',lambda:settings(True),'Shows what is on and when it renews.'),
 ('If the widget is stuck',helpw,'Fixes for the most common widget complaints.'),
 ('About the words',about,'Where the words come from, the credits, and a way to report a mistake.'),
 ('When Plus ends',ended,'Back to one free word a day. Nothing is deleted.')])]
def flow(B,cell,board):
    n=0;y=0;W=60*2+5*412+4*56;H=60*2+52+866+110
    for i,(t,ps) in enumerate(S_):
        cs=[]
        for a,f,sub in ps: n+=1;cs.append(cell(a,f(),sub,n))
        B[f'Flow{i+1}.dc.html']=(f'{n-len(ps)+1} to {n}: {t}',W,H,board(W,H,D('display:flex;gap:56px',*cs)),'flow',y);y+=H+140
