// Stand-ins for the captures, drawn from the app's own words, colors and translations. A capture in shots/ always wins over these.
const fs = require('fs'), path = require('path'), root = path.join(__dirname, '..');
const read = f => fs.readFileSync(path.join(root, f), 'utf8');
const words = Object.fromEntries(Object.values(JSON.parse(read('Resources/words.json'))).flat().map(w => [w.w, w]));
const moods = Object.fromEntries([...read('Sources/Core/Glow.swift').matchAll(/"(\w)": Glow\(([^)]*)\)/g)].map(m => [m[1], colors(m[2])]));
const night = colors('0x7A2394, 0xB0286F, 0x3A1FB8, 0x1D0B4F'), sea = colors('0x00B8A9, 0x1565FF, 0x7A2BE0, 0x0D2F9A');
const people = colors('0xD99A1E, 0xD9542E, 0xA0207F, 0x5A0F4A'), feelings = colors('0xF0609A, 0xC22E9E, 0x6A2BE0, 0x4A1296');
const texts = read('languages/app.txt').split('\n\n').map(b => b.split('\n').filter(l => !l.startsWith('#'))).filter(b => b.length === 4);
function colors(t) { return t.split(',').map(c => '#' + c.trim().slice(2)); }

module.exports = language => {
  const column = { 'es-MX': 1, 'pt-BR': 2 }[language] || 0;
  const locale = language === 'en-GB' ? 'en-US' : language;
  const t = s => { const row = texts.find(b => b[0] === s); if (!row) throw Error('no text ' + s); return row[column].replaceAll('\\n', '<br>'); };
  const meanings = column ? JSON.parse(read(`languages/built/meanings-${language}.json`)) : {}, sounds = column ? JSON.parse(read('languages/built/sounds.json')) : {};
  const meaning = w => meanings[w] || words[w].m, say = w => sounds[w] || words[w].s;
  const day = new Date(Date.UTC(2027, 1, 12)), ago = n => new Date(day - n * 864e5);
  const long = d => { const s = d.toLocaleDateString(locale, { weekday: 'long', month: 'long', day: 'numeric', timeZone: 'UTC' }); return s[0].toUpperCase() + s.slice(1); };
  const glow = ([a, b, c, d], shade) => (shade ? 'linear-gradient(#0000004d,#0000 180px),' : '') +
    `radial-gradient(74.4% 43.4% at 15% 8%,${a},${a}00),radial-gradient(70.4% 38.4% at 95% 34%,${b},${b}00),radial-gradient(85.8% 39.6% at 20% 78%,${c},${c}00),${d}`;
  const at = (x, y, w, inner, more = '') => `<div style="position:absolute;left:${x}px;top:${y}px;width:${w}px;${more}">${inner}</div>`;
  const tx = (s, size, weight = 500, more = '') => `<div style="font-size:${size}px;font-weight:${weight};line-height:1.4;${more}">${s}</div>`;
  const big = (s, size, weight = 200, more = '') => tx(s, size, weight, `letter-spacing:-.045em;line-height:1.12;${more}`);
  const icon = (d, size = 20, width = 2.2) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="${width}" stroke-linecap="round" stroke-linejoin="round"><path d="${d}"/></svg>`;
  const I = { back: 'M15 5l-7 7 7 7', check: 'M5 13l5 5 9-12', past: 'M4 12a8 8 0 1 0 2.6-5.900L4 8.500M4 4v4.500h4.500M12 8v4.500l3 1.800', set: 'M4 7h10M18 7h2M4 17h2M10 17h10M14 5v4M8 15v4', share: 'M12 15V3M8 6.500L12 3l4 3.500M6 11v9h12v-9', heart: 'M12 20S4 15 4 9.300A4.300 4.300 0 0 1 12 7a4.300 4.300 0 0 1 8 2.300C20 15 12 20 12 20z', say: 'M4 9.500v5h3.500L12.500 19V5L7.500 9.500zM16 9a4.200 4.200 0 0 1 0 6M18.500 6.500a8 8 0 0 1 0 11' };
  const round = (i, more = '') => `<div style="width:44px;height:44px;border-radius:50%;background:#ffffff33;display:grid;place-items:center;${more}">${icon(I[i])}</div>`;
  const status = time => at(0, 22, 402, `<div style="display:flex;justify-content:space-between;align-items:center;padding:0 34px 0 56px;font:600 17px Inter"><span>${time}</span><span style="display:flex;gap:6px;align-items:center">
    <svg width="19" height="12"><rect y="8" width="3.500" height="4" rx="1" fill="#fff"/><rect x="5" y="5.500" width="3.500" height="6.500" rx="1" fill="#fff"/><rect x="10" y="3" width="3.500" height="9" rx="1" fill="#fff"/><rect x="15" width="3.500" height="12" rx="1" fill="#fff"/></svg>
    <svg width="17" height="12" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round"><path d="M1 4.200a11 11 0 0 1 15 0M3.600 7a7 7 0 0 1 9.800 0M6.500 9.900a3 3 0 0 1 4 0"/></svg>
    <svg width="27" height="13"><rect x=".5" y=".5" width="23" height="12" rx="3.800" fill="none" stroke="#fff" opacity=".5"/><rect x="2" y="2" width="20" height="9" rx="2.400" fill="#fff"/><rect x="25" y="4.500" width="1.600" height="4" rx=".8" fill="#fff" opacity=".6"/></svg></span></div>`);
  const screen = (background, inner, time = '9:41') => `<div style="position:relative;width:402px;height:874px;overflow:hidden;background:${background};color:#fff;font-family:Sora">${inner}${status(time)}</div>`;
  const bar = title => at(16, 62, 370, `<div style="display:flex;align-items:center">${round('back')}<div style="flex:1;text-align:center;margin-right:44px;font-size:18px;font-weight:600">${title}</div></div>`);
  const pill = s => at(28, 772, 346, `<div style="height:56px;border-radius:28px;background:#fff;color:#3A0A5A;display:grid;place-items:center;font-size:17px;font-weight:700">${s}</div>`);

  const lock = screen(glow(sea), at(0, 84, 402, tx(long(day), 20, 600, 'font-family:Inter;text-align:center') + tx('9:41', 104, 600, 'font-family:Inter;text-align:center;line-height:1.05;letter-spacing:-.03em')) +
    at(38, 236, 200, tx('luminous', 19, 700, 'font-family:Inter;line-height:1.25') + tx(meaning('luminous'), 14, 500, 'font-family:Inter;line-height:1.25')));
  const home = (wall, asks, time) => screen(wall, at(26, 84, 350,
    `<div style="height:368px;border-radius:24px;background:${glow(moods.A)};padding:18px;box-sizing:border-box;display:flex;flex-direction:column;justify-content:flex-end">${big('luminous', 56, 200)}${tx(say('luminous') + ' · ' + t('adjective'), 14, 500, 'margin-top:6px')}${tx(asks ? t('What does it mean?') : meaning('luminous'), 20, 600, 'margin-top:22px')}${tx(words.luminous.e, 15, 500, 'margin-top:8px')}</div>`) +
    at(26, 460, 350, tx('Duskword', 12, 500, 'font-family:Inter;text-align:center')), time);
  const evening = home('linear-gradient(170deg,#3B2A6E,#6E3B86 50%,#24205C)', true, '8:30');
  const word = screen(glow(moods.B, true), at(28, 62, 346, `<div style="display:flex;align-items:center;gap:8px"><div style="flex:1;font-size:15px;font-weight:600">${long(day)}</div>${round('past')}${round('set')}</div>`) +
    at(28, 322, 350, big('ebullient', 74) + `<div style="display:flex;align-items:center;gap:10px;margin-top:14px">${round('say')}<span style="font-size:17px;font-weight:500;flex:1">${say('ebullient')} · ${t('adjective')}</span></div>`) +
    at(20, 530, 362, `<div style="border-radius:30px;padding:24px;background:#ffffff24;box-shadow:inset 0 0 0 1px #ffffff47">${tx(meaning('ebullient'), 24, 600, 'line-height:1.3;letter-spacing:-.02em')}${tx(words.ebullient.e, 16.5, 500, 'margin-top:12px;line-height:1.5')}<div style="display:flex;gap:10px;margin-top:18px">${round('heart')}${round('share')}</div></div>`));
  const list = ['glade', 'al dente', 'concession', 'quell', 'bluff', 'succulent', 'contingency', 'meander', 'verdant', 'piquant', 'nexus'], hours = [19, 15, 11, 7];
  const when = i => { const d = ago(Math.floor(i / 4)); let name = i < 4 ? t('Today') : d.toLocaleDateString(locale, { weekday: 'short', timeZone: 'UTC' }).replace('.', '') + ' ' + d.getUTCDate();
    return name[0].toUpperCase() + name.slice(1) + ', ' + new Date(Date.UTC(2027, 1, 1, hours[i % 4])).toLocaleTimeString(locale, { hour: 'numeric', ...(column === 2 && { minute: '2-digit' }), timeZone: 'UTC' }); };
  const past = screen(glow(night, true), list.map((w, i) => { const g = moods[words[w].g]; return at(0, 124 + i * 68, 402, `<div style="height:68px;padding:0 28px;display:flex;align-items:center;justify-content:space-between;background:linear-gradient(90deg,${g[0]},${g[1]} 52%,${g[3]})">${big(w, 31, 300)}<span style="font-size:14.500px;font-weight:600">${when(i)}</span></div>`); }).join('') + bar(t('Past words')) + at(342, 62, 44, round('heart')));
  const dot = on => on ? `<div style="width:32px;height:32px;border-radius:50%;background:#fff;color:#3A0A5A;display:grid;place-items:center">${icon(I.check, 18, 3.4)}</div>` : '<div style="width:30px;height:30px;border-radius:50%;box-shadow:inset 0 0 0 2px #fff"></div>';
  const level = screen(glow(night, true), at(28, 128, 346, big(t('Pick a level for\\nyour words'), 34, 300)) + [['Familiar', 'Words you half know', 'candid'], ['Sharp', 'Words worth using more', 'luminous'], ['Rare', 'Words few people use', 'susurrus']].map(([n, about, w], i) =>
    at(28, 240 + i * 175, 346, `<div style="height:159px;border-radius:28px;padding:18px;box-sizing:border-box;background:${glow(moods[words[w].g])};box-shadow:${i === 1 ? '0 0 0 3px #fff' : 'inset 0 0 0 1px #ffffff47'};display:flex;flex-direction:column;justify-content:space-between"><div style="display:flex;justify-content:space-between"><div>${tx(t(n), 20, 700, 'line-height:1.25')}${tx(t(about), 14.5, 500)}</div>${dot(i === 1)}</div>${big(w, 40, 300)}</div>`)).join('') + pill(t('Show my first word')) + at(16, 62, 44, round('back')));
  const tiles = [['Work', moods.X, 1], ['People', people], ['Feelings', feelings], ['Debate', moods.C], ['Food', moods.D, 1], ['Nature', moods.F, 1], ['Arts', moods.K], ['Exams', moods.H]];
  const topics = screen(glow(night, true), at(28, 130, 346, big(t('Pick your topics'), 31, 300)) + tiles.map(([n, g, on], i) =>
    at(28 + (i % 2) * 180, 188 + Math.floor(i / 2) * 108, 166, `<div style="position:relative;height:94px;border-radius:24px;background:${glow(g)};box-shadow:${on ? '0 0 0 3px #fff' : 'inset 0 0 0 1px #ffffff47'};padding-left:18px;font-size:23px;line-height:94px;letter-spacing:-.03em">${t(n)}${on ? `<div style="position:absolute;right:14px;top:14px;line-height:0">${icon(I.check, 20, 3)}</div>` : ''}</div>`)).join('') +
    at(28, 700, 346, tx(t('Your level word still comes every morning. The other 3 come from these topics.'), 15.5)) + pill(t('Done')) + bar(t('Topics')));
  return { home: home('linear-gradient(170deg,#FFC2A1,#F58FB6 48%,#8E9BFF)', false, '9:41'), lock, evening, word, past, level, topics };
};
