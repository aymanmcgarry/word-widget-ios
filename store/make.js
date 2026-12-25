// The App Store pictures: `node store/make.js <folder>`. Each is 1206 x 2622, the size Apple requires, without transparency.
// In captions.json, * marks the larger words and | a new line.
// Put a real capture in shots/<language>/<home|evening|word|lock|past|level|topics>.jpg and it takes the place of the drawing.
const fs = require('fs'), path = require('path'), { chromium } = require('playwright');
const captions = JSON.parse(fs.readFileSync(path.join(__dirname, 'captions.json'))), out = process.argv[2] || 'store-pictures';
const names = ['home', 'evening', 'word', 'lock', 'past', 'level', 'topics'], paid = ['past', 'topics'];
const paper = { home: ['#FFE1D3', '#3A0A5A'], lock: ['#D5ECF5', '#3A0A5A'], evening: ['#160838', '#fff'], word: ['#FFD6E4', '#3A0A5A'], past: ['#E2F3E4', '#3A0A5A'], level: ['#E6DEFF', '#3A0A5A'], topics: ['#FFE9C2', '#3A0A5A'] };
const fonts = [['Sora', '../Resources/Fonts/Sora'], ['Readex', '../languages/fonts/ReadexPro']].flatMap(([family, file]) => ['ExtraLight:200', 'Light:300', 'Medium:500', 'SemiBold:600', 'Bold:700'].map(f => { const [n, w] = f.split(':');
  return `@font-face{font-family:${family};font-weight:${w};src:url(data:font/ttf;base64,${fs.readFileSync(path.join(__dirname, `${file}-${n}.ttf`)).toString('base64')})}`; })).join('');
(async () => {
  const browser = await chromium.launch(), page = await browser.newPage({ viewport: { width: 402, height: 874 }, deviceScaleFactor: 3 });
  const drawn = [];
  for (const language of ['en-US', 'en-GB', 'es-MX', 'pt-BR', 'ar']) {
    // Arabic has no drawings, only captures: a drawing would have to be turned around too.
    const isArabic = language === 'ar', screens = isArabic ? {} : require('./screens.js')(language);
    fs.mkdirSync(path.join(out, language), { recursive: true });
    for (const [i, name] of names.entries()) {
      // The UK, Canada and Australia use the same captures as the US.
      const shot = path.join(__dirname, 'shots', language === 'en-GB' ? 'en-US' : language, name + '.jpg'), real = fs.existsSync(shot), [back, ink] = paper[name];
      if (isArabic && !real && !process.env.EMPTY) { drawn.push(`${language}/${name} (left out)`); continue; }
      if (!real) drawn.push(`${language}/${name}`);
      const inside = real ? `<img style="width:402px;height:874px;display:block" src="data:image/jpeg;base64,${fs.readFileSync(shot).toString('base64')}">` : screens[name] || '';
      const caption = captions[language][i].replace(/\*(.+?)\*/, '<b>$1</b>').replaceAll('|', '<br>');
      await page.setContent(`<style>${fonts}*{box-sizing:content-box}body{margin:0}h1{margin:0;font:600 27px/1.16 Sora;letter-spacing:-.035em}h1 b{font-size:38px;font-weight:700;line-height:1.08}${isArabic ? 'h1{font:600 25px/1.4 Readex;letter-spacing:0}h1 b{font-size:33px;line-height:1.3}' : ''}</style>
        <div dir="${isArabic ? 'rtl' : 'ltr'}" style="position:relative;width:402px;height:874px;overflow:hidden;background:${back};color:${ink};text-align:center">
        <div id="c" style="position:absolute;left:24px;right:24px;top:26px;height:124px;display:grid;align-content:center;gap:7px;justify-items:center"><h1>${caption}</h1>
        ${paid.includes(name) ? `<div style="font:600 15px ${isArabic ? 'Readex' : 'Sora'}">${captions.plus[language]}</div>` : ''}</div>
        <div style="position:absolute;left:45px;top:168px;width:402px;height:874px;border-radius:58px;overflow:hidden;transform:scale(.776);transform-origin:0 0;text-align:left">${inside}</div></div>`);
      await page.evaluate(() => document.fonts.ready);
      if (await page.evaluate(() => { const c = document.getElementById('c'); return c.scrollHeight > c.clientHeight || c.scrollWidth > c.clientWidth; })) throw Error(`the caption does not fit: ${language} ${name}`);
      await page.screenshot({ path: path.join(out, language, `${i + 1}-${name}.png`) });
    }
  }
  console.log(drawn.length ? 'Still drawings, not captures: ' + drawn.join(', ') : 'All from real captures.');
  await browser.close();
})();
