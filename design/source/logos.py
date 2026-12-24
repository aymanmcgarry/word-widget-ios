from lib import *
import lib
_u=[0]
def logo(k,s):
    _u[0]+=1;u=f'l{_u[0]}'
    if k==1:
        b='<rect width="100" height="100" fill="#FF5B1F"/><g fill="#2A0838"><path d="M12 28h4L30.500 73H26.500z"/><path d="M26.500 73H34.500L47.500 28H39.500z"/><path d="M39.500 28H54.500L68 73H53z"/><path d="M53 73H75L90 28H68z"/></g>'
    elif k==2:
        b=f'<defs><linearGradient id="{u}a" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#3B1BD6"/><stop offset=".55" stop-color="#B5179E"/><stop offset="1" stop-color="#FF6A3D"/></linearGradient><linearGradient id="{u}b" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFF6D6"/><stop offset="1" stop-color="#FFB56B"/></linearGradient><linearGradient id="{u}c" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#FF9FC6"/></linearGradient></defs><rect width="100" height="100" fill="url(#{u}a)"/><path d="M44 27C27 32 18 45 18 58a14.500 14.500 0 1 0 14.500-14.500c-1 0-2 .1-3 .3C31.500 38 37 33.500 46 31z" fill="url(#{u}b)"/><path d="M80 27C63 32 54 45 54 58a14.500 14.500 0 1 0 14.500-14.500c-1 0-2 .1-3 .3C67.500 38 73 33.500 82 31z" fill="url(#{u}c)"/>'
    elif k==3:
        b='<rect width="100" height="100" fill="#3D0A4F"/><rect x="17" y="15" width="66" height="70" rx="9" fill="#FF2F7D"/><path d="M17 50h66v26a9 9 0 0 1-9 9H26a9 9 0 0 1-9-9z" fill="#E0145F"/><path d="M25 28h11.500l5.200 27.500L46.500 33h7.500l4.800 22.500L64 28h11L65.500 73H53L50 58l-3 15H34.500z" fill="#fff"/><rect x="17" y="48.600" width="66" height="2.800" fill="#3D0A4F"/><rect x="12" y="43" width="7" height="14" rx="2.500" fill="#FFD21F"/><rect x="81" y="43" width="7" height="14" rx="2.500" fill="#FFD21F"/>'
    elif k==4:
        b='<rect width="100" height="100" fill="#1B2BE8"/><path d="M12 26h19v48A19 48 0 0 1 12 26z" fill="#FF5A36"/><path d="M31 74V26h0a19 24 0 0 1 19 24v24z" fill="#FFC21A"/><path d="M50 74V50a19 24 0 0 1 19-24v48z" fill="#FFB3D1"/><path d="M69 26h19a19 48 0 0 1-19 48z" fill="#00B884"/>'
    else:
        b='<rect width="100" height="100" fill="#FF6FC4"/><path d="M0 31 100 23V73L0 80z" fill="#E4FF2B"/><path d="M15 30h17.500l5.500 25L44.500 30h13L64 55l5-25h16.500L73 77H56.500L50.500 54 45 77H28z" fill="#111114"/>'
    return D(f'width:{s}px;height:{s}px;border-radius:{s*.225:.1f}px;overflow:hidden;flex-shrink:0',S(s,s,b,'0 0 100 100'))
