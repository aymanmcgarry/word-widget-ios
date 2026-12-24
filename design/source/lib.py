import math
from icons import P
P['play']='M8 5.500v13l10.500-6.500z';P['plus']='M12 5v14M5 12h14';P['grid']='M4.500 4.500h6v6h-6zM13.500 4.500h6v6h-6zM4.500 13.500h6v6h-6zM13.500 13.500h6v6h-6z'
P['vol']='M4 9.500v5h3.500L12.500 19V5L7.500 9.500zM16 9a4.200 4.200 0 0 1 0 6M18.500 6.500a8 8 0 0 1 0 11'
P['hist']='M4 12a8 8 0 1 0 2.600-5.900L4 8.500M4 4v4.500h4.500M12 8v4.500l3 1.800'
P['bag']='M5 8.500h14v11.500H5zM9 8.500V7a3 3 0 0 1 6 0v1.500'
def D(s,*c,tag='div'): return f'<{tag} style="{s}">{"".join(c)}</{tag}>'
def S(w,h,b,vb=None,st=''): return f'<svg aria-hidden="true" width="{w}" height="{h}" viewBox="{vb or f"0 0 {w} {h}"}" style="display:block;flex-shrink:0;{st}">{b}</svg>'
def ic(p,s=22,c='currentColor',w=2): return S(s,s,f'<path d="{P[p]}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>','0 0 24 24')
SYS="font-family:'Inter',-apple-system,sans-serif;"
AB="font-family:'Anybody',sans-serif;"
IN="font-family:'Instrument Sans',sans-serif;"
FONTS='<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Anybody:wdth,wght@50..150,100..900&amp;family=Instrument+Sans:wdth,wght@75..100,400..700&amp;family=Inter:wght@300..800&amp;family=Sora:wght@200..700&amp;family=Barlow+Condensed:wght@500;600;700&amp;family=Bricolage+Grotesque:opsz,wdth,wght@12..96,75..100,300..800&amp;family=Schibsted+Grotesk:wght@400..900&amp;display=swap">'
def fv(wd,wg): return f"font-variation-settings:'wdth' {wd:.0f},'wght' {wg:.0f};font-weight:{wg:.0f};"
# ---------- acting words
def _l(ch,st): return f'<span style="display:inline-block;{st}">{ch}</span>'
def act(w,sz,lh=1):
    n=len(w);o=[];wrap=''
    for i,c in enumerate(w):
        t=i/max(1,n-1)
        if w=='teeter':
            a=[-7,6,-10,7,-8,24][i];y=[0,.02,-.03,.03,0,.07][i]
            o.append(_l(c,fv(100,850)+f'transform:translateY({y*sz:.1f}px) rotate({a}deg);margin-right:{.015*sz:.1f}px'))
        elif w=='ebullient':
            y=[0,-.22,-.05,-.34,-.16,-.42,-.12,-.3,-.5][i];g=[1,.9,1.1,.86,1,.86,1.12,.95,1.05][i]
            o.append(_l(c,fv(92,820)+f'font-size:{g*sz:.1f}px;transform:translateY({y*sz:.1f}px) rotate({[-6,5,-3,8,-7,4,-5,7,10][i]}deg)'))
        elif w=='lofty': o.append(_l(c,fv(62,780)))
        elif w=='terse': o.append(_l(c,fv(80,900)))
        elif w=='ephemeral': o.append(_l(c,fv(95-20*t,900-800*t)+f'opacity:{1-.62*t:.2f}'))
        elif w=='meander':
            p=i/6*2*math.pi; o.append(_l(c,fv(95,780)+f'transform:translateY({-math.sin(p)*.26*sz:.1f}px) rotate({-math.cos(p)*20:.0f}deg)'))
        elif w=='crescendo': o.append(_l(c,fv(75+60*t,350+550*t)+f'font-size:{(.68+.6*t)*sz:.1f}px'))
        elif w=='quell': o.append(_l(c,fv(110,850)+f'transform-origin:50% 82%;transform:scaleY({1.45-.8*t:.2f})'))
        elif w=='expansive': o.append(_l(c,fv(50+100*(1-abs(2*t-1)),800)+f'margin-right:{.02*sz:.1f}px'))
        elif w=='susurrus': o.append(_l(c,fv(100,[420,300][i%2])+f'letter-spacing:.02em;transform:translateY({[.05,-.05][i%2]*sz:.1f}px)'))
        elif w=='aplomb': o.append(_l(c,fv(130,900)))
        else: o.append(_l(c,fv(100,800)))
    if w=='lofty': wrap='transform:scaleY(1.9);transform-origin:0 100%;'
    if w=='terse': o.append(_l('.',fv(80,900)))
    if w=='teeter': wrap='transform:rotate(-7deg);transform-origin:0 100%;'
    return D(f'{AB}font-size:{sz}px;line-height:{lh};letter-spacing:-.02em;white-space:nowrap;{wrap}',*o)
WD={ # pron, pos, def, example, bg, fg, soft
'teeter':('TEE-ter','verb','To wobble as if about to fall.','The stack of plates teetered, then held.','#FF5B1F','#2A0838','#FFC9A8'),
'ebullient':('ih-BULL-yent','adjective','Overflowing with cheerful energy.','She walked out of the interview ebullient.','#2438FF','#FFD3EA','#FFD3EA'),
'lofty':('LAWF-tee','adjective','Very high, or very ambitious.','The plan was lofty and the budget was not.','#FFC414','#10316B','#FFF0B8'),
'terse':('turss','adjective','Using few words, sometimes rudely.','His terse reply ended the meeting.','#00795A','#E9FFD6','#B9F2CF'),
'ephemeral':('ih-FEM-er-ul','adjective','Lasting only a short time.','The frost was ephemeral, gone by nine.','#6B22E8','#FFE3D6','#D9C2FF'),
'meander':('mee-AN-der','verb','To wander along a winding path.','We meandered home by the river.','#FF7DB4','#56041F','#FFD6E6'),
'crescendo':('kruh-SHEN-doh','noun','A steady rise in loudness or strength.','The applause built to a crescendo.','#C8102E','#FFE14A','#FFC2C2'),
'quell':('kwel','verb','To calm or put a stop to.','One phone call quelled the rumor.','#0B2A6B','#7DE8FF','#BFE9FF'),
'expansive':('ik-SPAN-siv','adjective','Wide open, or happy to talk at length.','After dinner he grew expansive.','#00A6A6','#06263A','#BDF5EE'),
'aplomb':('uh-PLOM','noun','Calm confidence under pressure.','She handled the heckler with aplomb.','#2A0838','#FF8A5B','#E8C9F2'),
'susurrus':('soo-SUR-us','noun','A soft whispering or rustling sound.','A susurrus of leaves followed us home.','#C8102E','#FFE14A','#FFC2C2'),
'candid':('KAN-did','adjective','Honest and direct, with nothing hidden.','Thank you for a candid answer.','#C6F135','#17324D','#ECFFC0'),
}
# ---------- phone
def status(c,t='9:41'):
    bat=S(27,13,f'<rect x=".5" y=".5" width="22" height="12" rx="3.500" fill="none" stroke="{c}" opacity=".5"/><rect x="2" y="2" width="19" height="9" rx="2.200" fill="{c}"/><path d="M24.500 4.500v4c1-.3 1.500-1.100 1.500-2s-.5-1.700-1.500-2" fill="{c}" opacity=".6"/>')
    sig=S(18,12,''.join(f'<rect x="{i*4.7}" y="{8-i*2.6:.1f}" width="3.200" height="{4+i*2.6:.1f}" rx="1" fill="{c}"/>' for i in range(4)))
    wi=S(17,12,f'<path d="M1 4.200a11 11 0 0 1 15 0M3.600 7a7 7 0 0 1 9.800 0M6.200 9.600a3.300 3.300 0 0 1 4.600 0" fill="none" stroke="{c}" stroke-width="1.900" stroke-linecap="round"/>')
    return D(f'position:absolute;left:0;right:0;top:0;height:54px;{SYS}color:{c};z-index:5',D('position:absolute;left:48px;top:18px;font-size:17px;font-weight:600',t) if t else '',D('position:absolute;right:30px;top:22px;display:flex;gap:6px;align-items:center',sig,wi,bat))
def phone(body,bg,c='#fff',t='9:41',ind=True):
    return D('width:412px;height:866px;box-sizing:border-box;padding:11px;border-radius:66px;background:#0b0b0f;box-shadow:0 0 0 1.500px #55565f,0 26px 50px -22px rgba(20,15,50,.45);flex-shrink:0',
     D(f'position:relative;width:390px;height:844px;border-radius:55px;overflow:hidden;background:{bg};color:{c}',body,status(c,t),D('position:absolute;left:133px;top:11px;width:124px;height:36px;border-radius:20px;background:#000;z-index:6'),D(f'position:absolute;left:128px;bottom:8px;width:134px;height:5px;border-radius:3px;background:{c};z-index:6') if ind else ''))
def at(x,y,w,*c,ex=''): return D(f'position:absolute;left:{x}px;top:{y}px;{"width:"+str(w)+"px;" if w else ""}{ex}',*c)
def btn(t,bg,fg,ex='',font=IN,h=56,r=28): return f'<button type="button" style="{font}width:100%;height:{h}px;border:0;border-radius:{r}px;background:{bg};color:{fg};font-size:18px;font-weight:700;display:flex;align-items:center;justify-content:center;gap:10px;cursor:pointer;{ex}">{t}</button>'
def ib(p,label,bg,fg,s=46): return f'<button type="button" aria-label="{label}" style="width:{s}px;height:{s}px;border:0;padding:0;border-radius:50%;background:{bg};color:{fg};display:flex;align-items:center;justify-content:center;cursor:pointer">{ic(p,21)}</button>'
def links(c,font=IN,items=('Restore','Terms','Privacy')): return D(f'{font}display:flex;justify-content:center;gap:28px;font-size:13px;font-weight:500;color:{c}',*[f'<span>{i}</span>' for i in items])
# ---------- iPhone screens
APPS=[('mail','Mail','#1E7BFF'),('cal','Calendar','#F2F3F7'),('cam','Camera','#3D4150'),('map','Maps','#27B36A'),('note','Notes','#F7B500'),('music','Music','#F03A5F'),('clock','Clock','#15161C'),('chat','Messages','#30C552'),('phone','Phone','#30C552'),('sun','Weather','#3FA2F7'),('bag','Store','#7A4BE8'),('heart','Health','#F5F6FA')]
def app(k,label=True,c='#fff'):
    p,n,b=APPS[k];fg='#E23A3A' if b in('#F2F3F7','#F5F6FA') else '#fff'
    return D('display:flex;flex-direction:column;align-items:center;gap:6px;width:64px',D(f'width:62px;height:62px;border-radius:15px;background:{b};color:{fg};display:flex;align-items:center;justify-content:center',ic(p,33,w=1.8)),D(f'{SYS}font-size:11.500px;font-weight:500;color:{c}',n) if label else '')
def home(wall,med,sm,sm_name='Word',rows=((0,1,2,3),),c='#fff',t='9:41',icon=''):
    g=lambda ks:D('display:flex;justify-content:space-between;width:338px',*[app(k,c=c) for k in ks])
    lab=D(f'{SYS}font-size:11.500px;font-weight:500;color:{c};text-align:center;margin-top:6px',sm_name)
    return phone(at(26,72,338,med,lab)+at(26,266,158,sm,lab)+at(206,266,158,D('display:grid;grid-template-columns:repeat(2,64px);justify-content:space-between;row-gap:14px',*[app(k,c=c) for k in(4,5,6,9)]))+at(26,462,338,g((0,1,2,3)))+at(26,558,338,g((10,11,7,8)))+at(14,736,362,D('height:94px;border-radius:36px;background:rgba(255,255,255,.24);display:flex;align-items:center;justify-content:space-between;padding:0 18px;box-sizing:border-box',*[app(k,False) for k in(8,0,7,5)])),wall,c,t)
def lockscr(wall,wid,date='Thursday, December 24',time='9:41',c='#fff',inline='',extra=''):
    return phone(at(0,78,390,D(f'{SYS}text-align:center;font-size:19px;font-weight:600;color:{c}',inline or date),D(f'{SYS}text-align:center;font-size:98px;line-height:1.05;font-weight:600;letter-spacing:-.03em;color:{c}',time))+at(105,216,180,wid)+at(46,752,0,D('width:50px;height:50px;border-radius:50%;background:rgba(0,0,0,.28);display:flex;align-items:center;justify-content:center',ic('torch',23,'#fff')))+at(294,752,0,D('width:50px;height:50px;border-radius:50%;background:rgba(0,0,0,.28);display:flex;align-items:center;justify-content:center',ic('cam',23,'#fff')))+extra,wall,c,'')
def lockw(word,df,c='#fff',ws=''): return D(f'{SYS}color:{c};padding:2px 4px',D(f'font-size:21px;font-weight:700;line-height:1.2;{ws}',word),D('font-size:16px;font-weight:500;line-height:1.22',df))
def wbox(w,h,bg,*c,ex=''): return D(f'position:relative;width:{w}px;height:{h}px;box-sizing:border-box;border-radius:24px;overflow:hidden;background:{bg};{ex}',*c)
