// All DOM updates: score box, chips, callouts, prompts and the menus.
const $ = (id) => document.getElementById(id);

export function renderHud({ state, stage, stageIndex, stageCount, gold, owned, upgrades, hint }) {
  // Heat, the running streak and tonight's chalk bonus.
  $('heat').dataset.level = state.heat >= 3 ? 'high' : state.heat > 1 ? 'warm' : 'cold';
  $('heat-value').textContent = `x${state.heat.toFixed(1)}`;
  $('heat-fill').style.width = `${(state.heat - 1) / 4 * 100}%`;
  const { number, count } = state.streak;
  $('streak').textContent = count > 1
    ? `${number === 25 ? 'Bull' : number} x${count}${count >= 3 ? ` (+${Math.floor(count / 3) * 5})` : ''}` : '';
  $('house').textContent = `+${state.house} a dart`;

  $('orders').replaceChildren(...state.orders.map((o) => {
    const el = document.createElement('div');
    el.className = o.done ? 'done' : '';
    el.innerHTML = `<b>${o.name} <i>${o.done ? 'paid' : `${o.gold}g`}</i></b><span>${o.text}${o.goal > 1 && !o.done ? ` (${o.progress}/${o.goal})` : ''}</span>`; // our own strings only
    return el;
  }));

  $('stage').textContent = `${stageIndex + 1}/${stageCount} ${stage.name}`;
  $('score').textContent = state.cricket ? `${state.score} marks` : state.score;
  $('darts').textContent = `${state.dartsLeft} darts · ${state.cricket ? 'close 15-20 and bull' : state.doubleOut ? 'double out' : 'straight out'}`;
  $('gold').textContent = `${gold} gold`;

  $('visit').replaceChildren(...[0, 1, 2].map((i) => {
    const dart = state.visit[i];
    const el = document.createElement('span');
    el.className = 'tavern-chip';
    el.dataset.active = Boolean(dart);
    el.textContent = !dart ? '–'
      : state.cricket && dart.points ? `${dart.hit.label} -${dart.points}`
      : !state.cricket && dart.points !== dart.hit.value ? `${dart.hit.label} +${dart.points}`
      : dart.hit.label;
    return el;
  }));

  $('perks').replaceChildren(...upgrades.filter((u) => owned[u.id]).map((u) => {
    const el = document.createElement('span');
    el.className = 'tavern-chip';
    el.dataset.active = 'true';
    el.textContent = owned[u.id] > 1 ? `${u.name} x${owned[u.id]}` : u.name;
    return el;
  }));

  $('finish').textContent = hint ? `Finish: ${hint.map((b) => b.label).join(' ')}` : 'Hold to aim, release to throw';
}

export function setPrompt(text) {
  const el = $('prompt');
  el.hidden = !text;
  if (text && el.dataset.text !== text) {
    el.dataset.text = text;
    el.innerHTML = `<span class="tavern-keycap">E</span> ${text}`; // our own strings only
  }
}

// The sum for the last dart, revealed one piece at a time.
export function showSum(pieces) {
  $('sum').replaceChildren(...pieces.map((p, i) => {
    const el = document.createElement('span');
    el.className = p.kind;
    el.style.animationDelay = `${i * 0.11}s`;
    el.textContent = p.text;
    if (p.label) {
      const small = document.createElement('small');
      small.textContent = p.label;
      el.append(small);
    }
    return el;
  }));
}

export function callout(text, kind = '') {
  const el = document.createElement('div');
  el.className = `tavern-callout ${kind ? `tavern-callout--${kind}` : ''}`;
  el.textContent = text;
  $('callouts').append(el);
  setTimeout(() => el.remove(), 1600);
}

export const closeOverlay = () => { $('overlay').hidden = true; };

const button = (className, html, onClick) => {
  const el = document.createElement('button');
  el.type = 'button';
  el.className = className;
  el.innerHTML = html; // only ever built from our own constants
  el.addEventListener('click', onClick);
  return el;
};

function panel(felt, title, intro, rows = 1) {
  const el = document.createElement('div');
  el.className = `panel tavern-stage tavern-felt--${felt}`;
  el.innerHTML = `<h1>${title}</h1>${intro.map((l) => `<p>${l}</p>`).join('')}${'<div class="row"></div>'.repeat(rows)}`;
  $('overlay').replaceChildren(el);
  $('overlay').hidden = false;
  return el.querySelectorAll('.row');
}

const leave = (label, onClick) =>
  button('tavern-btn tavern-btn--primary', `${label} <span class="tavern-keycap">Space</span>`, onClick);

// Title and game-over screens.
export function showScreen({ title, lines, action, onAction }) {
  const [row] = panel('parchment', title, lines);
  row.append(leave(action, onAction));
}

export function showShop({ gold, offers, sold, owned, rerollCost, closed, onBuy, onReroll, onLeave }) {
  const intro = closed ? 'Closed while a game is on. Come back when it is won.' : `You have <b>${gold} gold</b>.`;
  const [cards, actions] = panel('green', 'Upgrades', [intro], 2);
  offers.forEach((u, i) => {
    const bought = sold.has(u.id);
    const card = button(`tavern-card ${u.kind === 'Score' ? 'tavern-card--red' : ''} ${bought ? 'tavern-card--back' : ''}`,
      bought ? '<b>Sold</b>'
        : `<span>${u.kind} <span class="tavern-keycap">${i + 1}</span></span><b>${u.name}</b>
           <span>${u.text}</span><span>Owned ${owned[u.id] || 0}/${u.max}</span><span class="price">${u.cost} gold</span>`,
      () => onBuy(i));
    card.disabled = closed || (!bought && gold < u.cost);
    cards.append(card);
  });
  const reroll = button('tavern-btn', `Reroll ${rerollCost}g <span class="tavern-keycap">R</span>`, onReroll);
  reroll.disabled = closed || gold < rerollCost;
  actions.append(reroll, leave('Back', onLeave));
}

export function showDarts({ gold, darts, effects, images, owned, equipped, closed, onPick, onLeave }) {
  const intro = closed ? 'No swapping darts while a game is on.'
    : `You have <b>${gold} gold</b>. Only the dart in your hand works its power.`;
  const [cards, actions] = panel('blue', 'The Dart Wall', [intro], 2);
  darts.forEach((d, i) => {
    const mine = owned.has(d.id);
    const status = d.id === equipped ? 'In your hand' : mine ? 'Owned' : `${d.price} gold`;
    const card = button(`tavern-card tavern-card--slim tavern-card--dart ${d.id === equipped ? 'is-equipped' : ''}`,
      `<span><span class="tavern-keycap">${i + 1}</span> <b>${d.name}</b></span>
       <img src="${images[d.id]}" alt=""><b class="power">${effects[d.id].name}</b><span>${effects[d.id].text}</span>
       <span class="price">${status}</span>`,
      () => onPick(i));
    card.disabled = closed || (!mine && gold < d.price);
    cards.append(card);
  });
  actions.append(leave('Back', onLeave));
}

export function showBar({ drinks, onLeave }) {
  const [cards, actions] = panel('parchment', 'The Bar', ['The barkeep is still deciding what these do. Nothing is on tap yet.'], 2);
  drinks.forEach((d) => {
    const card = button('tavern-card tavern-card--slim', `<b>${d.name}</b><span>${d.text}</span><span class="price">Coming soon</span>`, () => {});
    card.disabled = true;
    cards.append(card);
  });
  actions.append(leave('Back', onLeave));
}
