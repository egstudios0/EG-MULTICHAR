const $ = id => document.getElementById(id);
let L = {}, S = null, tags = [], drafting = false, gender = 0, waiting = false, leaving = false;
const t = (key, ...values) => values.reduce((text, value) => text.replace(/%s|%d/, value), L[key] || key);
const post = (name, data = {}) => fetch(`https://${window.GetParentResourceName ? GetParentResourceName() : 'eg-multichar'}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data) }).then(r => r.json()).catch(() => ({}));
const make = (tag, text, cls) => { const e = document.createElement(tag); if (text != null) e.textContent = text; if (cls) e.className = cls; return e; };
const money = n => '$' + Math.floor(n || 0).toLocaleString('en-US');
const chosen = () => S.slots[S.pick - 1];

// One request at a time, the buttons wait for the answer
async function ask(name, data) {
  if (waiting) return {};
  waiting = true;
  try { return await post(name, data) || {}; } finally { waiting = false; }
}

function ago(seen) {
  if (!seen) return null;
  const m = Math.max(0, Math.round((S.now - seen) / 60));
  const part = m < 60 ? [Math.max(1, m), 'minute'] : m < 1440 ? [Math.floor(m / 60), 'hour'] : [Math.floor(m / 1440), 'day'];
  return new Intl.RelativeTimeFormat(L.code || 'en', { numeric: 'auto' }).format(-part[0], part[1]);
}
function born(text) {
  const p = /^(\d{4})-(\d\d)-(\d\d)/.exec(text || '');
  return p ? new Intl.DateTimeFormat(L.code || 'en', { day: 'numeric', month: 'long', year: 'numeric', timeZone: 'UTC' }).format(Date.UTC(+p[1], p[2] - 1, +p[3])) : text;
}

// Long names get smaller until they fit
function fit(h1) {
  h1.style.setProperty('--fit', 1);
  const room = h1.clientWidth, widest = Math.max(...[...h1.querySelectorAll('em')].map(e => e.offsetWidth), 1);
  if (widest > room) h1.style.setProperty('--fit', Math.max(.34, room / widest * .985));
}
function name(first, last, a, b) { $(a).replaceChildren(make('em', first)); $(b).replaceChildren(make('em', last)); fit($(a).parentNode); }

function showWho() {
  const c = chosen(), box = $('who');
  box.hidden = drafting; $('form').hidden = !drafting;
  if (drafting) return;
  if (c.empty) {
    const [a, ...b] = t(c.locked ? 'slot.locked' : 'slot.empty').split(' ');
    name(a, b.join(' '), 'first', 'last');
    $('work').textContent = t(c.locked ? 'slot.locked_text' : 'slot.empty_text');
    $('seen').textContent = '';
    $('facts').replaceChildren();
  } else {
    name(c.first, c.last, 'first', 'last');
    $('work').textContent = [c.job ? (c.grade ? `${c.job}, ${c.grade}` : c.job) : t('who.no_job'), c.gang].filter(Boolean).join(' / ');
    const when = ago(c.seen);
    $('seen').textContent = c.zone && when ? t('who.seen', c.zone, when) : c.zone ? t('who.seen_place', c.zone) : when || '';
    $('facts').replaceChildren(...[['who.cash', money(c.cash)], ['who.bank', money(c.bank)], ['who.born', born(c.birth)]].map(([k, v]) => { const d = make('div'); d.append(make('dt', t(k)), make('dd', v)); return d; }));
  }
  $('play').hidden = c.empty && c.locked;
  $('play').firstElementChild.textContent = t(c.empty ? 'act.create' : 'act.play');
  $('remove').hidden = c.empty || !S.delete;
  $('remove').textContent = t('act.delete');
  box.classList.remove('swap'); void box.offsetWidth; box.classList.add('swap');
}

function buildTags() {
  tags = S.slots.map((c, i) => {
    const e = make('button', null, 'tag off' + (c.locked ? ' locked' : '')), s = make('span');
    if (c.empty && !c.locked) s.append(make('div', '+', 'plus'));
    s.append(make('b', c.empty ? t(c.locked ? 'slot.locked' : 'slot.empty') : `${c.first} ${c.last}`));
    if (!c.empty) s.append(make('i', c.job || t('who.no_job')));
    e.append(s); e.tabIndex = -1;
    e.onclick = () => choose(i + 1);
    return e;
  });
  $('tags').replaceChildren(...tags);
}
function moveTags(list) {
  if (!S) return;
  S.at = list;
  list.forEach((p, i) => {
    const e = tags[i]; if (!e) return;
    e.style.transform = `translate(${(p.x * innerWidth).toFixed(1)}px, ${(p.y * innerHeight).toFixed(1)}px)`;
    e.style.height = Math.max(0, (p.low - p.y) * innerHeight) + 'px';
    e.classList.toggle('off', !p.on || drafting || leaving || i + 1 === S.pick);
  });
}

function showPlace() {
  const here = S.scenes.find(x => x.name === S.scene) || S.scenes[0];
  document.documentElement.style.setProperty('--a', here.accent);
  $('placeName').textContent = t('scene.' + here.name);
  $('placeText').textContent = t('scene.' + here.name + '_text');
  $('ticks').replaceChildren(...S.scenes.map(x => { const b = make('button', null, x.name === S.scene ? 'on' : ''); b.title = t('scene.' + x.name); b.setAttribute('aria-label', b.title); b.onclick = () => place(x.name); return b; }));
}
function showKeys() {
  const list = drafting ? [['Esc', 'key.back']] : [['← →', 'key.character'], ['↑ ↓', 'key.place']];
  if (!drafting && S.pages > 1) list.push(['Tab', 'key.page']);
  $('keys').replaceChildren(...list.map(([k, v]) => { const s = make('span'); s.append(make('kbd', k), t(v)); return s; }));
}
function draw() {
  $('server').textContent = S.server;
  const used = S.slots.filter(c => !c.empty).length;
  $('count').textContent = drafting ? t('head.new') : used ? t('head.choose') : t('head.first');
  $('app').classList.toggle('draft-on', drafting);
  showPlace(); showWho(); showKeys();
}

async function choose(slot) {
  if (!S || drafting || leaving || slot === S.pick || waiting) return;
  S.pick = slot; showWho(); if (S.at) moveTags(S.at);
  await ask('choose', { slot });
}
// Left and right as the player sees it, not as the places are numbered
function step(by) {
  const order = [1, 2, 3].sort((a, b) => (S.at?.[a - 1]?.x ?? a) - (S.at?.[b - 1]?.x ?? b));
  choose(order[(order.indexOf(S.pick) + by + 3) % 3]);
}
function place(to) { if (S && !drafting && !leaving && to !== S.scene) ask('scene', { name: to }); }
function stepPlace(by) { const i = S.scenes.findIndex(x => x.name === S.scene); place(S.scenes[(i + by + S.scenes.length) % S.scenes.length].name); }

function go() {
  const c = chosen();
  if (leaving || c.locked) return;
  if (c.empty) return draft(true);
  post('play');
}

// ---- New character ----
function showDraft() {
  const a = $('iFirst').value.trim(), b = $('iLast').value.trim();
  name(a || t('form.first'), b || t('form.last'), 'dFirst', 'dLast');
  $('dFirst').className = a ? '' : 'none'; $('dLast').className = b ? '' : 'none';
}
function showGender() { document.querySelectorAll('[data-gender]').forEach(b => { b.classList.toggle('on', +b.dataset.gender === gender); b.setAttribute('aria-pressed', +b.dataset.gender === gender); }); }
async function draft(on) {
  if (waiting) return;
  drafting = on; $('problem').textContent = '';
  if (on) { gender = 0; ['iFirst', 'iLast', 'iDay', 'iMonth', 'iYear', 'iNation', 'iStory'].forEach(i => $(i).value = ''); showGender(); }
  draw(); if (S.at) moveTags(S.at);
  if (on) { showDraft(); $('iFirst').focus(); } else document.activeElement?.blur();
  await ask('draft', on ? { open: true, gender } : { open: false });
}
const clean = v => v.trim().replace(/\s+/g, ' ');
const cap = v => clean(v).replace(/(^|[\s'-])(\p{L})/gu, (m, a, b) => a + b.toLocaleUpperCase(L.code || 'en'));
$('form').onsubmit = async e => {
  e.preventDefault();
  if (leaving || waiting) return;
  const bad = (id, key) => { $('problem').textContent = t(key, S.birth.oldest, S.birth.youngest); $(id).focus(); };
  const first = cap($('iFirst').value), last = cap($('iLast').value), nation = clean($('iNation').value);
  const ok = v => v.length > 1 && /^[\p{L}\p{M} '.-]+$/u.test(v);
  if (!ok(first)) return bad('iFirst', 'error.name');
  if (!ok(last)) return bad('iLast', 'error.name');
  const d = +$('iDay').value, m = +$('iMonth').value, y = +$('iYear').value, date = new Date(Date.UTC(y, m - 1, d));
  if (!(y >= S.birth.oldest && y <= S.birth.youngest)) return bad('iYear', 'error.birth_range');
  if (!d || date.getUTCMonth() !== m - 1 || date.getUTCDate() !== d) return bad('iDay', 'error.birth');
  const known = !S.form.nation || !S.nations.length || S.nations.find(n => n.toLowerCase() === nation.toLowerCase());
  if (S.form.nation && !nation || !known) return bad('iNation', 'error.nation');
  const two = n => String(n).padStart(2, '0');
  const answer = await ask('create', { first, last, nation: known === true ? nation : known || nation, birth: `${y}-${two(m)}-${two(d)}`, gender, story: $('iStory').value });
  if (answer.error) $('problem').textContent = answer.error;
};
['iFirst', 'iLast'].forEach(i => $(i).oninput = showDraft);
$('iFirst').onblur = $('iLast').onblur = e => { e.target.value = cap(e.target.value); showDraft(); };
[['iDay', 'iMonth', 2], ['iMonth', 'iYear', 2], ['iYear', 'iNation', 4]].forEach(([a, b, n]) => $(a).oninput = () => { $(a).value = $(a).value.replace(/\D/g, ''); if ($(a).value.length === n) $(b).focus(); });
document.querySelectorAll('[data-gender]').forEach(b => b.onclick = async () => { if (gender === +b.dataset.gender || waiting) return; gender = +b.dataset.gender; showGender(); await ask('draft', { open: true, gender }); });
$('back').onclick = () => draft(false);

let mark = 0;
function nations() {
  const q = clean($('iNation').value).toLowerCase(), box = $('nations');
  const hits = S.nations.filter(n => n.toLowerCase().includes(q)).sort((a, b) => b.toLowerCase().startsWith(q) - a.toLowerCase().startsWith(q)).slice(0, 40);
  mark = Math.min(mark, Math.max(0, hits.length - 1));
  box.replaceChildren(...hits.map((n, i) => { const li = make('li', n, i === mark ? 'on' : ''); li.onmousedown = e => { e.preventDefault(); $('iNation').value = n; box.hidden = true; }; return li; }));
  box.hidden = !hits.length || document.activeElement !== $('iNation') || (hits.length === 1 && hits[0].toLowerCase() === q);
  box.children[mark]?.scrollIntoView({ block: 'nearest' });
}
$('iNation').oninput = () => { mark = 0; nations(); };
$('iNation').onfocus = nations;
$('iNation').onblur = () => $('nations').hidden = true;
$('iNation').onkeydown = e => {
  const box = $('nations'); if (box.hidden) return;
  if (e.key === 'ArrowDown' || e.key === 'ArrowUp') { e.preventDefault(); mark = Math.max(0, Math.min(box.children.length - 1, mark + (e.key === 'ArrowDown' ? 1 : -1))); nations(); }
  if (e.key === 'Enter') { e.preventDefault(); $('iNation').value = box.children[mark].textContent; box.hidden = true; }
  if (e.key === 'Escape') { e.stopPropagation(); box.hidden = true; }
};

// ---- Delete: the last name has to be typed ----
function remove() {
  const c = chosen(); if (c.empty || waiting || leaving) return;
  $('askTitle').textContent = t('delete.title', `${c.first} ${c.last}`);
  $('askText').textContent = t('delete.text', c.last);
  $('askName').value = ''; $('askName').placeholder = c.last; $('askYes').disabled = true;
  $('ask').hidden = false; $('askName').focus();
}
$('askName').oninput = () => $('askYes').disabled = clean($('askName').value).toLowerCase() !== clean(chosen().last).toLowerCase();
$('askYes').onclick = async () => {
  const c = chosen(); $('askYes').disabled = true;
  const answer = await ask('delete', { id: c.id });
  if (answer.error) $('askText').textContent = answer.error; else $('ask').hidden = true;
};
$('askNo').onclick = () => $('ask').hidden = true;

$('play').onclick = go;
$('remove').onclick = remove;
$('prev').onclick = () => stepPlace(-1);
$('next').onclick = () => stepPlace(1);
addEventListener('keydown', e => {
  if (!S || $('app').hidden || leaving) return;
  if (!$('ask').hidden) { if (e.key === 'Escape') $('ask').hidden = true; if (e.key === 'Enter' && !$('askYes').disabled) $('askYes').click(); return; }
  if (drafting) { if (e.key === 'Escape') draft(false); return; }
  const run = { ArrowLeft: () => step(-1), ArrowRight: () => step(1), ArrowUp: () => stepPlace(-1), ArrowDown: () => stepPlace(1), Enter: () => { if (!e.repeat) go(); }, Tab: () => { if (S.pages > 1) ask('page', { step: e.shiftKey ? -1 : 1 }); } }[e.key];
  if (run) { e.preventDefault(); run(); }
});
let sent = 0;
addEventListener('mousemove', e => { const now = performance.now(); if (!S || $('app').hidden || now - sent < 50) return; sent = now; post('mouse', { x: e.clientX / innerWidth, y: e.clientY / innerHeight }); });
const refit = () => { if (S) drafting ? showDraft() : fit($('first').parentNode); };
addEventListener('resize', refit);
document.fonts.ready.then(refit); document.fonts.addEventListener('loadingdone', refit);

function editor(d) {
  const box = $('editor'); box.hidden = !d; if (!d) return;
  const keys = [['W A S D', 'editor.move'], ['Q E', 'editor.turn'], ['↑ ↓', 'editor.height'], ['Shift', 'editor.slow'], ['Tab', 'editor.part'], ['← →', 'key.place'], ['Enter', 'editor.save'], ['Delete', 'editor.undo'], ['Backspace', 'editor.leave']];
  const ul = make('ul'); keys.forEach(([k, v]) => { const li = make('li'); li.append(make('kbd', k), t(v)); ul.append(li); });
  box.replaceChildren(make('h2', t('scene.' + d.scene)), make('p', d.part ? t('editor.character', d.part) : t('editor.whole')), make('p', [d.x, d.y, d.z, d.h].map(n => n.toFixed(2)).join('  ')), ul, make('strong', d.message || (d.changed ? t('editor.unsaved') : '')));
}

const on = {
  open(d) { S = { ...d, at: S?.at }; $('nation').hidden = !d.form.nation; $('story').hidden = !d.form.story; $('iFirst').maxLength = $('iLast').maxLength = d.form.name; $('arrive').hidden = true; drafting = leaving = false; $('ask').hidden = true; $('app').hidden = false; $('app').classList.remove('away'); buildTags(); draw(); },
  close() { $('app').hidden = true; S = null; document.activeElement?.blur(); },
  scene(d) { S.scene = d; showPlace(); },
  tags: moveTags,
  leaving() { leaving = true; $('app').classList.add('away'); },
  // The name on the way down to the character
  arrive(d) {
    const box = $('arrive');
    $('aFirst').textContent = d.first || ''; $('aLast').textContent = d.last || ''; $('aZone').textContent = d.zone || '';
    box.hidden = false; box.classList.remove('run'); void box.offsetWidth; box.classList.add('run');
    box.onanimationend = e => { if (e.target === box) box.hidden = true; };
  },
  failed(d) { leaving = false; $('app').classList.remove('away'); $('problem').textContent = d; },
  editor,
};
addEventListener('message', e => on[e.data.action]?.(e.data.data));
post('ready').then(d => { L = d || {}; document.documentElement.lang = L.code || 'en'; document.querySelectorAll('[data-t]').forEach(e => e.textContent = t(e.dataset.t)); $('iDay').placeholder = t('form.day'); $('iMonth').placeholder = t('form.month'); $('iYear').placeholder = t('form.year'); $('iNation').placeholder = t('form.search'); $('iStory').placeholder = t('form.optional'); });
